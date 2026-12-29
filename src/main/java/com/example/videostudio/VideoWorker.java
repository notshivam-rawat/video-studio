package com.example.videostudio;

import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.amqp.AmqpException;
import org.springframework.amqp.rabbit.annotation.RabbitListener;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
@Profile("worker")
public class VideoWorker {
    private static final Logger log = LoggerFactory.getLogger(VideoWorker.class);
    private final JdbcTemplate db;
    private final RabbitTemplate rabbit;
    private final String mode;

    public VideoWorker(JdbcTemplate db, RabbitTemplate rabbit,
                       @Value("${DEMO_MODE:normal}") String mode) {
        this.db = db;
        this.rabbit = rabbit;
        this.mode = mode;
    }

    @Scheduled(fixedDelay = 2000)
    public void dispatch() {
        // Recover a stopped worker or release very old reservations.
        db.update("""
            UPDATE video_jobs SET
              state = CASE WHEN attempts >= 3 OR created_at < now() - interval '1 hour'
                           THEN 'FAILED' ELSE 'QUEUED' END,
              next_check = now()
            WHERE (state = 'RUNNING' AND next_check <= now())
               OR (state = 'QUEUED' AND created_at < now() - interval '1 hour')
            """);

        // Only one dispatcher claims each batch. The database keeps the job.
        var ids = db.queryForList("""
            WITH due AS (
                SELECT id FROM video_jobs
                WHERE state = 'QUEUED' AND next_check <= now()
                ORDER BY created_at LIMIT 50 FOR UPDATE SKIP LOCKED
            )
            UPDATE video_jobs j SET next_check = now() + interval '5 minutes'
            FROM due WHERE j.id = due.id RETURNING j.id
            """, UUID.class);

        for (UUID id : ids) {
            try {
                rabbit.convertAndSend("video.jobs", id.toString());
            } catch (AmqpException error) {
                log.warn("Could not send job {}. Will retry.", id);
                db.update("""
                    UPDATE video_jobs SET next_check = now() + interval '10 seconds'
                    WHERE id = ? AND state = 'QUEUED'
                    """, id);
            }
        }
    }

    @RabbitListener(queues = "video.jobs")
    public void process(String message) throws InterruptedException {
        UUID id = UUID.fromString(message);
        var claimed = db.queryForList("""
            UPDATE video_jobs SET state = 'RUNNING', attempts = attempts + 1,
                next_check = now() + interval '2 minutes'
            WHERE id = ? AND state = 'QUEUED' AND attempts < 3
              AND created_at >= now() - interval '1 hour'
            RETURNING attempts
            """, Integer.class, id);
        if (claimed.isEmpty()) return;

        int attempt = claimed.get(0);
        log.info("Starting job {} attempt {}", id, attempt);
        Thread.sleep(30_000);

        boolean fail = mode.equals("always") || (mode.equals("once") && attempt == 1);
        String state = "SUCCEEDED";
        if (fail) state = attempt < 3 ? "QUEUED" : "FAILED";

        int saved = db.update("""
            UPDATE video_jobs SET state = ?, next_check = now()
            WHERE id = ? AND state = 'RUNNING' AND attempts = ? AND next_check > now()
            """, state, id, attempt);
        if (saved == 1) log.info("Job {} attempt {} ended as {}", id, attempt, state);
    }
}