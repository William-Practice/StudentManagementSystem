-- ============================================================
-- demo-data.sql — 演示数据（虚构，可随时删）
-- 执行顺序：先 schema.sql，再本文件
-- ============================================================

SET NAMES utf8mb4;

-- ------------------------------------------------------------
-- 学校
-- ------------------------------------------------------------
INSERT INTO `school` (`schoolId`, `schoolName`) VALUES
('S001', '示例大学'),
('S002', '示例职业技术学院');

-- ------------------------------------------------------------
-- 专业
-- ------------------------------------------------------------
INSERT INTO `major` (`majorId`, `majorName`, `majorCode`, `description`) VALUES
('CS001', '计算机科学与技术', '080901', '偏系统与算法，含软件与硬件基础课'),
('SE001', '软件工程',       '080902', '偏工程实践，含项目管理与测试课程'),
('NET001','网络安全',       '080911', '偏安全攻防，含密码学与渗透测试');

-- ------------------------------------------------------------
-- 课程
--    公共必修（majorId 为 NULL，任何专业都能选）
--    专业必修 / 专业选修（绑定 majorId）
-- ------------------------------------------------------------
INSERT INTO `course`
(`courseId`, `majorId`, `courseName`, `courseCode`, `credit`, `hour`,
 `status`, `courseType`, `courseNature`, `semester`) VALUES
-- 公共课
('1002', NULL,    '大学英语（二）',   '1002', 2.0, 32, 'active', 'public',      'required', 2),
('8001', NULL,    '体育（一）',       '8001', 2.5, 40, 'active', 'public',      'required', 1),
('8002', NULL,    '体育（二）',       '8002', 2.5, 40, 'active', 'public',      'required', 2),
('4001', NULL,    '高等数学（一）',   '4001', 4.0, 64, 'active', 'public',      'required', 1),
-- 计算机专业
('2002', 'CS001', '数据结构',         '2002', 3.5, 56, 'active', 'professional','required', 3),
('2003', 'CS001', '操作系统',         '2003', 3.5, 56, 'active', 'professional','required', 4),
('2011', 'CS001', '编译原理',         '2011', 3.0, 48, 'active', 'professional','required', 5),
-- 软件工程专业
('3001', 'SE001', '软件工程导论',     '3001', 3.0, 48, 'active', 'professional','required', 3),
('3002', 'SE001', '软件测试技术',     '3002', 2.5, 40, 'active', 'professional','required', 5),
('3010', 'SE001', 'Web 应用开发',     '3010', 2.0, 32, 'active', 'professional','elective', 4),
-- 网络安全专业
('5001', 'NET001','信息安全导论',     '5001', 3.0, 48, 'active', 'professional','required', 3),
('5002', 'NET001','密码学基础',       '5002', 2.5, 40, 'active', 'professional','required', 5);

-- ------------------------------------------------------------
-- 学生
-- ------------------------------------------------------------
INSERT INTO `student_info`
(`stuId`, `stuName`, `gender`, `age`, `majorId`, `class`,
 `enrollment_year`, `education_system`, `email`, `phone`,
 `birthDate`, `ethnicity`, `schoolId`, `stuScore`) VALUES
('2023001', '张一', '男', 20, 'CS001',  '计算机科学与技术1班', '2023', '四年制', 'zhangyi@example.com',  '13800000001', '2003-04-12', '汉族', 'S001', 88.50),
('2023002', '李二', '女', 20, 'CS001',  '计算机科学与技术1班', '2023', '四年制', 'lier@example.com',    '13800000002', '2003-07-19', '汉族', 'S001', 91.20),
('2023003', '王三', '男', 20, 'SE001',  '软件工程1班',        '2023', '四年制', 'wangsan@example.com', '13800000003', '2003-02-05', '汉族', 'S001', 79.80),
('2023004', '赵四', '女', 19, 'SE001',  '软件工程2班',        '2023', '四年制', 'zhaosi@example.com',  '13800000004', '2004-11-30', '回族', 'S001', 85.00),
('2023005', '孙五', '男', 21, 'NET001', '网络安全1班',        '2023', '四年制', 'sunwu@example.com',   '13800000005', '2002-09-22', '汉族', 'S001', 76.40),
('2023006', '周六', '女', 20, 'NET001', '网络安全1班',        '2023', '四年制', 'zhouliu@example.com', '13800000006', '2003-06-16', '满族', 'S002', 83.10);

-- ------------------------------------------------------------
-- 成绩（每个学生 3-4 门，保证 JOIN 后页面有数据）
-- ------------------------------------------------------------
INSERT INTO `score` (`stuId`, `courseId`, `score`, `grade`) VALUES
('2023001', '1002', 86.0, 'B'),
('2023001', '8001', 92.0, 'A'),
('2023001', '2002', 88.0, 'B'),
('2023001', '2003', 84.0, 'B'),

('2023002', '1002', 94.0, 'A'),
('2023002', '8001', 88.0, 'B'),
('2023002', '2002', 96.0, 'A'),
('2023002', '2003', 90.0, 'A'),

('2023003', '1002', 78.0, 'C'),
('2023003', '3001', 82.0, 'B'),
('2023003', '3002', 76.0, 'C'),

('2023004', '1002', 88.0, 'B'),
('2023004', '3001', 86.0, 'B'),
('2023004', '3010', 84.0, 'B'),

('2023005', '1002', 72.0, 'C'),
('2023005', '5001', 80.0, 'B'),
('2023005', '5002', 74.0, 'C'),

('2023006', '1002', 90.0, 'A'),
('2023006', '5001', 84.0, 'B'),
('2023006', '5002', 82.0, 'B');
-- 

-- ============================================================
-- 公共课与任选课的成绩示例
-- 约定：course.majorId IS NULL 表示该课不归属任何专业，
--       即全校公共必修（courseType='public'）或全校任选（'elective'）。
-- 公共必修：全员修读；任选：每生固定 2 门。
-- 分数由 CRC32 确定性生成（60.0–100.0），幂等可重跑。
-- ============================================================
INSERT IGNORE INTO score (stuId, courseId, score, grade)
SELECT s.stuId, c.courseId,
       ROUND(60 + (CRC32(CONCAT('pub', s.stuId, c.courseId)) % 401) / 10, 1), NULL
FROM student_info s
JOIN course c ON c.majorId IS NULL AND c.courseType = 'public' AND c.status = 'active';

INSERT IGNORE INTO score (stuId, courseId, score, grade)
SELECT x.stuId, x.courseId,
       ROUND(60 + (CRC32(CONCAT('ele', x.stuId, x.courseId)) % 401) / 10, 1), NULL
FROM (
  SELECT s.stuId, c.courseId,
         ROW_NUMBER() OVER (PARTITION BY s.stuId
                            ORDER BY CRC32(CONCAT(s.stuId, c.courseId))) rn
  FROM student_info s
  JOIN course c ON c.majorId IS NULL AND c.courseType = 'elective' AND c.status = 'active'
) x
WHERE x.rn <= 2;
