package com.demo.service

import com.demo.events.CreateOrderEvent
import org.slf4j.LoggerFactory
import org.springframework.kafka.annotation.KafkaListener
import org.springframework.kafka.support.Acknowledgment
import org.springframework.messaging.handler.annotation.Payload
import org.springframework.stereotype.Service

@Service("NotificationService")
class CreateOrderConsumerServiceImpl(
    private val documentDBService: DocumentDBService,
    private val orderEventMapper: OrderEventMapper
) : CreateOrderConsumerService {

    @KafkaListener(
        topics = ["\${kafka.order.topic.create-order}"],
        containerFactory = "NotificationContainerFactory"
    )
    override fun createOrderListener(@Payload event: CreateOrderEvent, ack: Acknowledgment) {
        log.info("Received create-order eventId={}", event.eventId)
        try {
            documentDBService.upsert(orderEventMapper.toAudit(event))
            // Only ack after a successful persist — failure leaves the offset uncommitted
            // so the broker will redeliver, and our upsert-by-eventId keeps the retry safe.
            ack.acknowledge()
        } catch (e: Exception) {
            log.error("Failed to persist audit for eventId={}, leaving offset uncommitted for redelivery", event.eventId, e)
            throw e
        }
    }

    companion object {
        private val log = LoggerFactory.getLogger(CreateOrderConsumerServiceImpl::class.java)
    }
}
