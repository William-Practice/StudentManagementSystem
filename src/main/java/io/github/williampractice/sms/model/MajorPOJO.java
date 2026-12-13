package io.github.williampractice.sms.model;

import java.time.LocalDateTime;

public class MajorPOJO {

    private String majorId;        // 主键
    private String majorName;      // 专业名称
    private String majorCode;      // 专业代码
    private String description;    // 描述
    private LocalDateTime createTime;
    private LocalDateTime updateTime;

    public MajorPOJO() {}

    public MajorPOJO(String majorId, String majorName, String majorCode,
                     String description, LocalDateTime createTime,
                     LocalDateTime updateTime) {
        this.majorId = majorId;
        this.majorName = majorName;
        this.majorCode = majorCode;
        this.description = description;
        this.createTime = createTime;
        this.updateTime = updateTime;
    }

    public String getMajorId() {
        return majorId;
    }

    public void setMajorId(String majorId) {
        this.majorId = majorId;
    }

    public String getMajorName() {
        return majorName;
    }

    public void setMajorName(String majorName) {
        this.majorName = majorName;
    }

    public String getMajorCode() {
        return majorCode;
    }

    public void setMajorCode(String majorCode) {
        this.majorCode = majorCode;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public LocalDateTime getCreateTime() {
        return createTime;
    }

    public void setCreateTime(LocalDateTime createTime) {
        this.createTime = createTime;
    }

    public LocalDateTime getUpdateTime() {
        return updateTime;
    }

    public void setUpdateTime(LocalDateTime updateTime) {
        this.updateTime = updateTime;
    }
}
