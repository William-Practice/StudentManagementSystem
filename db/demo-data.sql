-- 演示成绩数据（依赖 db/schema.sql 已导入的学校/专业/课程/学生基础数据）
-- 本文件只负责成绩：专业课程、公共必修、任选课三类。
-- 分数由 CRC32 确定性生成（60.0–100.0），幂等可重跑。
-- 约定：course.majorId IS NULL 表示不归属专业，即公共必修或全校任选。

-- 1 专业课程：按学生专业挂靠，修读本专业全部活跃课程
INSERT IGNORE INTO score (stuId, courseId, score, grade)
SELECT s.stuId, c.courseId,
       ROUND(60 + (CRC32(CONCAT(s.stuId, c.courseId)) % 401) / 10, 1), NULL
FROM student_info s
JOIN course c ON c.majorId = s.majorId AND c.status = 'active';

-- 2 公共必修：全员修读（思政、外语、数理、体育共 14 门）
INSERT IGNORE INTO score (stuId, courseId, score, grade)
SELECT s.stuId, c.courseId,
       ROUND(60 + (CRC32(CONCAT('pub', s.stuId, c.courseId)) % 401) / 10, 1), NULL
FROM student_info s
JOIN course c ON c.majorId IS NULL AND c.courseType = 'public' AND c.status = 'active';

-- 3 任选课：每生确定性挑 2 门（9001–9010）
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
