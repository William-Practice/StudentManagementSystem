-- WL Student Hub 初始化脚本（编码已校正版）
--     mysql -uroot -p"${DB_PASSWORD}" < wry_clean.sql
--
-- 数据来源：2026-11-25 从 Windows 端原始 MySQL 备份（wry 库）导出并整理。
-- 相比原始备份改了以下结构问题：
--   1. 学校编码全部换成教育部《全国普通高等学校名单》里的真实五位码（原备份里 42 条只有 7 条对）。
--   2. 16 所境外高校改用 INTL-001~INTL-016 编号，不再占用 10055/10056 这两个中国高校码。
--   3. school_fk 外键由 ON DELETE CASCADE 改为 RESTRICT，删学校不再连带删除学生。
--   4. course.majorId 与 major.majorId 统一为 BIGINT 并建立外键。
--   5. 总评不再冗余存储于 student_info.stuScore，由 score 明细按学分聚合。
--   6. 删除学生时级联删除 score，score 分数增加 0-100 CHECK。
--   7. 真实脚本中显式指定的文本列统一使用 utf8mb4_0900_ai_ci。
--
-- 学生信息已脱敏：姓名替换为学生01-学生15、学号 2023001-2023015、
-- 邮箱/电话/生日/民族全部置空。学校、专业、课程、分数基础数据保留，约束按上面的修订落盘。
-- 可安全用于公开仓库的初始化数据。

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
  `majorName` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '专业名称',
  `majorCode` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '专业代码',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci COMMENT '专业描述',
  `createTime` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updateTime` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`majorId`),
  UNIQUE KEY `majorCode` (`majorCode`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='专业管理表';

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
  CONSTRAINT `school_fk` FOREIGN KEY (`schoolId`) REFERENCES `school` (`school_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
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
  `majorId` bigint DEFAULT NULL COMMENT '所属专业，公共课为 NULL',
  PRIMARY KEY (`courseId`),
  KEY `course_majorId` (`majorId`),
  CONSTRAINT `course_major_fk` FOREIGN KEY (`majorId`) REFERENCES `major` (`majorId`) ON DELETE SET NULL ON UPDATE RESTRICT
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
  CONSTRAINT `score_ibfk_1` FOREIGN KEY (`stuId`) REFERENCES `student_info` (`stuId`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `score_ibfk_2` FOREIGN KEY (`courseId`) REFERENCES `course` (`courseId`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `score_range_chk` CHECK (`score` IS NULL OR (`score` >= 0 AND `score` <= 100))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='学生成绩表';

SET FOREIGN_KEY_CHECKS = 1;
INSERT INTO `school` VALUES ('10001','北京大学');
INSERT INTO `school` VALUES ('10002','中国人民大学');
INSERT INTO `school` VALUES ('10006','北京航空航天大学');
INSERT INTO `school` VALUES ('10007','北京理工大学');
INSERT INTO `school` VALUES ('10019','中国农业大学');
INSERT INTO `school` VALUES ('10027','北京师范大学');
INSERT INTO `school` VALUES ('10246','复旦大学');
INSERT INTO `school` VALUES ('10247','同济大学');
INSERT INTO `school` VALUES ('10248','上海交通大学');
INSERT INTO `school` VALUES ('10284','南京大学');
INSERT INTO `school` VALUES ('10286','东南大学');
INSERT INTO `school` VALUES ('10300','南京信息工程大学');
INSERT INTO `school` VALUES ('10335','浙江大学');
INSERT INTO `school` VALUES ('10346','杭州师范大学');
INSERT INTO `school` VALUES ('10357','安徽大学');
INSERT INTO `school` VALUES ('10358','中国科学技术大学');
INSERT INTO `school` VALUES ('10359','合肥工业大学');
INSERT INTO `school` VALUES ('10360','安徽工业大学');
INSERT INTO `school` VALUES ('10361','安徽理工大学');
INSERT INTO `school` VALUES ('10486','武汉大学');
INSERT INTO `school` VALUES ('10487','华中科技大学');
INSERT INTO `school` VALUES ('10558','中山大学');
INSERT INTO `school` VALUES ('10561','华南理工大学');
INSERT INTO `school` VALUES ('10698','西安交通大学');
INSERT INTO `school` VALUES ('10699','西北工业大学');
INSERT INTO `school` VALUES ('INTL-001','Harvard University');
INSERT INTO `school` VALUES ('INTL-002','Reed College');
INSERT INTO `school` VALUES ('INTL-003','Massachusetts Institute of Technology (MIT)');
INSERT INTO `school` VALUES ('INTL-004','Stanford University');
INSERT INTO `school` VALUES ('INTL-005','California Institute of Technology (Caltech)');
INSERT INTO `school` VALUES ('INTL-006','Yale University');
INSERT INTO `school` VALUES ('INTL-007','Princeton University');
INSERT INTO `school` VALUES ('INTL-008','University of Cambridge');
INSERT INTO `school` VALUES ('INTL-009','University of Oxford');
INSERT INTO `school` VALUES ('INTL-010','Imperial College London');
INSERT INTO `school` VALUES ('INTL-011','University of Toronto');
INSERT INTO `school` VALUES ('INTL-012','University of British Columbia');
INSERT INTO `school` VALUES ('INTL-013','University of Melbourne');
INSERT INTO `school` VALUES ('INTL-014','University of Sydney');
INSERT INTO `school` VALUES ('INTL-015','University of Tokyo');
INSERT INTO `school` VALUES ('INTL-016','National University of Singapore');
INSERT INTO `major` VALUES (1,'计算机科学与技术','080901','','2026-02-01 21:56:59','2026-02-01 21:56:59');
INSERT INTO `major` VALUES (2,'软件工程','080902','','2026-02-01 22:32:41','2026-02-01 22:32:41');
INSERT INTO `major` VALUES (3,'网络工程','080903','','2026-02-01 22:34:50','2026-02-01 22:34:50');
INSERT INTO `major` VALUES (4,'人工智能','080717T','','2026-02-01 22:38:01','2026-02-01 22:38:01');
INSERT INTO `major` VALUES (5,'数据科学与大数据技术','080910T','','2026-02-02 20:33:22','2026-02-02 20:33:22');
INSERT INTO `major` VALUES (6,'信息安全','080904K','','2026-02-02 21:20:56','2026-02-02 21:20:56');
INSERT INTO `major` VALUES (7,'物联网工程','080905','','2026-02-02 21:21:23','2026-02-02 21:21:23');
INSERT INTO `major` VALUES (8,'数字媒体技术','080906','','2026-02-02 21:21:38','2026-02-02 21:21:38');
INSERT INTO `major` VALUES (9,'电子与计算机工程','080909T','','2026-02-02 21:51:04','2026-02-03 20:15:48');
INSERT INTO `course` VALUES ('0002','毛泽东思想和中国特色社会主义理论体系概论','0002',4.0,64,'public','required',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('0003','中国近现代史纲要','0003',2.0,32,'public','required',2,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('0004','思想道德修养与法律基础','0004',3.0,48,'public','required',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('0005','形势与政策','0005',1.0,16,'public','required',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('1001','大学英语（一）','1001',2.0,32,'public','required',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('1002','大学英语（二）','1002',2.0,32,'public','required',2,'active','2026-09-30 02:00:24','2026-09-30 02:00:24',NULL);
INSERT INTO `course` VALUES ('1003','大学英语（三）','1003',2.0,32,'public','required',3,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('1004','大学英语（四）','1004',2.0,32,'public','required',4,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('2002','线性代数','2002',3.0,48,'public','required',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('2003','概率论与数理统计','2003',3.0,48,'public','required',2,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('4004','面向对象程序设计（Java）','4004',3.5,56,'professional','required',2,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4005','数据结构','4005',4.0,64,'professional','required',3,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4006','计算机组成原理','4006',3.5,56,'professional','required',3,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4007','操作系统','4007',3.5,56,'professional','required',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4008','计算机网络','4008',3.5,56,'professional','required',4,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4009','数据库系统','4009',3.5,56,'professional','required',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4010','软件工程','4010',3.0,48,'professional','required',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','2');
INSERT INTO `course` VALUES ('4011','算法设计与分析','4011',3.0,48,'professional','required',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4012','离散数学','4012',3.0,48,'professional','required',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4013','数字逻辑电路','4013',3.0,48,'professional','required',2,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','9');
INSERT INTO `course` VALUES ('4014','汇编语言','4014',2.5,40,'professional','required',4,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4015','编译原理','4015',3.0,48,'professional','required',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('4016','计算机体系结构','4016',3.0,48,'professional','required',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','1');
INSERT INTO `course` VALUES ('5001','Python程序设计','5001',2.5,40,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','5');
INSERT INTO `course` VALUES ('5002','Web前端开发','5002',3.0,48,'elective','elective',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','2');
INSERT INTO `course` VALUES ('5003','移动应用开发','5003',3.0,48,'elective','elective',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','2');
INSERT INTO `course` VALUES ('5004','人工智能导论','5004',2.0,32,'elective','elective',4,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','4');
INSERT INTO `course` VALUES ('5005','机器学习','5005',3.0,48,'elective','elective',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','5');
INSERT INTO `course` VALUES ('5006','数据挖掘','5006',3.0,48,'elective','elective',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','5');
INSERT INTO `course` VALUES ('5007','大数据技术','5007',3.0,48,'elective','elective',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','5');
INSERT INTO `course` VALUES ('5008','云计算','5008',3.0,48,'elective','elective',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','3');
INSERT INTO `course` VALUES ('5009','物联网技术','5009',2.5,40,'elective','elective',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','7');
INSERT INTO `course` VALUES ('5010','网络安全','5010',3.0,48,'elective','elective',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','6');
INSERT INTO `course` VALUES ('5011','STM32单片机原理及其应用','5011',2.0,32,'elective','elective',4,'active','2026-02-05 09:09:50','2026-02-05 09:09:50','9');
INSERT INTO `course` VALUES ('5012','计算机图形学','5012',3.0,48,'elective','elective',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','8');
INSERT INTO `course` VALUES ('5013','人机交互','5013',2.5,40,'elective','elective',5,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','8');
INSERT INTO `course` VALUES ('5014','项目管理','5014',2.0,32,'elective','elective',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','2');
INSERT INTO `course` VALUES ('5015','软件测试','5015',2.5,40,'elective','elective',6,'active','2026-01-31 17:47:17','2026-01-31 17:47:17','2');
INSERT INTO `course` VALUES ('8001','体育（一）','8001',2.5,40,'public','required',1,'active','2026-09-30 02:00:24','2026-09-30 02:00:24',NULL);
INSERT INTO `course` VALUES ('8002','体育（二）','8002',2.5,40,'public','required',2,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('8003','体育（三）','8003',2.5,40,'public','required',3,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('8004','体育（四）','8004',2.5,40,'public','required',4,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9001','心理学','9001',2.0,32,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9002','经济学原理','9002',2.0,32,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9003','管理学原理','9003',2.0,32,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9004','音乐欣赏','9004',1.5,24,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9005','美术鉴赏','9005',1.5,24,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9006','环境保护与可持续发展','9006',2.0,32,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9007','创业基础','9007',1.5,24,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9008','职业规划','9008',1.0,16,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9009','文学鉴赏','9009',2.0,32,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `course` VALUES ('9010','哲学导论','9010',2.0,32,'elective','elective',1,'active','2026-01-31 17:47:17','2026-01-31 17:47:17',NULL);
INSERT INTO `student_info`
(`stuId`, `stuName`, `schoolId`, `age`, `gender`, `majorId`, `class`,
 `email`, `ethnicity`, `phone`, `birthDate`, `enrollment_year`, `education_system`) VALUES
('2023001','学生01','10361',22,NULL,1,NULL,NULL,NULL,NULL,NULL,'2023',NULL),
('2023002','学生02','10346',22,NULL,1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023003','学生03','10001',23,NULL,1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023004','学生04','INTL-001',22,NULL,1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023005','学生05','INTL-002',22,NULL,1,NULL,NULL,NULL,NULL,NULL,'2023',NULL),
('2023006','学生06','INTL-001',21,NULL,1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023007','学生07','10360',22,'male',1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023008','学生08','10361',25,'male',1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023009','学生09','10300',24,NULL,1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023010','学生10','10357',23,NULL,1,'class1',NULL,NULL,NULL,NULL,'2023',NULL),
('2023011','学生11','10357',22,'female',2,'class2',NULL,NULL,NULL,NULL,'2023',NULL),
('2023012','学生12','10357',21,'male',5,'class5',NULL,NULL,NULL,NULL,'2023',NULL),
('2023013','学生13','10361',22,'male',3,'class3',NULL,NULL,NULL,NULL,'2021','5'),
('2023014','学生14','10361',22,'male',3,'class5',NULL,NULL,NULL,NULL,'2021','4'),
('2023015','学生15','10361',22,'male',5,'class2',NULL,NULL,NULL,NULL,'2020','5');
INSERT INTO `score` VALUES ('2023002','0002',99,'A');
-- 

