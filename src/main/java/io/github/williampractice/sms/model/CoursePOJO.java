package io.github.williampractice.sms.model;

import java.time.LocalDateTime;

public class CoursePOJO {
    private String courseId;
    private String majorId;
    private String courseName;
    private String courseCode;
    private Double credit;
    private Integer hours;
    private String status; // active/pending/closed
    private String courseType;
    private String courseNature; // required/elective
    private Integer semester; // 1-8
    private LocalDateTime createTime;

    public CoursePOJO() {}

    public CoursePOJO(String courseId, String majorId, String courseName, String courseCode, Double credit, Integer hours, String status, String courseType, String courseNature, Integer semester, LocalDateTime createTime) {
        this.courseId = courseId;
        this.majorId = majorId;
        this.courseName = courseName;
        this.courseCode = courseCode;
        this.credit = credit;
        this.hours = hours;
        this.status = status;
        this.courseType = courseType;
        this.courseNature = courseNature;
        this.semester = semester;
        this.createTime = createTime;
    }

    public String getCourseId() {
        return courseId;
    }

    public void setCourseId(String courseId) {
        this.courseId = courseId;
    }

    public String getMajorId() {
        return majorId;
    }

    public void setMajorId(String majorId) {
        this.majorId = majorId;
    }

    public String getCourseName() {
        return courseName;
    }

    public void setCourseName(String courseName) {
        this.courseName = courseName;
    }

    public String getCourseCode() {
        return courseCode;
    }

    public void setCourseCode(String courseCode) {
        this.courseCode = courseCode;
    }

    public Double getCredit() {
        return credit;
    }

    public void setCredit(Double credit) {
        this.credit = credit;
    }

    public Integer getHours() {
        return hours;
    }

    public void setHours(Integer hours) {
        this.hours = hours;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public String getCourseType() {
        return courseType;
    }

    public void setCourseType(String courseType) {
        this.courseType = courseType;
    }

    public String getCourseNature() {
        return courseNature;
    }

    public void setCourseNature(String courseNature) {
        this.courseNature = courseNature;
    }

    public Integer getSemester() {
        return semester;
    }

    public void setSemester(Integer semester) {
        this.semester = semester;
    }

    public LocalDateTime getCreateTime() {
        return createTime;
    }

    public void setCreateTime(LocalDateTime createTime) {
        this.createTime = createTime;
    }
}
