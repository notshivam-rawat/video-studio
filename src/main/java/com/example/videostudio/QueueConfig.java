package com.example.videostudio;

import org.springframework.amqp.core.Queue;
import org.springframework.amqp.rabbit.annotation.EnableRabbit;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.scheduling.annotation.EnableScheduling;

@Configuration
@Profile("worker")
@EnableRabbit
@EnableScheduling
public class QueueConfig {
    @Bean
    Queue videoQueue() {
        return new Queue("video.jobs", true);
    }
}