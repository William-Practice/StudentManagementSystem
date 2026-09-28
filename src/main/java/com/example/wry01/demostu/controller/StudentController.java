package com.example.wry01.demostu.controller;

import com.example.wry01.demostu.Repository.ScoreRepository;
import com.example.wry01.demostu.Repository.StudentRepository;
import com.example.wry01.demostu.model.StudentInfoPOJO;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Map;
import com.example.wry01.demostu.config.ClassMappingConfig;

@RestController
@RequestMapping("/api")
public class StudentController {

    private static final Logger logger =
            LogManager.getLogger(StudentController.class);

    private final ScoreRepository scoreRepository;
    private final StudentRepository studentRepository;
    private final ClassMappingConfig classMappingConfig;

    // ✅ 构造注入
    public StudentController(ScoreRepository scoreRepository,
                             StudentRepository studentRepository,
                             ClassMappingConfig classMappingConfig) {
        this.scoreRepository = scoreRepository;
        this.studentRepository = studentRepository;
        this.classMappingConfig = classMappingConfig;
    }

    // =========================================================
    // 1️⃣ 成绩接口 GET /api/grades
    // =========================================================
    @GetMapping("/grades")
    public ResponseEntity<?> getGrades() {
        logger.info("进入成绩接口 /api/grades");
        try {
            return ResponseEntity.ok(
                    scoreRepository.findStudentsWithScore()
            );
        } catch (Exception e) {
            logger.error("成绩接口异常", e);
            return ResponseEntity
                    .status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("error", "获取成绩失败"));
        }
    }

    // =========================================================
    // 2️⃣ 单个学生 GET /api/student/{id}
    // =========================================================
    @GetMapping("/student/{studentId}")
    public ResponseEntity<?> getStudent(@PathVariable String studentId) {
        logger.info("查询学生 | studentId={}", studentId);

        StudentInfoPOJO student = studentRepository.findById(studentId);

        if (student == null) {
            return ResponseEntity
                    .status(HttpStatus.NOT_FOUND)
                    .body(Map.of(
                            "error", "未找到学生",
                            "studentId", studentId
                    ));
        }

        Map<String, Object> res = new HashMap<>();
        res.put("studentId", student.getStudentId());
        res.put("name", student.getName());
        res.put("stu_name", student.getName()); // 前端兼容
        res.put("age", student.getAge());
        res.put("gender", student.getGender());
        res.put("majorName", student.getMajorId());
        res.put("className", student.getClassName());
        res.put("score", student.getScore());

        return ResponseEntity.ok(res);
    }

    // 返回班级映射（key -> label），前端用于动态渲染下拉与显示
    @GetMapping("/classes")
    public ResponseEntity<?> getClassMappings() {
        Map<String, String> map = classMappingConfig.getClasses();
        if (map == null) return ResponseEntity.ok(Map.of());
        return ResponseEntity.ok(map);
    }

    // =========================================================
    // 3️⃣ 学生列表 GET /api/student
    // =========================================================
    @GetMapping("/student")
    public ResponseEntity<?> getStudentList() {
        return ResponseEntity.ok(studentRepository.findAllWithMajor());
    }

    // =========================================================
    // 4️⃣ 新增学生 POST /api/student
    // =========================================================
    @PostMapping("/student")
    public ResponseEntity<?> addStudent(@RequestBody StudentInfoPOJO student) {

        if (student.getMajorId() == null || student.getMajorId().isBlank()) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "专业不能为空"));
        }

        boolean success = studentRepository.save(student);

        if (success) {
            return ResponseEntity
                    .status(HttpStatus.CREATED)
                    .body(Map.of("message", "学生添加成功"));
        }

        return ResponseEntity
                .status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(Map.of("message", "学生添加失败"));
    }


    // =========================================================
// 5️⃣ 删除学生 DELETE /api/student/{studentId}
// =========================================================
    @DeleteMapping("/student/{studentId}")
    public ResponseEntity<?> deleteStudent(@PathVariable String studentId) {
        logger.info("删除学生 | studentId={}", studentId);

        boolean success = studentRepository.deleteById(studentId);

        if (success) {
            return ResponseEntity.ok(
                    Map.of("message", "学生删除成功")
            );
        } else {
            return ResponseEntity
                    .status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", "学生不存在"));
        }
    }

    // =========================================================
// 6️⃣ 修改学生 PUT /api/student/{studentId}
// =========================================================
    @PutMapping("/student/{studentId}")
    public ResponseEntity<?> updateStudent(
            @PathVariable String studentId,
            @RequestBody StudentInfoPOJO student
    ) {
        logger.info("修改学生 | studentId={}", studentId);

        if (student == null) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "请求体不能为空"));
        }

        // ① 先查旧数据
        StudentInfoPOJO existing = studentRepository.findById(studentId);
        if (existing == null) {
            return ResponseEntity
                    .status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", "学生不存在"));
        }

        // ② 只覆盖前端传来的字段（重点）
        if (student.getName() != null)
            existing.setName(student.getName());

        if (student.getGender() != null)
            existing.setGender(student.getGender());

        if (student.getAge() > 0)
            existing.setAge(student.getAge());

        if (student.getMajorId() != null)
            existing.setMajorId(student.getMajorId());

        if (student.getClassName() != null)
            existing.setClassName(student.getClassName());

        if (student.getScore() != null)
            existing.setScore(student.getScore());

        // ③ 执行 update
        boolean success = studentRepository.update(existing);
        logger.info("修改学生结果 | studentId={} success={}", studentId, success);

        if (success) {
            return ResponseEntity.ok(Map.of("message", "学生信息修改成功"));
        } else {
            return ResponseEntity
                    .status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message", "学生信息修改失败"));
        }
    }


}
