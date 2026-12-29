package com.example.videostudio;

import java.security.Principal;
import java.util.Map;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.web.csrf.CsrfToken;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@Profile("api")
@RequestMapping("/api")
public class JobController {
    private final JdbcTemplate db;
    private static final org.slf4j.Logger log = org.slf4j.LoggerFactory.getLogger(JobController.class);

    public JobController(JdbcTemplate db) {
        this.db = db;
    }

    private String identify(Principal user) {
        String name = user.getName();
        db.queryForObject("SELECT set_config('studio.login', ?, true)",
                          String.class, name);
        return name;
    }

    @GetMapping("/csrf")
    public CsrfToken csrf(CsrfToken token) {
        return token;
    }

    private Map<String, Object> balance(String name) {
        return db.queryForMap("""
            SELECT u.starting_credits AS initial,
                count(*) FILTER (WHERE j.state IN ('QUEUED', 'RUNNING')) AS held,
                count(*) FILTER (WHERE j.state = 'SUCCEEDED') AS spent,
                u.starting_credits - count(*) FILTER
                    (WHERE j.state IN ('QUEUED','RUNNING','SUCCEEDED')) AS available
            FROM studio_users u LEFT JOIN video_jobs j ON j.owner_name = u.login
            WHERE u.login = ? GROUP BY u.login, u.starting_credits
            """, name);
    }

    @GetMapping("/credits")
    @Transactional
    public Map<String, Object> credits(Principal user) {
        return balance(identify(user));
    }

    @PostMapping("/generate")
    @ResponseStatus(HttpStatus.ACCEPTED)
    @Transactional
    public Map<String, UUID> generate(Principal user,
            @RequestHeader("Idempotency-Key") UUID key) {
        String name = identify(user);
        int found = db.update(
            "UPDATE studio_users SET last_request = now() WHERE login = ?", name);
        if (found != 1) throw new ResponseStatusException(HttpStatus.FORBIDDEN);

        var previous = db.queryForList(
            "SELECT id FROM video_jobs WHERE owner_name = ? AND request_key = ?",
            UUID.class, name, key);
        if (!previous.isEmpty()) return Map.of("jobId", previous.get(0));

        Number free = (Number) balance(name).get("available");
        if (free.longValue() < 1) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "No credits");
        }

        UUID id = UUID.randomUUID();
        db.update("INSERT INTO video_jobs(id, owner_name, request_key) VALUES (?, ?, ?)",
                  id, name, key);
        log.info("Accepted job {}", id);
        return Map.of("jobId", id);
    }

    @GetMapping("/jobs/{id}")
    @Transactional
    public Map<String, Object> status(Principal user, @PathVariable("id") UUID id) {
        String name = identify(user);
        var rows = db.queryForList(
            "SELECT id, state, attempts FROM video_jobs WHERE id = ? AND owner_name = ?",
            id, name);
        if (rows.isEmpty()) throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        return rows.get(0);
    }
}