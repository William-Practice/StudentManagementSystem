package io.github.williampractice.sms.repository;

import io.github.williampractice.sms.model.MajorPOJO;
import io.github.williampractice.sms.vo.MajorVO;
import org.springframework.jdbc.core.BeanPropertyRowMapper;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;

@Repository
public class MajorRepository {

    private final JdbcTemplate jdbcTemplate;

    public MajorRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    /** 仅 DateTime 列可能为空的场景安全转换 */
    private LocalDateTime toLocal(ResultSet rs, String column) throws SQLException {
        Timestamp ts = rs.getTimestamp(column);
        return ts == null ? null : ts.toLocalDateTime();
    }

    // 查询全部专业
    public List<MajorPOJO> findAll() {
        String sql = """
            SELECT majorId, majorName, majorCode, description, createTime, updateTime
            FROM major
            ORDER BY createTime DESC
        """;

        return jdbcTemplate.query(sql, (rs, i) ->
                new MajorPOJO(
                        rs.getString("majorId"),
                        rs.getString("majorName"),
                        rs.getString("majorCode"),
                        rs.getString("description"),
                        toLocal(rs, "createTime"),
                        toLocal(rs, "updateTime")
                )
        );
    }

    // 新增专业：majorId 由表自增生成，只写业务列
    public boolean insert(MajorPOJO major) {
        String sql = """
            INSERT INTO major (majorName, majorCode, description)
            VALUES (?, ?, ?)
        """;

        return jdbcTemplate.update(
                sql,
                major.getMajorName(),
                major.getMajorCode(),
                major.getDescription()
        ) == 1;
    }

    public boolean deleteById(String id) {
        String sql = "DELETE FROM major WHERE majorId = ?";
        return jdbcTemplate.update(sql, id) == 1;
    }

    // 修改专业：主键不变，只更新名称、代码、描述
    public boolean update(MajorPOJO major) {
        String sql = """
            UPDATE major
            SET majorName = ?, majorCode = ?, description = ?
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

    // 专业列表 + 课程数 + 学分合计（单条 SQL）
    public List<MajorVO> findAllWithStats() {
        String sql = """
            SELECT
                m.majorId   AS majorId,
                m.majorName AS majorName,
                m.majorCode AS majorCode,
                COUNT(c.courseId) AS courseCount,
                COALESCE(SUM(c.credit), 0) AS totalCredit,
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
