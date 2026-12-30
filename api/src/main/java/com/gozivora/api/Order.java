package com.gozivora.api;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "orders")
public class Order {
    public enum Status { NEW, ACCEPTED, PICKED_UP, DELIVERED }

    @Id public UUID id = UUID.randomUUID();
    public String country;
    public String store;
    public String item;
    public String customer;
    @Enumerated(EnumType.STRING) public Status status = Status.NEW;
    public Double lat;
    public Double lon;
    @JsonIgnore public String photoKey;
    public Instant createdAt = Instant.now();
}
