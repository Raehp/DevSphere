package com.urim;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
@MapperScan("com.urim.user.mapper")
public class DevSphereApplication {
    public static void main(String[] args) {
        SpringApplication.run(DevSphereApplication.class, args);
    }
}
