package com.gozivora.api;

import java.time.Duration;
import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;

/** No login needed. Photon and GraphHopper stay private; only this API talks to them. */
@RestController
@RequestMapping("/api/public")
public class PublicController {
    private final CatalogService catalog;
    private final RestClient http;
    private final String photon;
    private final String graphhopper;

    PublicController(CatalogService catalog, @Value("${app.photon-url}") String photon,
                     @Value("${app.graphhopper-url}") String graphhopper) {
        var factory = new JdkClientHttpRequestFactory();
        factory.setReadTimeout(Duration.ofSeconds(5));
        this.http = RestClient.builder().requestFactory(factory).build();
        this.catalog = catalog;
        this.photon = photon;
        this.graphhopper = graphhopper;
    }

    @GetMapping("/stores")
    ResponseEntity<List<CatalogService.Store>> stores() {
        return ResponseEntity.ok().cacheControl(CacheControl.maxAge(Duration.ofMinutes(1)).cachePublic()).body(catalog.stores());
    }

    @GetMapping("/geo/search")
    ResponseEntity<String> search(@RequestParam String q) {
        return get(photon + "/api?limit=5&lang=en&q={q}", q);
    }

    @GetMapping("/geo/route")
    ResponseEntity<String> route(@RequestParam double fromLat, @RequestParam double fromLon,
                                 @RequestParam double toLat, @RequestParam double toLon) {
        return get(graphhopper + "/route?profile=car&points_encoded=false&instructions=false&point={a},{b}&point={c},{d}",
            fromLat, fromLon, toLat, toLon);
    }

    private ResponseEntity<String> get(String url, Object... values) {
        try {
            var response = http.get().uri(url, values).retrieve()
                .onStatus(s -> s.isError(), (request, r) -> { }).toEntity(String.class);
            return ResponseEntity.status(response.getStatusCode()).contentType(MediaType.APPLICATION_JSON).body(response.getBody());
        } catch (ResourceAccessException e) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).contentType(MediaType.APPLICATION_JSON)
                .body("{\"message\":\"The map service is still starting\"}");
        }
    }
}
