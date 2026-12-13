package io.github.williampractice.sms.repository;

import io.github.williampractice.sms.model.StudentInfoPOJO;
import io.github.williampractice.sms.vo.StudentVO;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.BeanPropertyRowMapper;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;

@Repository
public class StudentRepository {

    private static final Logger logger =
            LogManager.getLogger(StudentRepository.class);

    private final JdbcTemplate jdbcTemplate;

    public StudentRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    /* =====================================================
       查询全部学生
       ===================================================== */

    public List<StudentInfoPOJO> findAll() {

        String sql = """
        SELECT
            s.stuId,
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
        FROM student_info s
    """;

        logger.info("查询所有学生");

        return jdbcTemplate.query(sql, studentRowMapper);
    }


    /* =====================================================
       按 ID 查询
       ===================================================== */

    public StudentInfoPOJO findById(String studentId) {

        String sql = """
        SELECT
            s.stuId,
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
        FROM student_info s
        WHERE s.stuId = ?
    """;

        logger.info("查询学生 | studentId={}", studentId);

        return jdbcTemplate.query(
                sql,
                studentRowMapper,
                studentId
        ).stream().findFirst().orElse(null);
    }

    /* =====================================================
       新增学生
       ===================================================== */

    public boolean insert(StudentInfoPOJO student) {

        String sql = """
            INSERT INTO student_info
            (stuId, stuName, gender, age, majorId, class,
             enrollment_year, education_system, email, phone,
             birthDate, ethnicity, schoolId)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """;

        logger.info("新增学生 | {}", student.getStudentId());

        try {
            int rows = jdbcTemplate.update(
                    sql,
                    student.getStudentId(),
                    student.getName(),
                    student.getGender(),
                    student.getAge() > 0 ? student.getAge() : null,
                    student.getMajorId(),
                    student.getClassName(),
                    student.getEnrollmentYear(),
                    student.getEducationSystem(),
                    student.getEmail(),
                    student.getPhone(),
                    student.getBirthDate(),
                    student.getEthnicity(),
                    student.getSchoolId()
            );

            return rows == 1;

        } catch (DuplicateKeyException e) {
            logger.warn("学生已存在 | {}", student.getStudentId());
            return true;
        }
    }

    /* =====================================================
       更新学生
       ===================================================== */

    public boolean update(StudentInfoPOJO student) {

        String sql = """
            UPDATE student_info SET
                stuName = ?, gender = ?, age = ?, majorId = ?, class = ?,
                enrollment_year = ?, education_system = ?, email = ?, phone = ?,
                birthDate = ?, ethnicity = ?, schoolId = ?
            WHERE stuId = ?
        """;

        logger.info("更新学生 | {}", student.getStudentId());

        int rows = jdbcTemplate.update(
                sql,
                student.getName(),
                student.getGender(),
                student.getAge(),
                student.getMajorId(),
                student.getClassName(),
                student.getEnrollmentYear(),
                student.getEducationSystem(),
                student.getEmail(),
                student.getPhone(),
                student.getBirthDate(),
                student.getEthnicity(),
                student.getSchoolId(),
                student.getStudentId()
        );

        return rows > 0;
    }

    /* =====================================================
       删除学生
       ===================================================== */

    public boolean deleteById(String studentId) {

        String sql = "DELETE FROM student_info WHERE stuId = ?";

        logger.info("删除学生 | {}", studentId);

        int rows = jdbcTemplate.update(sql, studentId);
        return rows > 0;
    }

    /* =====================================================
       RowMapper（核心）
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
                            getNullableDouble(rs, "score")
                    );
                }
            };

        /* =====================================================
       保存学生（存在则更新，不存在则新增）
       ===================================================== */

    public boolean save(StudentInfoPOJO student) {

        if (student == null || student.getStudentId() == null ||
                student.getStudentId().isBlank()) {

            logger.error("保存学生失败：student 或 studentId 为空");
            return false;
        }

        logger.info("保存学生 | studentId={}", student.getStudentId());

        StudentInfoPOJO existing = findById(student.getStudentId());

        if (existing == null) {
            // 不存在 → 新增
            logger.debug("学生不存在，执行 insert | {}", student.getStudentId());
            return insert(student);
        } else {
            // 已存在 → 更新
            logger.debug("学生已存在，执行 update | {}", student.getStudentId());
            return update(student);
        }
    }

    public List<StudentVO> findAllWithMajor() {
        String sql = """
            SELECT
                s.stuId   AS studentId,
                s.stuName      AS name,
                s.gender,
                s.age,
                m.majorName   AS major,
                s.class   AS className,
                (SELECT SUM(sc.score * c.credit) / NULLIF(SUM(c.credit), 0)
                 FROM score sc
                 JOIN course c ON c.courseId = sc.courseId
                 WHERE sc.stuId = s.stuId) AS score
            FROM student_info s
            LEFT JOIN major m ON s.majorId = m.majorId
        """;

        return jdbcTemplate.query(sql, new BeanPropertyRowMapper<>(StudentVO.class));
    }

    private static Double getNullableDouble(ResultSet rs, String column) throws SQLException {
        Object value = rs.getObject(column);
        return value == null ? null : ((Number) value).doubleValue();
    }

}

