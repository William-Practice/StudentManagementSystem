# StudentManagementSystem 项目构造过程

这是一个基于 Spring Boot、MySQL 和原生前端页面构建的学生管理系统。项目当前品牌已统一为 **WL Student Hub**，主要功能覆盖学生信息、成绩、专业和课程管理。

仓库地址：

```text
https://github.com/William-Practice/StudentManagementSystem
```

## 一、项目定位

本项目从一个已有学生管理系统基础上重新整理，重点完成了以下工作：

- 重新初始化并提交到新的 GitHub 仓库。
- 清理原有不可信品牌内容，统一替换为 WL 主题。
- 将前端从 CDN 运行方式改为本地构建。
- 将学生、成绩、专业/课程 JavaScript 拆分为独立模块。
- 完善数据库课程内容，补齐大学英语和体育课程。
- 为课程表增加课程性质和开课学期字段。
- 保留 Spring Boot + MySQL 的简单教学项目结构，方便继续扩展。

## 二、技术栈

后端：

- Java 17
- Spring Boot 3.2.5
- Spring Web
- Spring JDBC
- MySQL 8
- Maven Wrapper

前端：

- HTML
- CSS
- JavaScript
- Tailwind CSS 本地构建
- Font Awesome 本地图标
- Chart.js 本地脚本

数据库：

- MySQL 数据库名：`wry`
- 当前主要表：`student_info`、`major`、`course`、`score`

## 三、目录结构

```text
StuSpringBoot
├── pom.xml
├── package.json
├── tailwind.config.cjs
├── src
│   └── main
│       ├── java
│       │   └── com/example/wry01/demostu
│       │       ├── DemoStuApplication.java
│       │       ├── config
│       │       ├── controller
│       │       ├── model
│       │       ├── Repository
│       │       └── vo
│       └── resources
│           ├── application.yml
│           ├── db
│           │   └── course-enhancement.sql
│           └── static
│               ├── index.html
│               ├── style.css
│               ├── css
│               ├── images
│               └── js
│                   ├── student.js
│                   ├── grade.js
│                   └── major.js
└── README.md
```

## 四、后端构造过程

### 1. Spring Boot 项目入口

项目入口位于：

```text
src/main/java/com/example/wry01/demostu/DemoStuApplication.java
```

通过 `@SpringBootApplication` 启动整个系统。

### 2. 数据库连接配置

数据库配置位于：

```text
src/main/resources/application.yml
```

当前连接的是本地 MySQL：

```yaml
spring:
  datasource:
    url: jdbc:mysql://localhost:3306/wry?serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true&useSSL=false
    username: root
    password: ${DB_PASSWORD:}
    driver-class-name: com.mysql.cj.jdbc.Driver
```

### 3. Controller 层

主要接口集中在：

- `StudentController`：学生增删改查、学生成绩视图、班级映射接口
- `MajorController`：专业管理、课程管理

常见接口包括：

```text
GET    /api/student
GET    /api/student/{studentId}
POST   /api/student
PUT    /api/student/{studentId}
DELETE /api/student/{studentId}

GET    /api/majors
POST   /api/major
PUT    /api/major/{id}
DELETE /api/major/{id}

GET    /api/major/{id}/courses
POST   /api/course
PUT    /api/course/{id}
DELETE /api/course/{id}
```

### 4. Repository 层

项目没有使用 MyBatis 或 JPA，而是使用 `JdbcTemplate` 直接访问数据库。

主要 Repository：

- `StudentRepository`
- `ScoreRepository`
- `MajorRepository`
- `CourseRepository`

这种方式结构简单，适合课程设计或学习项目，但后续如果业务继续扩大，可以考虑迁移到 MyBatis Plus 或 JPA。

## 五、数据库构造过程

### 1. 课程表完善

原始课程表已有字段：

```text
courseId
courseName
courseCode
credit
hour
courseType
status
createTime
updateTime
majorId
```

后续新增了两个字段：

```text
courseNature  课程性质，required/elective
semester      开课学期，1-8
```

对应迁移脚本：

```text
src/main/resources/db/course-enhancement.sql
```

### 2. 补齐课程数据

补齐前，课程中缺少：

- 大学英语（二）
- 体育（一）

补齐后，公共基础课程序列更完整：

```text
大学英语（一）
大学英语（二）
大学英语（三）
大学英语（四）

体育（一）
体育（二）
体育（三）
体育（四）
```

### 3. 课程性质和学期

课程性质拆分为独立字段后，不再和课程类型混在一起：

```text
courseType    课程类型：public/professional/elective
courseNature 课程性质：required/elective
semester     开课学期：1-8
```

这样可以表达：

- 公共课可以是必修课。
- 专业课可以是必修课。
- 专业方向课可以是选修课。
- 通识课也可以是选修课。

## 六、前端构造过程

