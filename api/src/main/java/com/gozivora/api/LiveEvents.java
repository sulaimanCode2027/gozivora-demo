package com.gozivora.api;

import java.io.IOException;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.listener.PatternTopic;
import org.springframework.data.redis.listener.RedisMessageListenerContainer;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;
import tools.jackson.databind.json.JsonMapper;

/**
 * Live tracking: rider -> API -> Redis channel "order:{id}" -> every API instance -> browser (SSE).
 */
@Configuration
@EnableScheduling
public class LiveEvents {
    private final Map<String, Set<SseEmitter>> listeners = new ConcurrentHashMap<>();
    private final StringRedisTemplate redis;
    private final JsonMapper json;

    LiveEvents(StringRedisTemplate redis, JsonMapper json) {
        this.redis = redis;
        this.json = json;
    }

    public void publish(Order order) {
        redis.convertAndSend("order:" + order.id, json.writeValueAsString(
            Map.of("status", order.status, "lat", order.lat, "lon", order.lon)));
    }

    public SseEmitter subscribe(UUID orderId) {
        var channel = "order:" + orderId;
        var emitter = new SseEmitter(0L);
        listeners.computeIfAbsent(channel, k -> ConcurrentHashMap.newKeySet()).add(emitter);
        emitter.onCompletion(() -> remove(channel, emitter));
        emitter.onError(e -> remove(channel, emitter));
        return emitter;
    }

    @Bean
    RedisMessageListenerContainer orderEvents(RedisConnectionFactory factory) {
        var container = new RedisMessageListenerContainer();
        container.setConnectionFactory(factory);
        container.addMessageListener((message, pattern) -> send(new String(message.getChannel()),
            SseEmitter.event().data(new String(message.getBody()))), new PatternTopic("order:*"));
        return container;
    }

    /** Cloudflare closes connections that stay silent, so send a comment every 20 seconds. */
    @Scheduled(fixedRate = 20_000)
    void heartbeat() {
        listeners.keySet().forEach(channel -> send(channel, SseEmitter.event().comment("ping")));
    }

    private void send(String channel, SseEmitter.SseEventBuilder event) {
        var data = event.build();
        for (var emitter : listeners.getOrDefault(channel, Set.of())) {
            try {
                emitter.send(data);
            } catch (IOException | IllegalStateException e) {
                remove(channel, emitter);
            }
        }
    }

    private void remove(String channel, SseEmitter emitter) {
        listeners.computeIfPresent(channel, (k, set) -> {
            set.remove(emitter);
            return set.isEmpty() ? null : set;
        });
    }
}
