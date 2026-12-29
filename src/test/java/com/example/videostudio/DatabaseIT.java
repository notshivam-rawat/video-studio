package com.example.videostudio;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;

import static org.junit.jupiter.api.Assertions.assertEquals;

@SpringBootTest
class DatabaseIT {

    @Autowired
    JdbcTemplate jdbc;

    @Test
    void checkDatabaseConnection() {

        String user = jdbc.queryForObject(
            "SELECT current_user",
            String.class
        );

        assertEquals("studio_app", user);

        String admin = jdbc.queryForObject(
            "SHOW is_superuser",
            String.class
        );

        assertEquals("off", admin);
    }
}