### 1. 页面入口

前端主页面是：

```text
src/main/resources/static/index.html
```

页面包含：

- 顶部导航
- 学生管理
- 成绩管理
- 专业管理
- 统计图表
- 添加/编辑弹窗

### 2. WL 品牌替换

原有前端中涉及旧品牌的内容已清理，改为：

```text
WL Student Hub
WL学生管理系统
```

同时新增 WL 图标：

```text
src/main/resources/static/images/wl-mark.svg
```

### 3. JavaScript 拆分

原始页面中的大段内联 JavaScript 被拆分为三个模块：

```text
src/main/resources/static/js/student.js
src/main/resources/static/js/grade.js
src/main/resources/static/js/major.js
```

对应职责：

- `student.js`：学生列表、学生搜索、添加学生、编辑学生、删除学生。
- `grade.js`：成绩列表、成绩搜索、成绩等级展示、添加/编辑成绩。
- `major.js`：专业列表、课程列表、添加/编辑专业、添加/编辑课程。

### 4. 去掉 Tailwind CDN

原项目使用 Tailwind CDN，改造后变成本地构建。

源码入口：

```text
src/main/resources/static/css/input.css
```

构建输出：

```text
src/main/resources/static/css/app.css
```

构建命令：

```bash
npm run build:frontend
```

对应 `package.json`：

```json
{
  "scripts": {
    "build:css": "tailwindcss -i ./src/main/resources/static/css/input.css -o ./src/main/resources/static/css/app.css --minify",
    "build:frontend": "npm run build:css"
  }
}
```

### 5. 本地资源替换

前端资源尽量改为本地加载：

- Tailwind：本地构建
- Font Awesome：本地 CSS 和字体
- Chart.js：本地 `chart.umd.min.js`
- WL 图标：本地 SVG

这样可以降低 CDN 失效、断网或加载慢带来的问题。

## 七、课程管理功能完善

课程管理现在支持：

- 展示课程名称
- 展示课程代码
- 展示学分
- 展示学时
- 展示课程类型
- 展示课程性质
- 展示开课学期
- 展示课程状态
- 添加课程
- 编辑课程
- 删除课程

课程添加和编辑表单新增：

```text
课程性质：必修 / 选修
开课学期：第1学期 至 第8学期
```

后端新增课程修改接口：

```text
PUT /api/course/{id}
```

## 八、运行方式

### 1. 安装前端依赖

```bash
npm install
```

### 2. 构建前端 CSS

```bash
npm run build:frontend
```

### 3. 启动后端

```bash
./mvnw spring-boot:run
```

Windows PowerShell 中可以使用：

```powershell
.\mvnw.cmd spring-boot:run
```

### 4. 打包检查

```powershell
.\mvnw.cmd -DskipTests package
```

打包成功后会生成：

```text
target/demoStu-0.0.1-SNAPSHOT.jar
```

## 九、验证过程

项目整理过程中执行过以下检查：

```bash
node --check src/main/resources/static/js/student.js
node --check src/main/resources/static/js/grade.js
node --check src/main/resources/static/js/major.js
npm run build:frontend
```

后端打包：

```powershell
.\mvnw.cmd -DskipTests package
```

数据库验证结果：

```text
课程总数：52
课程性质缺失：0
开课学期缺失：0
```

## 十、Git 构造过程

项目初始化并提交到：

```text
https://github.com/William-Practice/StudentManagementSystem
```

关键提交包括：

```text
Replace Kaka branding with WL
Refresh WL branding and visual theme
Build frontend locally and unify WL modules
Complete course catalog metadata
Refresh compiled frontend styles
```

这些提交大致对应：

1. 清理旧品牌内容。
2. 统一 WL 视觉主题。
3. 去掉 Tailwind CDN，拆分前端 JS。
4. 完善课程表字段和课程数据。
5. 重新生成本地前端构建产物。

## 十一、后续可优化方向

后续如果继续完善，可以考虑：

- 增加登录和权限控制。
- 增加数据库初始化完整脚本。
- 将 `JdbcTemplate` 升级为 MyBatis Plus。
- 增加分页查询和条件筛选。
- 增加学生、课程、成绩的导入导出功能。
- 增加表单校验和统一错误提示。
- 增加单元测试和接口测试。
- 增加 Docker Compose，一键启动 MySQL 和 Spring Boot。

## 十二、总结

这个项目目前已经从一个普通学生管理系统整理为结构更清晰的 WL 学生管理系统：

- 后端接口可用。
- 前端资源本地化。
- 学生、成绩、专业、课程功能模块分离。
- 数据库课程内容更接近中国高校常见课程设置。
- GitHub 仓库中包含构建配置、迁移脚本和项目说明。

它适合作为 Java Web、Spring Boot、数据库课程设计或个人练习项目继续扩展。
