package com.demo.dto

// HTTP request body for POST /v1/x1wwg6t2hdc5ukvejdf5.
// The controller converts this into a com.demo.events.CreateOrderEvent
// by attaching a generated eventId before publishing to Kafka.
data class CreateOrderRequest(
    val bookId: String,
    val userId: String,
    val quantity: String,
    val orderDate: String
)
