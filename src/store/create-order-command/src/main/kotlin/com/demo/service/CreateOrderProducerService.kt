package com.demo.service

import com.demo.events.CreateOrderEvent

interface CreateOrderProducerService {
    fun publish(event: CreateOrderEvent)
}
