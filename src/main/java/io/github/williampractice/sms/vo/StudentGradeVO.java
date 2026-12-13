package io.github.williampractice.sms.vo;

import java.util.ArrayList;
import java.util.List;

/** Grade page data: one student and the student's actual scored courses. */
public class StudentGradeVO {
    private String studentId;
    private String name;
    private Double score;
    private final List<CourseScoreVO> courses = new ArrayList<>();

    public StudentGradeVO() {
    }

    public StudentGradeVO(String studentId, String name, Double score) {
        this.studentId = studentId;
        this.name = name;
        this.score = score;
    }

    public String getStudentId() {
        return studentId;
    }

    public String getName() {
        return name;
    }

    public Double getScore() {
        return score;
    }

    public List<CourseScoreVO> getCourses() {
        return courses;
    }
}
