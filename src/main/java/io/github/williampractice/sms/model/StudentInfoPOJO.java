package io.github.williampractice.sms.model;

import java.sql.Date;

public class StudentInfoPOJO {
    private String studentId;
    private String name;
    private String gender;
    private int age;
    private String majorId;
    private String className;
    private String enrollmentYear;
    private String educationSystem;
    private String email;
    private String phone;
    private Date birthDate;
    private String ethnicity;
    private String schoolId;
    // Derived from score * course.credit; student_info no longer stores a copy.
    private Double score;

    // 构造函数
    public StudentInfoPOJO() {
    }

    // 更新构造函数以包含 score
    public StudentInfoPOJO(String studentId, String name, String gender, int age, String majorId, String className, String enrollmentYear, String educationSystem, String email, String phone, Date birthDate, String ethnicity, String schoolId, Double score) {
        this.studentId = studentId;
        this.name = name;
        this.gender = gender;
        this.age = age;
        this.majorId = majorId;
        this.className = className;
        this.enrollmentYear = enrollmentYear;
        this.educationSystem = educationSystem;
        this.email = email;
        this.phone = phone;
        this.birthDate = birthDate;
        this.ethnicity = ethnicity;
        this.schoolId = schoolId;
        this.score = score;
    }

    public String getStudentId() {
        return studentId;
    }

    public void setStudentId(String studentId) {
        this.studentId = studentId;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getGender() {
        return gender;
    }

    public void setGender(String gender) {
        this.gender = gender;
    }

    public int getAge() {
        return age;
    }

    public void setAge(int age) {
        this.age = age;
    }

    public String getMajorId() {
        return majorId;
    }

    public void setMajorId(String majorId) {
        this.majorId = majorId;
    }

    public String getClassName() {
        return className;
    }

    public String getStudentClass() {
        return className;
    }

    public void setClassName(String className) {
        this.className = className;
    }

    public String getEnrollmentYear() {
        return enrollmentYear;
    }

    public void setEnrollmentYear(String enrollmentYear) {
        this.enrollmentYear = enrollmentYear;
    }

    public String getEducationSystem() {
        return educationSystem;
    }

    public void setEducationSystem(String educationSystem) {
        this.educationSystem = educationSystem;
    }

    public String getEmail() {
        return email;
    }

    public void setEmail(String email) {
        this.email = email;
    }

    public String getPhone() {
        return phone;
    }

    public void setPhone(String phone) {
        this.phone = phone;
    }

    public Date getBirthDate() {
        return birthDate;
    }

    public void setBirthDate(Date birthDate) {
        this.birthDate = birthDate;
    }

    public String getEthnicity() {
        return ethnicity;
    }

    public void setEthnicity(String ethnicity) {
        this.ethnicity = ethnicity;
    }

    public String getSchoolId() {
        return schoolId;
    }

    public void setSchoolId(String schoolId) {
        this.schoolId = schoolId;
    }

    // 新增 score 的 getter 和 setter
    public Double getScore() {
        return score;
    }

    public void setScore(Double score) {
        this.score = score;
    }
}
