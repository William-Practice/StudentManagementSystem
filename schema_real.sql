-- WL Student Hub 数据库结构（真实版）
-- 来源：2026-11-25 从 Windows 端 mysqldump 导出的原始备份，2026-11-25 在 Ubuntu 24.04 / MySQL 8.0.46 上导入验证通过。
-- 6 张表，列名与代码里 JdbcTemplate 实际 SELECT 的字段一致。
-- 与早期 schema.sql 的差别：majorId 为 bigint 自增（非英文编码串）、course 多 updateTime 列、
-- 多出 major_course 关联表、score 带两条外键。
-- 执行：mysql -uroot -p"${DB_PASSWORD}" < schema_real.sql   （会先 DROP 掉 wry 里同名表）

CREATE DATABASE IF NOT EXISTS wry
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE wry;

-- 先关外键，避免 DROP/CREATE 顺序受约束影响
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS score;
DROP TABLE IF EXISTS student_info;
DROP TABLE IF EXISTS major_course;
DROP TABLE IF EXISTS course;
DROP TABLE IF EXISTS major;
DROP TABLE IF EXISTS school;

-- 1. 专业管理表
CREATE TABLE `major` (
  `majorId` bigint NOT NULL AUTO_INCREMENT,
  `majorName` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '专业名称',
  `majorCode` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '专业代码',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '专业描述',
  `createTime` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updateTime` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`majorId`),
  UNIQUE KEY `majorCode` (`majorCode`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='专业管理表';

-- 2. 学校表
CREATE TABLE `school` (
  `school_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '学校编号，主键',
  `school_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '学校名称',
  PRIMARY KEY (`school_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3. 学生信息表
CREATE TABLE `student_info` (
  `stuId` varchar(20) NOT NULL COMMENT '学号，主键',
  `stuName` varchar(50) NOT NULL COMMENT '学生姓名',
  `stuScore` decimal(5,2) DEFAULT NULL COMMENT '学生分数',
  `schoolId` varchar(100) DEFAULT NULL COMMENT '学校编号，外键',
  `age` int DEFAULT NULL,
  `gender` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL,
  `majorId` bigint DEFAULT NULL COMMENT '专业代码',
  `class` varchar(255) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `ethnicity` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL,
  `phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL,
  `birthDate` date DEFAULT NULL,
  `enrollment_year` varchar(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL,
  `education_system` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL,
  PRIMARY KEY (`stuId`),
  KEY `school_fk` (`schoolId`),
  KEY `student_info_major_majorId_fk` (`majorId`),
  CONSTRAINT `school_fk` FOREIGN KEY (`schoolId`) REFERENCES `school` (`school_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `student_info_major_majorId_fk` FOREIGN KEY (`majorId`) REFERENCES `major` (`majorId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='学生信息表 student_info';

-- 4. 课程表
CREATE TABLE `course` (
  `courseId` varchar(50) NOT NULL COMMENT '课程ID',
  `courseName` varchar(255) NOT NULL,
  `courseCode` varchar(20) NOT NULL COMMENT '课程代码',
  `credit` decimal(2,1) NOT NULL COMMENT '学分',
  `hour` int NOT NULL COMMENT '学时',
  `courseType` varchar(20) NOT NULL COMMENT '课程类型：required必修elective选修public专业课professional专业课',
  `courseNature` varchar(20) DEFAULT NULL,
  `semester` tinyint DEFAULT NULL,
  `status` varchar(20) DEFAULT 'active' COMMENT '课程状态：active活跃中pending待开课closed已结课',
  `createTime` datetime DEFAULT CURRENT_TIMESTAMP,
  `updateTime` datetime DEFAULT CURRENT_TIMESTAMP,
  `majorId` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`courseId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 5. 专业课程关联表（当前为空，代码里未见调用）
CREATE TABLE `major_course` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '关联ID',
  `majorId` varchar(255) NOT NULL COMMENT '专业ID',
  `courseId` varchar(255) NOT NULL COMMENT '课程ID',
  `createTime` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='专业课程关联表';

-- 6. 学生成绩表（复合主键，双外键）
CREATE TABLE `score` (
  `stuId` varchar(20) NOT NULL COMMENT '学生ID',
  `courseId` varchar(20) NOT NULL COMMENT '课程ID',
  `score` double DEFAULT NULL COMMENT '分数',
  `grade` varchar(10) DEFAULT NULL COMMENT '等级',
  PRIMARY KEY (`stuId`,`courseId`),
  KEY `course_id` (`courseId`),
  CONSTRAINT `score_ibfk_1` FOREIGN KEY (`stuId`) REFERENCES `student_info` (`stuId`),
  CONSTRAINT `score_ibfk_2` FOREIGN KEY (`courseId`) REFERENCES `course` (`courseId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='学生成绩表';

SET FOREIGN_KEY_CHECKS = 1;

-- 已知技术债（写进 README 时可引用）：
-- 1. major.majorId 是 bigint，course.majorId 是 varchar，JOIN 靠隐式转换，走不了索引。
--    course 里存的是 '1'/'2' 这样的字符串，能匹配上 bigint 的 1/2。
-- 2. major_course 表存在但从未被写入，专业-课程关系实际靠 course.majorId 维护。
-- 3. 24 门公共课（毛概、大学英语、体育等）majorId 为 NULL，不归属任何专业。
-- 
