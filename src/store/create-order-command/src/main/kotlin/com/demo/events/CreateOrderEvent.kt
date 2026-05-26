package com.demo.events

// Wire shape for the 'create-order' Kafka topic.
// Canonical contract: events/create-order-event.schema.json at the repo root.
// Subscribers MUST use eventId as their idempotency key.
data class CreateOrderEvent(
    val eventId: String,
    val bookId: String,
    val userId: String,
    val quantity: String,
    val orderDate: String
)
