package com.example.wry01.demostu.Repository;

import com.example.wry01.demostu.model.MajorPOJO;
import com.example.wry01.demostu.vo.MajorVO;
import org.springframework.jdbc.core.BeanPropertyRowMapper;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public class MajorRepository {

    private final JdbcTemplate jdbcTemplate;

    public MajorRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // 查询
    public List<MajorPOJO> findAll() {
        String sql = """
            SELECT majorId, majorId, majorCode,
                   description, createTime, updateTime
            FROM wry.major
            ORDER BY createTime DESC
        """;

        return jdbcTemplate.query(sql, (rs, i) ->
                new MajorPOJO(
                        rs.getString("majorId"),
                        rs.getString("majorId"),
                        rs.getString("majorCode"),
                        rs.getString("description"),
                        rs.getTimestamp("createTime").toLocalDateTime(),
                        rs.getTimestamp("updateTime").toLocalDateTime()
                )
        );
    }

    // ✅ 新增专业（核心）
    public boolean insert(MajorPOJO major) {
        String sql = """
            INSERT INTO wry.major
            (majorId, majorCode, description, createTime, updateTime)
            VALUES (?, ?, ?, NOW(), NOW())
        """;

        return jdbcTemplate.update(
                sql,
                major.getMajorName(),
                major.getMajorCode(),
                major.getDescription()
        ) == 1;
    }

    public boolean deleteById(String id) {
        String sql = "DELETE FROM wry.major WHERE majorId = ?";
        return jdbcTemplate.update(sql, id) == 1;
    }

    public boolean update(MajorPOJO major) {
        String sql = """
        UPDATE wry.major
        SET majorId = ?, majorCode = ?, description = ?, updateTime = NOW()
        WHERE majorId = ?
    """;

        return jdbcTemplate.update(
                sql,
                major.getMajorName(),
                major.getMajorCode(),
                major.getDescription(),
                major.getMajorId()
        ) == 1;
    }

    public List<MajorVO> findAllWithStats() {
        String sql = """
        SELECT
            m.majorId   AS majorId,
            m.majorName AS majorName,
            m.majorCode AS majorCode,
            COUNT(c.courseId) AS courseCount,
            COALESCE(SUM(c.credit),0) AS totalCredit,
            m.createTime AS createTime
        FROM major m
        LEFT JOIN course c ON c.majorId = m.majorId
        GROUP BY m.majorId
        ORDER BY m.createTime DESC
    """;

        return jdbcTemplate.query(
                sql,
                new BeanPropertyRowMapper<>(MajorVO.class)
        );
    }

}


