# WL Student Hub · 学生管理系统

基于 Spring Boot、MySQL 和原生 JavaScript 的学生信息管理练习项目。源自课程的阶段一模板二次开发，前端包含 AI 生成代码，后续在此基础上整理页面、接口与数据映射。

当前是一个单体应用：Spring Boot 同时提供静态页面和 REST 接口，通过 `JdbcTemplate` 手写 SQL 访问 MySQL。架构重写、部署与压测目标见 [AGENTS.md](AGENTS.md)，其中的待办和示例数字不代表已经实现的功能或测量结果。

## 是什么

| 模块 | 当前行为与边界 |
| --- | --- |
| 学生列表 | 从数据库读取学生信息，JOIN 专业表显示专业名称；支持姓名、学号的前端筛选；性别展示为中文，空值显示“未填写” |
| 成绩查询 | `GET /api/grades` 关联学生、成绩、课程；按真实课程计数并按学分计算加权平均分；无课程时显示“暂无成绩记录”和 `-`，不会把学生综合分当成课程 |
| 专业与课程 | 展示专业及课程信息；已定义增改删接口，但部分写入存在字段或 SQL 问题，见下方技术债 |
| 班级名称 | 通过 `GET /api/classes` 读取配置中的班级编码映射 |
| 仪表板、统计分析 | 仍包含固定演示指标和图表数据，不能当作数据库实时统计；欢迎语使用学生列表的首个姓名，不代表登录身份 |

成绩页当前只承诺查询展示：新增入口、课程行的修改和删除按钮均保留位置但已禁用，并以“暂未实现”提示，避免点击后无响应。写入流程尚未接通；学生编辑也有字段映射不完整的问题，不能将页面上的全部操作视为已验证功能。

技术栈以 [pom.xml](pom.xml) 和 [package.json](package.json) 为准：Java 17、Spring Boot 3.2.5、Spring Web / JDBC / Actuator、MySQL 8、Maven Wrapper；前端使用原生 HTML / JavaScript、Tailwind CSS 3、本地 Font Awesome 与 Chart.js。

## 怎么跑

### 1. 准备环境

需要 JDK 17、可连接的 MySQL 8 和 MySQL 命令行客户端。Maven Wrapper 首次运行需要下载 Maven 及项目依赖。

CSS 产物已放在仓库里，仅运行页面无需 Node.js。修改 Tailwind 样式时才需要安装 Node.js / npm 并重新构建 CSS。

以下命令在仓库根目录执行。

### 2. 初始化演示数据库

使用根目录的 [schema.sql](schema.sql) 与 [demo-data.sql](demo-data.sql)。前者创建 `school`、`major`、`course`、`student_info`、`score`，后者插入虚构演示数据。演示数据与本机现有数据不保证相同。

**`schema.sql` 含 `DROP TABLE`，会清空同名表。只对新建的演示库执行；已有数据先备份，不要直接覆盖。**

```bash
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS wry CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
mysql -u root -p --default-character-set=utf8mb4 wry < schema.sql
mysql -u root -p --default-character-set=utf8mb4 wry < demo-data.sql
```

不要将 `src/main/resources/db/schema.sql` 当作当前初始化入口：它是使用 `student` 等旧表的历史脚本，与当前代码不匹配。`src/main/resources/db/course-enhancement.sql` 是旧库迁移脚本；根目录 schema 已包含相关课程字段，不要重复执行其中的 `ADD COLUMN`。

初始化后可检查表和数据：

```bash
mysql -u root -p wry -e "SHOW TABLES; SELECT COUNT(*) AS students FROM student_info; SELECT COUNT(*) AS scores FROM score;"
```

### 3. 配置连接并启动

连接配置位于 [application.yml](src/main/resources/application.yml)。可通过 Spring Boot 环境变量覆盖文件中的本地默认连接和凭据。以下是 Bash 示例，密码在终端交互输入：

```bash
export SPRING_DATASOURCE_URL='jdbc:mysql://127.0.0.1:3306/wry?serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true&useSSL=false'
export SPRING_DATASOURCE_USERNAME='root'
read -rsp 'MySQL password: ' SPRING_DATASOURCE_PASSWORD
export SPRING_DATASOURCE_PASSWORD
./mvnw spring-boot:run
```

Windows 使用 `mvnw.cmd`，并在环境变量或本地配置中设置相同的连接参数。

