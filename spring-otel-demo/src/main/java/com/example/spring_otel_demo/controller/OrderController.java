package com.example.spring_otel_demo.controller;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.bind.annotation.*;
import java.util.Map;
import java.util.Random;

@RestController
@RequestMapping("/api")
public class OrderController {

    private static final Logger log = LoggerFactory.getLogger(OrderController.class);
    private final Random random = new Random();
/*

    @GetMapping("/orders")
    public Map<String, Object> getOrders() {
        log.info("Fetching all orders - request received");
        simulateWork(50, 200);
        log.info("Orders fetched successfully");
        return Map.of("orders", 42, "status", "ok");
    }
*/

    @PostMapping("/orders")
    public Map<String, Object> createOrder(@RequestBody Map<String, Object> body) {
        log.info("Creating order: {}", body);
        simulateWork(100, 400);
        if (random.nextInt(10) < 2) {
            log.error("Order creation failed - inventory check failed for: {}", body);
            throw new RuntimeException("Inventory check failed");
        }
        int orderId = random.nextInt(9999);
        log.info("Order created successfully with id: {}", body.get("qty"));
        return Map.of("orderId", orderId, "status", "created");
    }
/*

    @GetMapping("/products")
    public Map<String, Object> getProducts() {
        log.info("Fetching products");
        simulateWork(30, 100);
        return Map.of("products", 15, "status", "ok");
    }

    @GetMapping("/health")
    public Map<String, String> health() {
        return Map.of("status", "UP", "service", "spring-otel-demo");
    }
*/

    private void simulateWork(int minMs, int maxMs) {
        try {
            Thread.sleep(minMs + random.nextInt(maxMs - minMs));
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }
}
