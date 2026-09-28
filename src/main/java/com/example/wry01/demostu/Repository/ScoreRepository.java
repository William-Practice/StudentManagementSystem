package com.example.wry01.demostu.Repository;

import com.example.wry01.demostu.model.ScorePOJO;
import com.example.wry01.demostu.model.StudentInfoPOJO;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;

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
            SELECT stuId,
                   stuName,
                   gender,
                   age,
                   majorId,
                   class,
                   enrollment_year,
                   education_system,
                   email,
                   phone,
                   birthDate,
                   ethnicity,
                   schoolId,
                   stuScore
            FROM student_info;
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
                            rs.getDouble("stuScore")
                    );
                }
            };

        /* =====================================================
       查询学生 + 分数（stuScore）
       ===================================================== */

    public List<StudentInfoPOJO> findStudentsWithScore() {

        String sql = """
            SELECT stuId,
                   stuName,
                   gender,
                   age,
                   majorId,
                   class,
                   enrollment_year,
                   education_system,
                   email,
                   phone,
                   birthDate,
                   ethnicity,
                   schoolId,
                   stuScore
            FROM student_info
            ORDER BY stuScore DESC
        """;

        logger.info("查询学生及其成绩");

        try {
            return jdbcTemplate.query(sql, studentRowMapper);
        } catch (Exception e) {
            logger.error("查询学生成绩失败", e);
            return List.of();
        }
    }

}
