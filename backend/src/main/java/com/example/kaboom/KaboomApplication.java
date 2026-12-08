package com.example.kaboom;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling // runs KaboomTimer, which ends sessions when the KABOOM warning runs out
public class KaboomApplication {

    public static void main(String[] args) {
        SpringApplication.run(KaboomApplication.class, args);
    }

}
