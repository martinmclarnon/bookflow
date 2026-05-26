package com.demo.controller

import com.demo.dto.CreateOrderRequest
import com.demo.dto.WebResponse
import com.demo.events.CreateOrderEvent
import com.demo.service.CreateOrderProducerService
import org.slf4j.LoggerFactory
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*
import java.util.UUID

@RequestMapping("/v1/x1wwg6t2hdc5ukvejdf5")
@RestController
class OrderController(
    private val createOrderProducerService: CreateOrderProducerService
) {

    @PostMapping
    fun createOrder(@RequestBody createOrderRequest: CreateOrderRequest): ResponseEntity<WebResponse> {
        val event = CreateOrderEvent(
            eventId  = UUID.randomUUID().toString(),
            bookId   = createOrderRequest.bookId,
            userId   = createOrderRequest.userId,
            quantity = createOrderRequest.quantity,
            orderDate = createOrderRequest.orderDate
        )
        log.info("Received create-order request, generated eventId={}", event.eventId)
        createOrderProducerService.publish(event)
        return ResponseEntity.accepted().body(WebResponse(orderId = event.eventId, status = "ACCEPTED"))
    }

    companion object {
        private val log = LoggerFactory.getLogger(OrderController::class.java)
    }
}
