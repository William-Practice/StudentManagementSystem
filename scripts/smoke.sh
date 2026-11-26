#!/usr/bin/env bash
# 一键自检：重建库 → 数据断言 → 构建 → 启动 → 接口回归 → 收尾
# 用法：DB_PASSWORD=xxx bash scripts/smoke.sh
#       KEEP=1 保留服务进程；库名/账号可用 DB_NAME/DB_USER 覆盖
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd); cd "$ROOT"

DB=${DB_NAME:-wry}; DBU=${DB_USER:-root}; DBP=${DB_PASSWORD:-}
JAR=target/demoStu-0.0.1-SNAPSHOT.jar
BASE=http://127.0.0.1:8080
EXP_SCHOOL=41; EXP_MAJOR=9; EXP_COURSE=52; EXP_STUDENT=15; EXP_SCORE=365

[ -n "$DBP" ] && export MYSQL_PWD="$DBP"
export DB_PASSWORD="$DBP"

PASS=0; FAIL=0
ok(){ printf "  PASS  %s\n" "$*"; PASS=$((PASS+1)); }
no(){ printf "  FAIL  %s\n" "$*"; FAIL=$((FAIL+1)); }
q(){ mysql -u"$DBU" -N -B -e "$1" "$DB" 2>/dev/null; }

echo "== 1 环境 =="
command -v java >/dev/null && java -version 2>&1 | grep -q 'version "17' && ok "JDK 17" || no "JDK 不是 17"
[ -x ./mvnw ] && ok "mvnw 可执行" || no "缺少 mvnw"
command -v mysql >/dev/null && ok "mysql 客户端" || no "缺少 mysql 客户端"

echo "== 2 重建库 =="
mysql -u"$DBU" < db/schema.sql 2>/dev/null && ok "schema 导入" || no "schema 导入失败"
mysql -u"$DBU" "$DB" < db/demo-data.sql 2>/dev/null && ok "demo-data 导入" || no "demo-data 导入失败"

echo "== 3 数据断言 =="
chk(){ v=$(q "select count(*) from $1"); [ "$v" = "$2" ] && ok "$1=$v" || no "$1=$v（期望 $2）"; }
chk school "$EXP_SCHOOL"; chk major "$EXP_MAJOR"; chk course "$EXP_COURSE"
chk student_info "$EXP_STUDENT"; chk score "$EXP_SCORE"

pkill -f "java -jar $JAR" 2>/dev/null
for _ in $(seq 1 10); do ss -ltnp 2>/dev/null | grep -q ':8080' || break; sleep 1; done
echo "== 4 构建 =="
./mvnw -q package -DskipTests >/tmp/smoke_build.log 2>&1 && ok "打包成功" || no "打包失败，见 /tmp/smoke_build.log"

echo "== 5 启动 =="
pkill -f "java -jar $JAR" 2>/dev/null
for _ in $(seq 1 20); do ss -ltnp 2>/dev/null | grep -q ':8080' || break; sleep 1; done
setsid java -jar "$JAR" >/tmp/smoke_app.log 2>&1 </dev/null &
for _ in $(seq 1 40); do
  curl -s --noproxy '*' -o /dev/null "$BASE/api/student" 2>/dev/null && break
  sleep 1
done
curl -s --noproxy '*' -o /dev/null "$BASE/api/student" 2>/dev/null && ok "服务已响应" || no "服务 40s 内未响应"

echo "== 6 接口回归 =="
for u in /api/student /api/grades /api/majors /api/major/1/courses /api/classes; do
  c=$(curl -s --noproxy '*' -o /dev/null -w '%{http_code}' "$BASE$u")
  [ "$c" = "200" ] && ok "$u → 200" || no "$u → $c"
done

echo "== 7 成绩内容 =="
out=$(curl -s --noproxy '*' "$BASE/api/grades" | python3 -c '
import sys,json
d=json.load(sys.stdin); rows=d if isinstance(d,list) else d.get("data",[])
empty=[x.get("studentId") for x in rows if not (x.get("courses") or [])]
print(len(rows), len(empty))' 2>/dev/null)
N=$(echo "$out" | awk '{print $1}'); EMPTY=$(echo "$out" | awk '{print $2}')
[ "$N" = "15" ] && ok "学生数 15" || no "学生数 ${N:-解析失败}"
[ "$EMPTY" = "0" ] && ok "无空课程学生" || no "${EMPTY:-?} 名学生课程为空"

echo "== 8 日志 =="
grep -qiE 'SQLException|BadSqlGrammar|Unknown column' /tmp/smoke_app.log 2>/dev/null \
 && no "日志出现 SQL 错误" || ok "日志无 SQL 错误"

echo "== 9 收尾 =="
if [ "${KEEP:-0}" != "1" ]; then
  pkill -f "java -jar $JAR" 2>/dev/null && ok "已停止服务（KEEP=1 可保留）" || ok "无残留进程"
fi

echo
echo "结果：PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
