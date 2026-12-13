package io.github.williampractice.sms.controller;

import io.github.williampractice.sms.repository.MajorRepository;
import io.github.williampractice.sms.repository.CourseRepository;
import io.github.williampractice.sms.model.MajorPOJO;
import io.github.williampractice.sms.model.CoursePOJO;
import io.github.williampractice.sms.vo.MajorVO;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import java.util.List;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api")
public class MajorController {

    private static final Logger logger = LogManager.getLogger(MajorController.class);

    private final MajorRepository majorRepository;
    private final CourseRepository courseRepository;

    public MajorController(MajorRepository majorRepository, CourseRepository courseRepository) {
        this.majorRepository = majorRepository;
        this.courseRepository = courseRepository;
    }

    @GetMapping("/majors")
    public ResponseEntity<?> listMajors() {
        return ResponseEntity.ok(majorRepository.findAllWithStats());
    }

    @GetMapping("/major/{id}/courses")
    public ResponseEntity<?> listCourses(@PathVariable String id) {
        List<CoursePOJO> courses = courseRepository.findByMajorId(id);
        logger.info("listCourses for majorId={} -> count={}", id, courses == null ? 0 : courses.size());
        if (courses != null && !courses.isEmpty()) {
            // 打印示例行，包含 courseId / name / type / status，方便排查是否为 null / 空字符串 / 非预期值
            String sample = courses.stream()
                    .map(c -> String.format("%s|%s|%s|%s", c.getCourseId(), c.getCourseName(), c.getCourseType(), c.getStatus()))
                    .limit(5)
                    .collect(Collectors.joining(" ; "));
            logger.info("sample courses: {}", sample);
        }
        return ResponseEntity.ok(courses);
    }


    // ===============================
    // 新增专业
    // POST /api/major
    // ===============================
    @GetMapping("/majors/with-courses")
    public ResponseEntity<?> listMajorsWithCourses() {
        List<MajorVO> majors = majorRepository.findAllWithStats();
        java.util.Map<String, List<CoursePOJO>> grouped = courseRepository.findAllGroupedByMajor();
        List<java.util.Map<String, Object>> out = majors.stream().map(m -> {
            java.util.Map<String, Object> row = new java.util.LinkedHashMap<>();
            row.put("majorId", m.getMajorId());
            row.put("majorName", m.getMajorName());
            row.put("majorCode", m.getMajorCode());
            row.put("courseCount", m.getCourseCount());
            row.put("totalCredit", m.getTotalCredit());
            row.put("courses", grouped.getOrDefault(String.valueOf(m.getMajorId()),
                    java.util.Collections.emptyList()));
            return row;
        }).toList();
        return ResponseEntity.ok(out);
    }

    @PostMapping("/major")
    public ResponseEntity<?> addMajor(@RequestBody MajorPOJO major) {

        if (major.getMajorName() == null || major.getMajorName().isBlank()) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "专业名称不能为空"));
        }

        if (major.getMajorCode() == null || major.getMajorCode().isBlank()) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "专业代码不能为空"));
        }

        final boolean success;
        try {
            success = majorRepository.insert(major);
        } catch (DuplicateKeyException e) {
            // majorCode has a database unique constraint.  A conflicting write is
            // a client conflict, not an unhandled server failure.
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("message", "专业代码已存在"));
        }

        if (success) {
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(Map.of("message", "专业添加成功"));
        }

        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(Map.of("message", "专业添加失败"));
    }

    @DeleteMapping("/major/{id}")
    public ResponseEntity<?> deleteMajor(@PathVariable String id) {
        System.out.println("删除专业 ID = " + id); 

        boolean success = majorRepository.deleteById(id);

        if (success) {
            return ResponseEntity.ok(Map.of("message", "专业删除成功"));
        }

        return ResponseEntity.status(HttpStatus.NOT_FOUND)
                .body(Map.of("message", "专业不存在"));
    }

    @PutMapping("/major/{id}")
    public ResponseEntity<?> updateMajor(
            @PathVariable String id,
            @RequestBody MajorPOJO major
    ) {
        major.setMajorId(id);

        final boolean ok;
        try {
            ok = majorRepository.update(major);
        } catch (DuplicateKeyException e) {
            // Changing majorCode to a value that already exists violates the same
            // unique constraint as insert; report it as a client conflict.
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("message", "专业代码已存在"));
        }

        if (ok) {
            return ResponseEntity.ok(Map.of("message", "专业修改成功"));
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND)
                .body(Map.of("message", "专业不存在"));
    }

    // ============== 课程相关接口 ==============
    @PostMapping("/course")
    public ResponseEntity<?> addCourse(@RequestBody CoursePOJO course) {
        if (course.getMajorId() == null || course.getMajorId().isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "所属专业不能为空"));
        }
        if (course.getCourseName() == null || course.getCourseName().isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "课程名称不能为空"));
        }
        if (course.getCourseNature() == null || course.getCourseNature().isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "课程性质不能为空"));
        }
        if (course.getSemester() == null || course.getSemester() < 1 || course.getSemester() > 8) {
            return ResponseEntity.badRequest().body(Map.of("message", "开课学期必须是第1至第8学期"));
        }

        boolean ok = courseRepository.insert(course);
        if (ok) {
            return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("message", "课程添加成功"));
        }
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).body(Map.of("message", "课程添加失败"));
    }

    @PutMapping("/course/{id}")
    public ResponseEntity<?> updateCourse(@PathVariable String id, @RequestBody CoursePOJO course) {
        course.setCourseId(id);
        if (course.getCourseName() == null || course.getCourseName().isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "课程名称不能为空"));
        }
        if (course.getCourseNature() == null || course.getCourseNature().isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "课程性质不能为空"));
        }
        if (course.getSemester() == null || course.getSemester() < 1 || course.getSemester() > 8) {
            return ResponseEntity.badRequest().body(Map.of("message", "开课学期必须是第1至第8学期"));
        }
        boolean ok = courseRepository.update(course);
        if (ok) {
            return ResponseEntity.ok(Map.of("message", "课程修改成功"));
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "课程不存在"));
    }

    @DeleteMapping("/course/{id}")
    public ResponseEntity<?> deleteCourse(@PathVariable String id) {
        boolean ok = courseRepository.deleteById(id);
        if (ok) {
            return ResponseEntity.ok(Map.of("message", "课程删除成功"));
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "课程不存在"));
    }

}