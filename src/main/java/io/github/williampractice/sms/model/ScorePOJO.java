package io.github.williampractice.sms.model;

public class ScorePOJO {
    private String courseName;
    private int credits;
    private double score;
    private String grade;

    public ScorePOJO() {
    }

    public ScorePOJO(String courseName, int credits, double score, String grade) {
        this.courseName = courseName;
        this.credits = credits;
        this.score = score;
        this.grade = grade;
    }

    public String getCourseName() {
        return courseName;
    }

    public void setCourseName(String courseName) {
        this.courseName = courseName;
    }

    public int getCredits() {
        return credits;
    }

    public void setCredits(int credits) {
        this.credits = credits;
    }

    public double getScore() {
        return score;
    }

    public void setScore(double score) {
        this.score = score;
    }

    public String getGrade() {
        return grade;
    }

    public void setGrade(String grade) {
        this.grade = grade;
    }

    @Override
    public String toString() {
        return "ScorePOJO{" +
                "courseName='" + courseName + '\'' +
                ", credits=" + credits +
                ", score=" + score +
                ", grade='" + grade + '\'' +
                '}';
    }
}