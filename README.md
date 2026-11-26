# Student Management System

基于 Spring Boot 3 的学生信息管理系统，覆盖学校、专业、课程、学生、成绩五类数据的查询与维护。前端为零构建的静态页面 + Tailwind CSS，由应用自身托管，克隆后无需额外的前端工具链。

> 定位：教学演示与工程实践样本。数据规模为 41 所学校、9 个专业、52 门课程、15 名学生、1 条成绩，不面向生产负载设计。

## 功能

- **学生管理**：列表、按学号/姓名搜索、新增、编辑、删除
- **专业管理**：专业列表（含课程数与总学分），按专业查看课程明细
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

## 快速开始

前置条件：JDK 17、MySQL 8 已启动。

**1. 建库并载入演示数据**

```bash
mysql -uroot -p < db/schema.sql
mysql -uroot -p wry < db/demo-data.sql
```

**2. 通过环境变量提供数据库口令**（不要把口令写进仓库）

```bash
export DB_PASSWORD=your_password
```

**3. 启动**

```bash
./mvnw spring-boot:run
```

或打包后以 jar 运行：

```bash
./mvnw -q package -DskipTests
java -jar target/demoStu-0.0.1-SNAPSHOT.jar
```

**4. 访问** <http://127.0.0.1:8080>

> 请使用 `127.0.0.1` 而非 `localhost`。在启用 IPv6 的系统上 `localhost` 可能解析到 `::1` 并命中其他服务，表现为"打开的页面不是本项目"。

## 目录结构

```
src/main/java/com/example/wry01/demostu
├── controller      REST 接口
├── Repository      JdbcTemplate 数据访问
├── pojo            数据传输对象
└── config          配置类
src/main/resources
├── application.yml
├── db/             schema.sql、demo-data.sql
└── static/         页面、前端脚本、样式
```

## 接口

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/student` | 学生列表 |
| GET | `/api/student/{studentId}` | 单个学生详情 |
| POST | `/api/student` | 新增学生 |
| GET | `/api/classes` | 班级编号到名称的映射 |
| GET | `/api/grades` | 学生成绩（含逐课明细） |
| GET | `/api/majors` | 专业列表（含课程数、总学分） |
| GET | `/api/major/{id}/courses` | 指定专业的课程明细 |
| POST | `/api/major` | 新增专业 |
| POST | `/api/course` | 新增课程 |

## 数据模型

| 表 | 主键 | 说明 |
| --- | --- | --- |
| `school` | `school_id` | 学校，编码兼容教育部五位码 |
| `major` | `majorId` (bigint, 自增) | 专业，含专业代码 |
| `course` | `courseId` (varchar) | 课程，含学分、学时、类型、学期、状态 |
| `student_info` | `stuId` | 学生，外键关联 `school` 与 `major` |
| `score` | `(stuId, courseId)` | 逐课成绩，复合主键 |
| `major_course` | `id` | 专业-课程关联表，当前未启用 |

## 性能

在 20 并发、每场景 10 秒、`java -jar`（`-Xms512m -Xmx512m`，完整 JIT）、预热 20 次后计时的条件下，对 `/api/major/1/courses` 的测量结果：

| 指标 | 值 |
| --- | --- |
| QPS | 2.96 万 – 3.53 万 |
| 平均延迟 | 0.57 ms |
| P99 | 2.4 ms |
| 错误率 | 0% |

同一版本连续两轮 QPS 波动达 19.5%，远大于任何版本间的差异，因此本仓库**不做版本间性能比对**，上述数字仅作为当前实现的量级参考。瓶颈位于应用层序列化，而非数据库访问（单表 52 行、查询亚毫秒级、连接池已满）。

## 已知局限与设计取舍

以下问题已知且有意保留，属于演示项目刻意不做的范围：

- **分页**：列表按单页返回，数据量下不足以反映分页性能
- **成绩数据稀疏**：演示数据仅 1 条成绩，其余学生在成绩页显示"共 0 门课程"，属数据而非缺陷
- **`course.majorId` 为 varchar 且无外键**：历史遗留，与 `major.majorId` 的 bigint 类型不一致
- **公共课归属**：24 门公共课的 `majorId` 为 NULL，语义为"不归属任何专业"
- **专业-课程为单值关联**：未启用 `major_course`，无法表达一门课属于多个专业
- **班级是配置维度**：班级名称来自 `application.yml`，不在数据库中
- **N+1 查询**：一次专业页刷新会对每个专业各发一条查询
- **部署形态**：单机单实例，未做缓存与连接池调优

## 许可

MIT License，详见 `LICENSE`。
