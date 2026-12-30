package com.gozivora.api;

import java.io.Serializable;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;

/** Rarely changing data. The method body runs once; after that Redis answers for 10 minutes. */
@Service
public class CatalogService {
    private static final Logger log = LoggerFactory.getLogger(CatalogService.class);

    public record Store(String id, String name, String country, String city, List<String> items) implements Serializable {}

    @Cacheable("stores")
    public List<Store> stores() {
        log.info("Loading stores (cache miss)");
        return List.of(
            new Store("casa-pizza", "Casa Pizza", "MA", "Casablanca", List.of("Margherita", "Four cheese")),
            new Store("rabat-market", "Rabat Market", "MA", "Rabat", List.of("Fruit basket", "Olive oil")),
            new Store("tapas-sol", "Tapas Sol", "ES", "Madrid", List.of("Patatas bravas", "Croquetas")),
            new Store("petit-paris", "Petit Paris", "FR", "Paris", List.of("Croissant", "Quiche")));
    }
}