打开 [http://127.0.0.1:8080/](http://127.0.0.1:8080/)。页面和接口由同一应用提供，无需另起前端开发服务器。

若需以 JAR 运行：

```bash
./mvnw package
java -jar target/demoStu-0.0.1-SNAPSHOT.jar
```

修改静态 JS 后，如果服务仍返回旧内容，需要重新构建并重启运行中的应用，再强制刷新浏览器。

### 4. 修改样式时构建 CSS

```bash
npm ci
npm run build:frontend
```

此命令由 `static/css/input.css` 生成 `static/css/app.css`；不会打包 JavaScript，也不会构建后端。

### 5. 检查服务

```bash
curl --noproxy '*' -i http://127.0.0.1:8080/actuator/health
curl --noproxy '*' -i http://127.0.0.1:8080/api/student
curl --noproxy '*' -i http://127.0.0.1:8080/api/grades
```

健康检查正常时应返回 `UP`；两个列表接口返回 JSON 数组。若列表为空，应同时核对数据库内容和应用日志：成绩 Repository 会捕获查询异常并返回空列表，因此 HTTP 200 本身不足以证明查询成功。

前端语法检查：

```bash
node --check src/main/resources/static/js/student.js
node --check src/main/resources/static/js/grade.js
node --check src/main/resources/static/js/major.js
```

仓库尚无 `src/test` 自动化测试；`npm test` 也是返回失败的占位命令。以上启动与检查命令是复现入口，不是全功能验收报告。

## 代码在哪里

```text
src/main/java/com/example/wry01/demostu/
  controller/     REST 接口，直接调用 Repository
  Repository/     JdbcTemplate 与手写 SQL（尚无 service 层）
  model/          数据模型
  vo/             页面返回对象
  config/         班级映射配置
src/main/resources/
  application.yml 数据库连接、班级映射
  static/         HTML、CSS、JavaScript 与本地资源
  db/             历史 schema 与课程迁移脚本
schema.sql        当前演示库建表入口
demo-data.sql     虚构演示数据
```

## 有什么技术债

| 问题 | 当前证据与影响 | 后续方向 |
| --- | --- | --- |
| 成绩写入与操作控件未完成 | `grade.js` 的新增、修改请求仍指向 `/demoStu/hello-servlet`，后端没有对应处理器；课程行的修改、删除按钮及顶部新增入口已禁用并标注“暂未实现” | 为成绩实现 REST 写入接口，按 `(stuId, courseId)` 复合主键操作并补齐前端处理，再恢复这些入口 |
| 专业写入 SQL 不一致 | `MajorRepository.insert()` 的插入列包含 `majorId` 却没有 `majorName`；查询和更新也存在编号与名称混用 | 统一编号、名称字段的读写，再做接口验证 |
| 课程更新与建表脚本不一致 | `CourseRepository.update()` 写入 `updateTime`，根目录 schema 的 `course` 表没有该列 | 统一 schema 与 Repository，并建立版本化迁移 |
| 学生编辑字段不完整 | 前端提交 `major`，后端更新使用 `majorId`；详情接口与表单中的入学年份、联系方式等字段未完整对齐 | 统一请求与返回 DTO，逐字段验证保存结果 |
| 权限与输入处理欠缺 | 没有登录鉴权和权限隔离；列表使用 `innerHTML` 拼接数据，存在 XSS 风险；数据库凭据仍在配置中 | 增加鉴权、输出转义和参数校验，移出默认凭据 |
| 业务分层和错误处理欠缺 | Controller 直接调用 Repository；缺少统一响应、全局异常处理与业务事务边界；部分 SQL 异常被转成空列表 | 提取 service 层，明确事务与错误返回 |
| 数据关系约束不足 | 根目录 schema 未定义业务外键；删除学生、专业、课程没有完整的关联清理策略 | 明确删除约束与事务策略，防止孤立记录 |
| 列表与统计待完善 | 学生查询一次返回全量数据，在浏览器筛选；仪表板与图表仍含固定数据 | 实现服务端分页、筛选和基于数据库的统计 |
| 工程验证尚未建立 | 无自动化测试、Docker 部署文件或可复现压测报告；未引入 Redis，连接池参数未显式配置 | 先留存改造前压测基线，再按任务书实施和对比验证 |

本轮成绩页点击验收：姓名查询、重置和回车查询均已绑定并过滤学生卡片；无课程学生显示 `-` 与“暂无成绩记录”；未接通的成绩写入入口已统一禁用。

目前不提供 QPS、延迟、缓存收益等性能结论；后续结论应随压测脚本、原始输出和运行环境一起提交。开发过程请查 Git 历史，README 只维护当前使用方式与已知边界。
