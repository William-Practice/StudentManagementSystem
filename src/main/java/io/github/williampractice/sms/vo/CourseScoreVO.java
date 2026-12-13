package io.github.williampractice.sms.vo;

/** A student's score for one actual course. */
public class CourseScoreVO {
    private String courseId;
    private String courseName;
    private Double credits;
    private Double score;
    private String grade;

    public CourseScoreVO() {
    }

    public CourseScoreVO(String courseId, String courseName, Double credits,
                         Double score, String grade) {
        this.courseId = courseId;
        this.courseName = courseName;
        this.credits = credits;
        this.score = score;
        this.grade = grade;
    }

    public String getCourseId() {
        return courseId;
    }

    public String getCourseName() {
        return courseName;
    }

    public Double getCredits() {
        return credits;
    }

    public Double getScore() {
        return score;
    }

    public String getGrade() {
        return grade;
    }
}
