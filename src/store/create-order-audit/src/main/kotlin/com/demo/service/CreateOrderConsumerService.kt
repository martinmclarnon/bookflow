package com.demo.service

import com.demo.events.CreateOrderEvent
import org.springframework.kafka.support.Acknowledgment

interface CreateOrderConsumerService {
    fun createOrderListener(event: CreateOrderEvent, ack: Acknowledgment)
}
