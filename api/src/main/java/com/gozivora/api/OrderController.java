package com.gozivora.api;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

@RestController
@RequestMapping("/api/orders")
public class OrderController {
    record NewOrder(String storeId, String item, double lat, double lon) {}
    record Position(double lat, double lon) {}

    private final OrderRepository orders;
    private final CatalogService catalog;
    private final LiveEvents events;
    private final PhotoStorage photos;

    OrderController(OrderRepository orders, CatalogService catalog, LiveEvents events, PhotoStorage photos) {
        this.orders = orders;
        this.catalog = catalog;
        this.events = events;
        this.photos = photos;
    }

    /** Staff see the latest orders, customers only their own. */
    @GetMapping
    List<Order> list(Authentication user) {
        return isStaff(user) ? orders.findTop50ByOrderByCreatedAtDesc()
            : orders.findTop50ByCustomerOrderByCreatedAtDesc(user.getName());
    }

    @PostMapping
    Order create(@RequestBody NewOrder body, Authentication user) {
        var store = catalog.stores().stream()
            .filter(s -> s.id().equals(body.storeId()) && s.items().contains(body.item())).findFirst()
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown store or item"));
        var order = new Order();
        order.store = store.name();
        order.country = store.country();
        order.item = body.item();
        order.customer = user.getName();
        order.lat = body.lat();
        order.lon = body.lon();
        return orders.save(order);
    }

    @PatchMapping("/{id}/status")
    Order status(@PathVariable UUID id, @RequestParam Order.Status value) {
        var order = find(id);
        order.status = value;
        return saveAndPublish(order);
    }

    @PostMapping("/{id}/location")
    Order location(@PathVariable UUID id, @RequestBody Position position) {
        var order = find(id);
        order.lat = position.lat();
        order.lon = position.lon();
        return saveAndPublish(order);
    }

    /** Public on purpose: EventSource cannot send a token, and the random order id is the key. */
    @GetMapping(path = "/{id}/events", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    ResponseEntity<SseEmitter> events(@PathVariable UUID id) {
        find(id);
        return ResponseEntity.ok().header("Cache-Control", "no-store").header("X-Accel-Buffering", "no")
            .body(events.subscribe(id));
    }

    @PostMapping("/{id}/photo")
    Order photo(@PathVariable UUID id, @RequestParam MultipartFile file) throws IOException {
        if (!List.of("image/jpeg", "image/png", "image/webp").contains(file.getContentType()))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Send a JPEG, PNG or WebP image");
        var order = find(id);
        var key = id + "/" + UUID.randomUUID();
        photos.upload(key, file);
        order.photoKey = key;
        order.status = Order.Status.DELIVERED;
        return saveAndPublish(order);
    }

    @GetMapping("/{id}/photo")
    Map<String, String> photoUrl(@PathVariable UUID id, Authentication user) {
        var order = find(id);
        if (order.photoKey == null || !(isStaff(user) || user.getName().equals(order.customer)))
            throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        return Map.of("url", photos.temporaryUrl(order.photoKey));
    }

    private Order find(UUID id) {
        return orders.findById(id).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    }

    private Order saveAndPublish(Order order) {
        var saved = orders.save(order);
        events.publish(saved);
        return saved;
    }

    private static boolean isStaff(Authentication user) {
        return user.getAuthorities().stream()
            .anyMatch(a -> List.of("ROLE_ADMIN", "ROLE_SELLER", "ROLE_RIDER").contains(a.getAuthority()));
    }
}
