package com.demo.events

// Wire shape for the 'create-order' Kafka topic.
// Canonical contract: events/create-order-event.schema.json at the repo root.
// MUST stay in sync with the producer-side DTO of the same name.
data class CreateOrderEvent(
    val eventId: String,
    val bookId: String,
    val userId: String,
    val quantity: String,
    val orderDate: String
)
