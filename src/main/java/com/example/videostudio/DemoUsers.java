package com.example.videostudio;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;
import java.util.ArrayList;
import org.springframework.security.core.userdetails.UserDetails;

@Configuration
@Profile("api")
public class DemoUsers {
    @Bean
    UserDetailsService users(@Value("${ALICE_PASSWORD}") String alice,
                             @Value("${BOB_PASSWORD}") String bob,
                             @Value("${STUDIO_LOAD_USERS:0}") int loadUsers,
                             @Value("${STUDIO_LOAD_PASSWORD:}") String loadPassword) {
        var encoder = PasswordEncoderFactories.createDelegatingPasswordEncoder();
        var users = new ArrayList<UserDetails>();
        users.add(User.withUsername("alice").password(encoder.encode(alice)).roles("USER").build());
        users.add(User.withUsername("bob").password(encoder.encode(bob)).roles("USER").build());
        if (loadUsers < 0 || loadUsers > 50 || (loadUsers > 0 && loadPassword.isBlank()))
            throw new IllegalArgumentException("Invalid isolated load fixture");
        if (loadUsers > 0) {
            String encoded = encoder.encode(loadPassword);
            for (int i = 1; i <= loadUsers; i++) {
                users.add(User.withUsername("load" + i).password(encoded).roles("USER").build());
            }
        }
        return new InMemoryUserDetailsManager(users);
    }
}
