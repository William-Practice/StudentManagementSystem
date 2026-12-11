#!/usr/bin/env bash
# 从本地运行中的实例导出静态演示数据到 docs/data/*.json
#
# 用法：
#   1. 先启动应用（或在另一个终端执行 bash scripts/smoke.sh 并 KEEP=1 保留实例）
#   2. bash docs/export-data.sh
#
# 说明：导出的响应已经脱敏（学生姓名统一为「学生01-15」、学号 2023001-2023015、
# 联系方式与生日为空），可直接随仓库公开。

set -euo pipefail

BASE="${BASE:-http://127.0.0.1:8080}"
OUT="$(cd "$(dirname "$0")" && pwd)/data"

mkdir -p "$OUT"

fetch() {
  local path="$1" file="$2"
  if ! curl --noproxy '*' -sfS "${BASE}${path}" -o "${OUT}/${file}"; then
    echo "  FAIL  ${path} -> ${file}" >&2
    return 1
  fi
  printf '  ok    %-28s %8s bytes\n' "$file" "$(wc -c < "${OUT}/${file}")"
}

echo "== 从 ${BASE} 导出 =="
fetch /api/student students.json
fetch /api/majors/with-courses majors.json
fetch /api/grades grades.json

echo "== 完成，输出目录：${OUT} =="
echo "下一步：git add docs && git commit -m 'docs: 增加静态演示页与导出脚本'"