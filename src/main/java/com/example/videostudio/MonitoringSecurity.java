package com.example.videostudio;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
public class MonitoringSecurity {
    @Bean @Profile("api")
    SecurityFilterChain apiSecurity(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(auth -> auth
            .requestMatchers("/actuator/health", "/actuator/prometheus", "/api/ping").permitAll()
            .requestMatchers("/actuator/**").denyAll()
            .anyRequest().authenticated())
            .formLogin(Customizer.withDefaults()).httpBasic(Customizer.withDefaults());
        return http.build();
    }

    @Bean @Profile("worker")
    SecurityFilterChain workerSecurity(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(auth -> auth
            .requestMatchers("/actuator/health", "/actuator/prometheus").permitAll()
            .anyRequest().denyAll());
        return http.build();
    }
}
