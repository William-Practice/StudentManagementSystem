# Student Management System

![release](https://img.shields.io/github/v/release/William-Practice/StudentManagementSystem)

修复并工程化一个无法启动的遗留 Spring Boot 学生管理系统。原始代码的 `JAVA_HOME` 指向 JDK 8、schema 缺约束、前端存在逐卡请求；本仓库记录将其修至可运行、可验证、可复现的过程，并保留原始提交以便对照。

- **在线演示**：<https://william-practice.github.io/StudentManagementSystem/> ——静态页，数据为仓库内脱敏样例；新增/修改/删除需本地启动后端
- **一键自检**：`bash scripts/smoke.sh` ——21 项端到端断言，从建库到接口全链路
- **基准报告**：[`bench/REPORT.md`](bench/REPORT.md) ——口径、原始数据与聚合脚本均入库

## 这个仓库做了什么

| 方面 | 原始状态 | 现在 |
| --- | --- | --- |
| 启动 | `JAVA_HOME` 指向 JDK 8，启动即失败 | JDK 17 + Spring Boot 3.2.5，约 1 秒启动 |
| 结构 | 学校编码 42 条仅 7 条正确；`stuScore` 冗余列；学生删除无限级联 | 教育部五位码 + 16 个 `INTL-00x`；级联改 `RESTRICT`；成绩独立成表并加 0–100 约束 |
| 数据 | 学生含真实姓名与联系方式 | 全部脱敏（学生01–15），365 条成绩可重放 |
| 请求 | 专业列表逐卡请求，9 条 SQL | 单接口聚合，2 条 SQL |
| 错误 | 唯一键冲突返回 500 | 返回 409 与中文提示，附单元测试 |
| 自检 | 无 | 3 条单元测试 + 21 项 smoke 断言 |

## 这不是什么

- 不是从零开发的原创系统：前端页面来自课程提供的单页 HTML 原型（含课程品牌标识），后端为本人搭建的 Spring Boot 应用骨架。品牌替换见提交 78a771b，原始前端页面见提交 a30c890。
- 不宣称性能提升，理由见 [`bench/REPORT.md`](bench/REPORT.md)
- 不是生产可用系统：无鉴权、无审计、单机单库

## 功能

- **学生管理**：列表、按学号/姓名搜索、新增、编辑、删除
- **专业管理**：专业列表（含课程数与总学分）、新增/修改/删除专业、按专业查看课程明细
- **课程管理**：按专业挂靠新增/修改/删除课程
- **成绩查询**：按学生聚合课程成绩，按学分加权计算总评与等级
- **班级映射**：班级编号到中文名称的配置化映射，通过 `/api/classes` 下发

## 技术栈

| 层次 | 选型 |
| --- | --- |
| 运行时 | Java 17 |
| 框架 | Spring Boot 3.2.5（Spring MVC + `JdbcTemplate`，未使用 JPA） |
| 数据库 | MySQL 8，HikariCP 连接池 |
| 构建 | Maven Wrapper（`./mvnw`），无需本机安装 Maven |
| 前端 | 原生 HTML/JS + Tailwind CSS，随应用打包托管 |
| 图表 | Chart.js 4.4.0（MIT，文件内置于 `static/js`） |

数据规模：41 所学校、9 个专业、52 门课程、15 名学生、365 条成绩，不面向生产负载设计。

## 快速开始

前置条件：JDK 17、MySQL 8 已启动。

**1. 建库并载入演示数据**

```bash
cat db/schema.sql db/demo-data.sql | mysql -uroot -p
```

**2. 通过环境变量提供数据库口令**（不要把口令写进仓库或命令历史）

```bash
read -rsp 'MySQL root password: ' DB_PASSWORD
echo
export DB_PASSWORD
```

`DB_PASSWORD` 必须存在于实际启动 Java 的进程环境中。上面的命令和启动命令应在同一个终端执行；如果通过 IntelliJ IDEA 启动，请在 `Run > Edit Configurations > Environment variables` 中设置 `DB_PASSWORD`，然后完整停止并重新启动应用。

**3. 启动**

```bash
./mvnw spring-boot:run
```

或打包后以 jar 运行：

```bash
./mvnw -q package -DskipTests
java -jar target/sms-0.0.1-SNAPSHOT.jar
```

**4. 访问** <http://127.0.0.1:8080>

> 请使用 `127.0.0.1` 而非 `localhost`。在启用 IPv6 的系统上 `localhost` 可能解析到 `::1` 并命中其他服务，表现为"打开的页面不是本项目"。

**5.（可选）一键自检**

```bash
bash scripts/smoke.sh
```

脚本复用第 2 步导出的 `DB_PASSWORD`，依次执行：建库 → 行数断言 → 构建 → 启动 → 五个接口回归 → 成绩完整性检查 → 清理进程，任一步失败即报出具体项。用于在没有人工看页面的情况下判断仓库是否仍处于可运行状态。

**6.（可选）单元测试**

```bash
./mvnw test
```

3 条，全部不依赖数据库：`MajorControllerTest` 用 `MockMvc` 的 `standaloneSetup` 与匿名子类替换 Repository，覆盖 `POST /api/major`、`PUT /api/major/{id}` 撞唯一键返回 409；`BenchDataSourceConfigurationTest` 验证压测 profile 的池参数装配。

### 数据库连接故障排查

如果日志包含以下信息：

```text
Access denied for user 'root'@'localhost' (using password: NO)
```

其中 `using password: NO` 表示应用启动时没有取得 `DB_PASSWORD`，并不表示 Repository 或 SQL 查询出错。先确认 MySQL 口令有效：

```bash
mysql -uroot -p -e 'SELECT 1'
```

再检查当前终端是否设置了环境变量（该命令不会打印口令）：

```bash
test -n "${DB_PASSWORD:-}" && echo 'DB_PASSWORD is set' || echo 'DB_PASSWORD is missing'
```

若显示 `DB_PASSWORD is missing`，按快速开始第 2 步重新设置，并从同一终端启动应用。若日志显示 `using password: YES` 但仍然 `Access denied`，则变量已经传入，但用户名或口令不正确，应重新验证 MySQL 账号，而不是把口令直接写入 `application.yml`。

## 目录结构

```
bench/                压测脚本、REPORT.md 与原始数据
db/                   schema.sql、demo-data.sql
docs/                 静态演示页与 export-data.sh（GitHub Pages 发布目录）
scripts/              smoke.sh（一键自检）
src/main/java/io/github/williampractice/sms
├── DemoStuApplication.java   启动类
├── controller        REST 接口
├── repository        JdbcTemplate 数据访问
├── model             领域对象
├── vo                视图对象
└── config            配置类
src/main/resources
├── application.yml
├── application-bench.yml   压测专用 profile
├── log4j2.xml              日志配置（压测时降噪）
├── db/                     course-enhancement.sql（增量建表）
└── static/           页面、前端脚本、样式
src/test/java/io/github/williampractice/sms
├── BenchDataSourceConfigurationTest.java   压测 profile 装配
└── controller        单元测试（不依赖数据库）
```

`docs/` 下的 `data/*.json` 由 `bash docs/export-data.sh` 从运行中的实例导出，内容已脱敏，用于 GitHub Pages 的离线演示；它不参与应用编译。

## 接口

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/student` | 学生列表 |
| GET | `/api/student/{studentId}` | 单个学生详情 |
| POST | `/api/student` | 新增学生 |
| PUT | `/api/student/{studentId}` | 修改学生 |
| DELETE | `/api/student/{studentId}` | 删除学生 |
| GET | `/api/classes` | 班级编号到名称的映射 |
| GET | `/api/grades` | 学生成绩（含逐课明细） |
| GET | `/api/majors` | 专业列表（含课程数、总学分） |
| GET | `/api/majors/with-courses` | 专业列表 + 每个专业的课程明细（单次返回） |
| GET | `/api/major/{id}/courses` | 指定专业的课程明细 |
| POST | `/api/major` | 新增专业 |
| PUT | `/api/major/{id}` | 修改专业 |
| DELETE | `/api/major/{id}` | 删除专业 |
| POST | `/api/course` | 新增课程 |
| PUT | `/api/course/{id}` | 修改课程 |
| DELETE | `/api/course/{id}` | 删除课程 |

> `/api/majors/with-courses` 面向专业列表页：一次返回全部专业及其课程，避免前端对每个专业各发一次请求。原有的 `/api/major/{id}/courses` 保留，用于单个专业的按需加载。
>
> `POST /api/major` 与 `PUT /api/major/{id}` 在 `majorCode` 冲突时返回 `409` 与 `{"message":"专业代码已存在"}`；`/api/course` 无业务唯一键，不存在同类冲突。

## 数据模型

| 表 | 主键 | 约束 | 说明 |
| --- | --- | --- | --- |
| `school` | `school_id` | — | 学校，编码采用教育部五位码；境外院校用 `INTL-00x` |
| `major` | `majorId` (bigint, 自增) | `majorCode` 唯一 | 专业，自增主键由数据库生成，不参与业务写入 |
| `course` | `courseId` (varchar) | `majorId` → `major`，`ON DELETE SET NULL` | 课程；`majorId` 为空的课为公共必修或全校任选 |
| `student_info` | `stuId` | `schoolId` → `school`（RESTRICT）、`majorId` → `major` | 学生信息，不含总评字段 |
| `score` | `(stuId, courseId)` | `stuId` → `student_info`（CASCADE）、`courseId` → `course`（RESTRICT）、`CHECK 0 ≤ score ≤ 100` | 逐课成绩 |
| `major_course` | `id` | — | 专业-课程关联表，当前未启用 |

演示数据的成绩构成：专业课程 125 条（按学生专业挂靠，覆盖该专业全部活跃课程）+ 公共必修 210 条（15 名学生 × 14 门）+ 全校任选 30 条（每生 2 门），合计 365 条。分数由 `CRC32(学号+课程号)` 确定性生成，落在 60.0–100.0，重复导入结果一致（`INSERT IGNORE` + 唯一键保证幂等）。

9 个专业分别挂 11、5、4、2、2、1、1、1、1 门课；学生个人课程数为专业课 + 14 门公共必修 + 2 门任选，因此总门数分档为：专业课 11 门的 27 门（1 个专业）、5 门的 21 门（1 个）、4 门的 20 门（1 个）、2 门的 18 门（2 个）、1 门的 17 门（4 个）。

## Schema 改造

建表脚本基于一份历史备份重建，重建时修正了七处问题，其中四处是结构层面的设计决定：

| 改动 | 理由 |
| --- | --- |
| `course.majorId` 由 `varchar(255)` 统一为 `BIGINT` 并建外键，`ON DELETE SET NULL` | 原结构无外键，任意脏值可写入，且字符串与数字比较导致索引失效。删专业时置空而非连带删课：公共课本就不归属任何专业 |
| 移除 `student_info.stuScore`，总评由 `score` 明细按学分聚合 | 同一事实存两处必然漂移——历史数据中已出现库内 95.00 与接口返回 null 不一致。聚合值随明细自动正确，不存在第二真相 |
| `score` 增加 `CHECK (0 ≤ score ≤ 100)`，学生-成绩外键改 `ON DELETE CASCADE` | 成绩是学生的从属数据，没有独立生命周期；分数越界属非法状态，应在写入时拒绝而不是事后清洗 |
| 全库统一 `utf8mb4_0900_ai_ci` | 原脚本同一张表内混用 `unicode_ci` 与 `0900_ai_ci`，跨列比较可能触发 Illegal mix of collations，且无法走索引 |

另有三处属数据层面修正，不涉及结构：学校编码替换为教育部真实五位码（原备份 42 条中仅 7 条正确，去重后现为 41 所）；16 所境外高校改用 `INTL-001`–`INTL-016`，不再占用国内高校编码；学生个人信息脱敏，姓名与学号替换为编号、联系方式与身份类字段置空。

## 性能

测量条件：本机回环 HTTP，`wrk` 2 线程，并发数 1/2/4/8/16/32/64，每档 10 秒、重复 3 轮；应用固定到 CPU 2–5，压测端固定到 CPU 0–1；JVM 使用 `-Xms512m -Xmx512m -XX:+AlwaysPreTouch`，启用 `bench` profile（日志级别 `warn`、Hikari 20/20）。被测端点为 `/api/major/1/courses`。

> 基准必须用 `java -jar` 启动。`./mvnw spring-boot:run` 默认带 `-XX:TieredStopAtLevel=1`（仅 C1 编译），与本表的测量条件不符。

| 并发 | 三轮平均 QPS | 平均 P50 | 平均 P99 | 非 2xx/3xx |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 4,386 | 0.20 ms | 0.55 ms | 0 |
| 2 | 10,348 | 0.18 ms | 0.37 ms | 0 |
| 4 | 18,323 | 0.20 ms | 0.46 ms | 0 |
| 8 | 23,052 | 0.33 ms | 0.81 ms | 0 |
| 16 | 26,146 | 0.58 ms | 1.54 ms | 0 |
| 32 | 25,836 | 0.98 ms | 10.55 ms | 0 |
| 64 | 24,376 | 2.28 ms | 23.04 ms | 0 |

本轮在并发 16 附近出现拐点；继续提高并发后，吞吐不再增长且 P99 上升。这只能说明当前本机、数据量和 JVM 参数下的局部饱和点，不能外推为生产容量。应用绑定核在并发 1 与 64 时的三轮平均频率分别为 3.62 GHz 和 3.68 GHz，未观察到后段平均频率下降；但内核 thermal throttle 计数在整轮测试中增加，因此不宣称完全排除了热影响。

预热后 Hikari 为 `active=0 / total=20 / max=20`，说明 20 条连接已经创建但并未被请求占用。并发 64 时以 10 Hz 采样 300 次，active 平均 11.75、范围 4–20，其中 22 次（7.33%）触及上限。连接池并非持续满载，但数据库访问或连接池压力也不能排除；原先"瓶颈位于应用层序列化"的结论证据不足，现不再保留。完整协议与原始输出见 [`bench/REPORT.md`](bench/REPORT.md)。

> 本节与 `bench/REPORT.md` 第一节的口径不同：第一节的版本对比使用 `bench/http_bench.py`，量级约 4.5k QPS；本表使用 `wrk`。负载生成器不同，绝对 QPS 不可跨节比较，只能在同节内比较。

专业列表页原先在渲染时对每个专业各请求一次课程明细，9 个专业即 9 条 SQL；改为 `/api/majors/with-courses` 后合并为 2 条（专业统计 + 课程分组），前端只发 1 个请求。这是查询次数的结构改进，未做量化收益宣称——原实现单次请求均在毫秒以内，本就不构成瓶颈。

## 已知局限与设计取舍

以下问题已知且有意保留，属于演示项目刻意不做的范围：

- **分页**：列表按单页返回，当前数据量下不足以反映分页性能
- **公共课归属**：24 门公共课/任选课的 `majorId` 为空，语义为"不归属任何专业"，由外键的 `ON DELETE SET NULL` 保证删除专业时不误删课程；课程列表页不展示它们，成绩页按 `score` 明细展示
- **专业-课程为单值关联**：未启用 `major_course`，无法表达一门课属于多个专业
- **重修不可表达**：`score` 主键为 `(stuId, courseId)`，同一门课重修会覆盖原成绩
- **班级是配置维度**：班级名称来自 `application.yml`，不在数据库中
- **部署形态**：单机单实例，未做缓存与连接池调优
- **无鉴权**：所有接口开放，仅适用于本地演示
- **自动回归覆盖范围**：16 个接口中，5 个读接口纳入 smoke（`/api/student`、`/api/grades`、`/api/majors`、`/api/major/1/courses`、`/api/classes`）；9 个写接口与 2 个读接口（`/api/student/{id}`、`/api/majors/with-courses`）需手工验证，未纳入自动回归
- **成绩录入/修改未实现**：`score` 表只读，无对应写接口；原课程 Servlet 版的 `addGrade`/`updateScore` 前端入口（`addGradeBtn` 已置灰标注“暂未实现”）不可达，未迁移

## 第三方依赖

图表使用 [Chart.js](https://www.chartjs.org/) 4.4.0（MIT License），图标字体使用 [Font Awesome Free](https://fontawesome.com/) 6.4.0（Icons: CC BY 4.0 / Fonts: SIL OFL 1.1 / Code: MIT），两者均为官方发行包原样内置，未作修改。各第三方组件的版权与许可文本见 [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md)。

## 来源说明

前端页面来自课程提供的单页 HTML 原型（含课程品牌标识），后端为本人搭建的 Spring Boot 应用骨架。品牌替换见提交 78a771b，原始前端页面见提交 a30c890。

## 许可

MIT License，详见 `LICENSE`。
