package io.github.williampractice.sms.controller;

import io.github.williampractice.sms.repository.CourseRepository;
import io.github.williampractice.sms.repository.MajorRepository;
import io.github.williampractice.sms.model.MajorPOJO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class MajorControllerTest {

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        MajorRepository majorRepository = new MajorRepository(null) {
            @Override
            public boolean insert(MajorPOJO major) {
                throw new DuplicateKeyException("Duplicate entry 'CS' for key 'majorCode'");
            }

            @Override
            public boolean update(MajorPOJO major) {
                throw new DuplicateKeyException("Duplicate entry 'CS' for key 'majorCode'");
            }
        };

        mockMvc = MockMvcBuilders
                .standaloneSetup(new MajorController(majorRepository, new CourseRepository(null)))
                .build();
    }

    @Test
    void duplicateMajorCodeReturnsConflict() throws Exception {
        mockMvc.perform(post("/api/major")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"majorName\":\"计算机科学与技术\",\"majorCode\":\"CS\"}"))
                .andExpect(status().isConflict())
                .andExpect(content().json("{\"message\":\"专业代码已存在\"}"));
    }

    @Test
    void duplicateMajorCodeOnUpdateReturnsConflict() throws Exception {
        mockMvc.perform(put("/api/major/1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"majorCode\":\"CS\"}"))
                .andExpect(status().isConflict())
                .andExpect(content().json("{\"message\":\"专业代码已存在\"}"));
    }
}