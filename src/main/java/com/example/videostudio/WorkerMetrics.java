package com.example.videostudio;

import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicLong;
import java.util.HashMap;
import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component @Profile("worker")
public class WorkerMetrics {
    private final JdbcTemplate db;
    private final Map<String, AtomicInteger> jobs = new HashMap<>();
    private final AtomicLong lastPoll = new AtomicLong();
    public WorkerMetrics(JdbcTemplate db, MeterRegistry registry) {
        this.db = db;
        for (String state : new String[]{"QUEUED","RUNNING","SUCCEEDED","FAILED"}) {
            var count = new AtomicInteger();
            jobs.put(state, count);
            Gauge.builder("studio.jobs", count, AtomicInteger::get).tag("state",state).register(registry);
        }
        Gauge.builder("studio.worker.last.poll.seconds", lastPoll, AtomicLong::get).register(registry);
    }
    @Scheduled(fixedDelay=5000)
    public void refresh() {
        var next = new HashMap<String,Integer>();
        db.query("SELECT state,count(*) AS n FROM video_jobs GROUP BY state", rs -> {
            next.put(rs.getString("state"), rs.getInt("n"));
        });
        jobs.forEach((s,n) -> n.set(next.getOrDefault(s,0)));
        lastPoll.set(System.currentTimeMillis()/1000);
    }
}
