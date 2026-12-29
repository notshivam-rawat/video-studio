package com.example.videostudio;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;

@Configuration
@Profile("api")
public class DemoUsers {
    @Bean
    UserDetailsService users(@Value("${ALICE_PASSWORD}") String alice,
                             @Value("${BOB_PASSWORD}") String bob) {
        var encoder = PasswordEncoderFactories.createDelegatingPasswordEncoder();
        return new InMemoryUserDetailsManager(
            User.withUsername("alice").password(encoder.encode(alice)).roles("USER").build(),
            User.withUsername("bob").password(encoder.encode(bob)).roles("USER").build()
        );
    }
}