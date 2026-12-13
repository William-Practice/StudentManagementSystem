package io.github.williampractice.sms.repository;

import io.github.williampractice.sms.model.ScorePOJO;
import io.github.williampractice.sms.model.StudentInfoPOJO;
import io.github.williampractice.sms.vo.CourseScoreVO;
import io.github.williampractice.sms.vo.StudentGradeVO;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.LinkedHashMap;
import java.util.Map;

@Repository
public class ScoreRepository {

    private static final Logger logger =
            LogManager.getLogger(ScoreRepository.class);

    private final JdbcTemplate jdbcTemplate;

    public ScoreRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    /* =====================================================
       1️⃣ getScoresByStudentId
       ===================================================== */

    public List<ScorePOJO> getScoresByStudentId(String studentId) {

        String sql = """
            SELECT c.courseName,
                   c.credit,
                   s.score,
                   s.grade
            FROM score s
            JOIN course c ON s.courseId = c.courseId
            WHERE s.stuId = ?
        """;

        try {
            return jdbcTemplate.query(
                    sql,
                    scoreRowMapper,
                    studentId
            );
        } catch (Exception e) {
            logger.error("获取学生成绩失败 | studentId={}", studentId, e);
            return List.of();
        }
    }

    /* =====================================================
       2️⃣ getStudentsWithSchool
       ===================================================== */

    public List<StudentInfoPOJO> getStudentsWithSchool() {

        String sql = """
            SELECT s.stuId,
                   s.stuName,
                   s.gender,
                   s.age,
                   s.majorId,
                   s.`class`,
                   s.enrollment_year,
                   s.education_system,
                   s.email,
                   s.phone,
                   s.birthDate,
                   s.ethnicity,
                   s.schoolId,
                   (SELECT SUM(sc.score * c.credit) / NULLIF(SUM(c.credit), 0)
                    FROM score sc
                    JOIN course c ON c.courseId = sc.courseId
                    WHERE sc.stuId = s.stuId) AS score
            FROM student_info s;
        """;

        try {
            return jdbcTemplate.query(
                    sql,
                    studentRowMapper
            );
        } catch (Exception e) {
            logger.error("获取学生列表失败", e);
            return List.of();
        }
    }

    /* =====================================================
       RowMapper：Score
       ===================================================== */

    private final RowMapper<ScorePOJO> scoreRowMapper =
            new RowMapper<>() {
                @Override
                public ScorePOJO mapRow(ResultSet rs, int rowNum)
                        throws SQLException {

                    return new ScorePOJO(
                            rs.getString("courseName"),
                            rs.getInt("credit"),
                            rs.getDouble("score"),
                            rs.getString("grade")
                    );
                }
            };

    /* =====================================================
       RowMapper：Student
       ===================================================== */

    private final RowMapper<StudentInfoPOJO> studentRowMapper =
            new RowMapper<>() {
                @Override
                public StudentInfoPOJO mapRow(ResultSet rs, int rowNum)
                        throws SQLException {

                    return new StudentInfoPOJO(
                            rs.getString("stuId"),
                            rs.getString("stuName"),
                            rs.getString("gender"),
                            rs.getInt("age"),
                            rs.getString("majorId"),
                            rs.getString("class"),
                            rs.getString("enrollment_year"),
                            rs.getString("education_system"),
                            rs.getString("email"),
                            rs.getString("phone"),
                            rs.getDate("birthDate"),
                            rs.getString("ethnicity"),
                            rs.getString("schoolId"),
                            getDouble(rs, "score")
                    );
                }
            };

        /* =====================================================
       查询学生 + 每门课程成绩
       ===================================================== */

    public List<StudentGradeVO> findStudentsWithScore() {

        String sql = """
            SELECT st.stuId,
                   st.stuName,
                   totals.score AS score,
                   c.courseId,
                   c.courseName,
                   c.credit,
                   s.score AS courseScore,
                   s.grade
            FROM student_info st
            LEFT JOIN (
                SELECT sc.stuId,
                       SUM(sc.score * c.credit) / NULLIF(SUM(c.credit), 0) AS score
                FROM score sc
                JOIN course c ON c.courseId = sc.courseId
                GROUP BY sc.stuId
            ) totals ON totals.stuId = st.stuId
            LEFT JOIN score s ON s.stuId = st.stuId
            LEFT JOIN course c ON c.courseId = s.courseId
            ORDER BY totals.score DESC, st.stuId, c.courseId
        """;

        logger.info("查询学生及其成绩");

        try {
            Map<String, StudentGradeVO> students = new LinkedHashMap<>();
            jdbcTemplate.query(sql, rs -> {
                String studentId = rs.getString("stuId");
                StudentGradeVO student = students.get(studentId);
                if (student == null) {
                    student = new StudentGradeVO(studentId, rs.getString("stuName"),
                            getDouble(rs, "score"));
                    students.put(studentId, student);
                }

                String courseId = rs.getString("courseId");
                if (courseId != null) {
                    student.getCourses().add(new CourseScoreVO(
                            courseId,
                            getString(rs, "courseName"),
                            getDouble(rs, "credit"),
                            getDouble(rs, "courseScore"),
                            getString(rs, "grade")));
                }
            });
            return List.copyOf(students.values());
        } catch (Exception e) {
            logger.error("查询学生成绩失败", e);
            return List.of();
        }
    }

    private static String getString(ResultSet rs, String column) throws SQLException {
        return rs.getString(column);
    }

    private static Double getDouble(ResultSet rs, String column) throws SQLException {
        Object value = rs.getObject(column);
        return value == null ? null : ((Number) value).doubleValue();
    }

}
