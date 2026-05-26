package com.demo.service

import com.demo.events.CreateOrderEvent
import com.demo.persistence.entity.Audit
import org.springframework.stereotype.Component

// Translates a CreateOrderEvent into the Audit document shape.
// Extracted from DocumentDBServiceImpl so persistence has one job, mapping has another (SRP).
@Component
class OrderEventMapper {

    fun toAudit(event: CreateOrderEvent): Audit =
        Audit(
            id = event.eventId,
            rawPayload = linkedMapOf(
                "bookId"    to event.bookId,
                "userId"    to event.userId,
                "quantity"  to event.quantity,
                "orderDate" to event.orderDate
            )
        )
}
