-- ============================================================
-- schema.sql — 按 Java 代码实际查询的列重建（不是从旧库导出）
-- 目标库：wry（或任意库名，去掉代码里的 wry. 前缀后即可任意）
-- 编码：UTF-8，MySQL 8.0
-- ============================================================
-- 说明：本机 mysqldump 出来的 school / student 是早期废弃版本
--       （snake_case，4 列），代码实际查的是 student_info（14 列，camelCase）。
--       因此这两张旧表不要，全部按代码重建。
-- ============================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ------------------------------------------------------------
-- 1. school 学校
-- ------------------------------------------------------------
DROP TABLE IF EXISTS `school`;
CREATE TABLE `school` (
  `schoolId`   VARCHAR(100) NOT NULL COMMENT '学校编号，主键',
  `schoolName` VARCHAR(150) NOT NULL COMMENT '学校名称',
  PRIMARY KEY (`schoolId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学校';

-- ------------------------------------------------------------
-- 2. major 专业
--    注意：代码里 findAll 写成 SELECT majorId, majorId, majorCode
--    （重复了一次 majorId），说明本意是 majorId, majorName。
--    这里按"正确设计"建表，同时需要修 MajorRepository（见 FIXES）。
-- ------------------------------------------------------------
DROP TABLE IF EXISTS `major`;
CREATE TABLE `major` (
  `majorId`     VARCHAR(100) NOT NULL COMMENT '专业编号，主键',
  `majorName`   VARCHAR(150) NOT NULL COMMENT '专业名称',
  `majorCode`   VARCHAR(50)  NULL     COMMENT '专业代码',
  `description` VARCHAR(500) NULL     COMMENT '专业描述',
  `createTime`  DATETIME     NULL DEFAULT CURRENT_TIMESTAMP,
  `updateTime`  DATETIME     NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`majorId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='专业';

-- ------------------------------------------------------------
-- 3. course 课程
--    列名 hour 而非 hours（POJO 里叫 hours，Repository 做了容错映射）
-- ------------------------------------------------------------
DROP TABLE IF EXISTS `course`;
CREATE TABLE `course` (
  `courseId`     VARCHAR(100)  NOT NULL COMMENT '课程编号，主键',
  `majorId`      VARCHAR(100)  NULL     COMMENT '所属专业',
  `courseName`   VARCHAR(200)  NOT NULL COMMENT '课程名称',
  `courseCode`   VARCHAR(50)   NULL     COMMENT '课程代码',
  `credit`       DECIMAL(4,1)  NULL     COMMENT '学分',
  `hour`         INT           NULL     COMMENT '学时',
  `status`       VARCHAR(20)   NULL DEFAULT 'active' COMMENT 'active/pending/closed',
  `courseType`   VARCHAR(30)   NULL     COMMENT 'professional/public/general',
  `courseNature` VARCHAR(20)   NULL     COMMENT 'required/elective',
  `semester`     INT           NULL     COMMENT '开课学期 1-8',
  `createTime`   DATETIME      NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`courseId`),
  KEY `idx_course_major` (`majorId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课程';

-- ------------------------------------------------------------
-- 4. student_info 学生（代码实际使用的表，14 列）
--    class 是列名，部分数据库把它当保留字，读写时建议加反引号
-- ------------------------------------------------------------
DROP TABLE IF EXISTS `student_info`;
CREATE TABLE `student_info` (
  `stuId`            VARCHAR(100) NOT NULL COMMENT '学号，主键',
  `stuName`          VARCHAR(100) NOT NULL COMMENT '姓名',
  `gender`           VARCHAR(10)  NULL     COMMENT '性别',
  `age`              INT          NULL     COMMENT '年龄',
  `majorId`          VARCHAR(100) NULL     COMMENT '专业编号',
  `class`            VARCHAR(50)  NULL     COMMENT '班级',
  `enrollment_year`  VARCHAR(20)  NULL     COMMENT '入学年份',
  `education_system` VARCHAR(50)  NULL     COMMENT '学制',
  `email`            VARCHAR(100) NULL,
  `phone`            VARCHAR(50)  NULL,
  `birthDate`        DATE         NULL,
  `ethnicity`        VARCHAR(50)  NULL     COMMENT '民族',
  `schoolId`         VARCHAR(100) NULL     COMMENT '学校编号',
  `stuScore`         DECIMAL(5,2) NULL     COMMENT '综合分',
  PRIMARY KEY (`stuId`),
  KEY `idx_stu_major` (`majorId`),
  KEY `idx_stu_school` (`schoolId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学生';

-- ------------------------------------------------------------
-- 5. score 成绩（(stuId, courseId) 复合主键）
-- ------------------------------------------------------------
DROP TABLE IF EXISTS `score`;
CREATE TABLE `score` (
  `stuId`    VARCHAR(100) NOT NULL,
  `courseId` VARCHAR(100) NOT NULL,
  `score`    DECIMAL(5,2) NULL,
  `grade`    VARCHAR(10)  NULL COMMENT 'A/B/C/D/F',
  PRIMARY KEY (`stuId`, `courseId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='成绩';

SET FOREIGN_KEY_CHECKS = 1;
-- 
