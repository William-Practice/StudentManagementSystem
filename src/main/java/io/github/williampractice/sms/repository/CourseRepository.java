package io.github.williampractice.sms.repository;

import io.github.williampractice.sms.model.CoursePOJO;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public class CourseRepository {

    private static final org.slf4j.Logger logger = org.slf4j.LoggerFactory.getLogger(CourseRepository.class);

    private final JdbcTemplate jdbcTemplate;

    public CourseRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<CoursePOJO> findByMajorId(String majorId) {
        String sql = """
            SELECT courseId, majorId, courseName, courseCode, credit, `hour`, status, courseType, courseNature, semester, createTime
            FROM course
            WHERE majorId = ?
            ORDER BY createTime DESC
        """;

        List<java.util.Map<String, Object>> rows = jdbcTemplate.queryForList(sql, majorId);
        if (!rows.isEmpty()) {
            logger.debug("course row keys: {}", rows.get(0).keySet());
        }

        java.util.List<CoursePOJO> result = new java.util.ArrayList<>();
        for (java.util.Map<String, Object> row : rows) {
            result.add(mapRow(row));
        }
        return result;
    }

    /**
     * 一次查出全部活跃课程，按 majorId 分组返回。
     * 供专业列表页使用，避免前端对每个专业逐个请求造成 N+1。
     */
    public java.util.Map<String, List<CoursePOJO>> findAllGroupedByMajor() {
        String sql = """
            SELECT courseId, majorId, courseName, courseCode, credit, `hour`, status, courseType, courseNature, semester, createTime
            FROM course
            WHERE majorId IS NOT NULL AND status = 'active'
            ORDER BY majorId, createTime DESC
        """;

        java.util.Map<String, List<CoursePOJO>> grouped = new java.util.LinkedHashMap<>();
        for (java.util.Map<String, Object> row : jdbcTemplate.queryForList(sql)) {
            CoursePOJO course = mapRow(row);
            grouped.computeIfAbsent(course.getMajorId(), k -> new java.util.ArrayList<>()).add(course);
        }
        return grouped;
    }

    /**
     * 把一行 SQL 结果映射成 CoursePOJO。
     * 列名兼容 camelCase / snake_case，避免换库或改列名时整表取不到数据。
     */
    private CoursePOJO mapRow(java.util.Map<String, Object> row) {
        String courseId = getFirstString(row, "courseId", "course_id", "courseid");
        String majorId = getFirstString(row, "majorId", "major_id", "majorid");
        String courseName = getFirstString(row, "courseName", "course_name", "coursename");
        String courseCode = getFirstString(row, "courseCode", "course_code", "coursecode");
        Double credit = getFirstDouble(row, "credit", "credits");

        Integer hours = null;
        Object hoursObj = getFirstObject(row, "hour", "hours", "class_hours", "classHours");
        if (hoursObj != null) {
            try {
                if (hoursObj instanceof Number) hours = ((Number) hoursObj).intValue();
                else hours = Integer.parseInt(hoursObj.toString());
            } catch (Exception ignored) {}
        }

        String status = getFirstString(row, "status", "course_status", "status_code");
        String courseType = getFirstString(row, "courseType", "course_type", "coursetype");
        String courseNature = getFirstString(row, "courseNature", "course_nature", "coursenature");
        Integer semester = getFirstInteger(row, "semester", "term");

        java.time.LocalDateTime createTime = null;
        Object ct = getFirstObject(row, "createTime", "create_time", "createtime");
        if (ct instanceof java.sql.Timestamp) {
            createTime = ((java.sql.Timestamp) ct).toLocalDateTime();
        } else if (ct instanceof java.time.LocalDateTime) {
            createTime = (java.time.LocalDateTime) ct;
        } else if (ct != null) {
            try {
                createTime = java.time.LocalDateTime.parse(ct.toString());
            } catch (Exception ignored) {}
        }

        return new CoursePOJO(
                courseId,
                majorId,
                courseName,
                courseCode,
                credit,
                hours,
                status,
                courseType,
                courseNature,
                semester,
                createTime
        );
    }

    // 辅助方法：从 map 中尝试多个可能的键并返回第一个非空字符串
    private String getFirstString(java.util.Map<String, Object> row, String... keys) {
        for (String k : keys) {
            if (row.containsKey(k) && row.get(k) != null) {
                return String.valueOf(row.get(k));
            }
        }
        return null;
    }

    private Object getFirstObject(java.util.Map<String, Object> row, String... keys) {
        for (String k : keys) {
            if (row.containsKey(k) && row.get(k) != null) {
                return row.get(k);
            }
        }
        return null;
    }

    private Double getFirstDouble(java.util.Map<String, Object> row, String... keys) {
        Object o = getFirstObject(row, keys);
        if (o == null) return null;
        if (o instanceof Number) return ((Number) o).doubleValue();
        try { return Double.parseDouble(o.toString()); } catch (Exception e) { return null; }
    }

    private Integer getFirstInteger(java.util.Map<String, Object> row, String... keys) {
        Object o = getFirstObject(row, keys);
        if (o == null) return null;
        if (o instanceof Number) return ((Number) o).intValue();
        try { return Integer.parseInt(o.toString()); } catch (Exception e) { return null; }
    }

    public boolean insert(CoursePOJO course) {
        // 增加 status 插入项（若为空则默认 active）
        String sql = """
            INSERT INTO course (courseId, majorId, courseName, courseCode, credit, `hour`, status, courseType, courseNature, semester, createTime)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())
        """;

        String id = java.util.UUID.randomUUID().toString();

        String status = course.getStatus() == null ? "active" : course.getStatus();
        String courseNature = course.getCourseNature() == null ? "elective" : course.getCourseNature();

        return jdbcTemplate.update(sql,
            id,
            course.getMajorId(),
            course.getCourseName(),
            course.getCourseCode(),
            course.getCredit(),
            course.getHours(),
            status,
            course.getCourseType(),
            courseNature,
            course.getSemester()
        ) == 1;
    }

    public boolean update(CoursePOJO course) {
        String sql = """
            UPDATE course
            SET majorId = ?, courseName = ?, courseCode = ?, credit = ?, `hour` = ?,
                status = ?, courseType = ?, courseNature = ?, semester = ?, updateTime = NOW()
            WHERE courseId = ?
        """;
        return jdbcTemplate.update(sql,
            course.getMajorId(),
            course.getCourseName(),
            course.getCourseCode(),
            course.getCredit(),
            course.getHours(),
            course.getStatus(),
            course.getCourseType(),
            course.getCourseNature(),
            course.getSemester(),
            course.getCourseId()
        ) == 1;
    }

    public boolean deleteById(String courseId) {
        String sql = "DELETE FROM course WHERE courseId = ?";
        return jdbcTemplate.update(sql, courseId) == 1;
    }
}
