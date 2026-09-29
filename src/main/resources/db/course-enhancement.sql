-- 课程库完善：补齐英语/体育，并增加课程性质、开课学期
-- 执行前请确认当前数据库为 wry。

ALTER TABLE course
    ADD COLUMN courseNature VARCHAR(20) NULL AFTER courseType,
    ADD COLUMN semester TINYINT NULL AFTER courseNature;

UPDATE course
SET courseNature = CASE
    WHEN courseType IN ('professional', 'public') THEN 'required'
    ELSE 'elective'
END
WHERE courseNature IS NULL;

UPDATE course SET semester = CASE courseId
    WHEN '0002' THEN 1
    WHEN '0003' THEN 2
    WHEN '0004' THEN 1
    WHEN '0005' THEN 1
    WHEN '1001' THEN 1
    WHEN '1002' THEN 2
    WHEN '1003' THEN 3
    WHEN '1004' THEN 4
    WHEN '2002' THEN 1
    WHEN '2003' THEN 2
    WHEN '4012' THEN 1
    WHEN '4004' THEN 2
    WHEN '4013' THEN 2
    WHEN '4005' THEN 3
    WHEN '4006' THEN 3
    WHEN '4007' THEN 5
    WHEN '4008' THEN 4
    WHEN '4009' THEN 5
    WHEN '4010' THEN 6
    WHEN '4011' THEN 5
    WHEN '4014' THEN 4
    WHEN '4015' THEN 6
    WHEN '4016' THEN 6
    WHEN '5001' THEN 1
    WHEN '5002' THEN 5
    WHEN '5003' THEN 6
    WHEN '5004' THEN 4
    WHEN '5005' THEN 5
    WHEN '5006' THEN 6
    WHEN '5007' THEN 6
    WHEN '5008' THEN 6
    WHEN '5009' THEN 5
    WHEN '5010' THEN 5
    WHEN '5011' THEN 4
    WHEN '5012' THEN 5
    WHEN '5013' THEN 5
    WHEN '5014' THEN 6
    WHEN '5015' THEN 6
    WHEN '8001' THEN 1
    WHEN '8002' THEN 2
    WHEN '8003' THEN 3
    WHEN '8004' THEN 4
    ELSE 1
END
WHERE semester IS NULL;

INSERT INTO course
    (courseId, majorId, courseName, courseCode, credit, `hour`, status, courseType, courseNature, semester)
SELECT '1002', NULL, '大学英语（二）', '1002', 2.0, 32, 'active', 'public', 'required', 2
WHERE NOT EXISTS (SELECT 1 FROM course WHERE courseId = '1002');

INSERT INTO course
    (courseId, majorId, courseName, courseCode, credit, `hour`, status, courseType, courseNature, semester)
SELECT '8001', NULL, '体育（一）', '8001', 2.5, 40, 'active', 'public', 'required', 1
WHERE NOT EXISTS (SELECT 1 FROM course WHERE courseId = '8001');
