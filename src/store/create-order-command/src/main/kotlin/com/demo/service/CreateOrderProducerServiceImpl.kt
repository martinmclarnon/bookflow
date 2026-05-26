package com.demo.service

import com.demo.events.CreateOrderEvent
import org.slf4j.LoggerFactory
import org.springframework.beans.factory.annotation.Value
import org.springframework.kafka.core.KafkaTemplate
import org.springframework.stereotype.Service

@Service
class CreateOrderProducerServiceImpl(
    private val createOrderKafkaTemplate: KafkaTemplate<String, CreateOrderEvent>,
    @Value("\${kafka.order.topic.create-order}") private val createOrderTopic: String
) : CreateOrderProducerService {

    override fun publish(event: CreateOrderEvent) {
        // Truly async — return immediately, log on completion.
        // In production this would be paired with the Outbox pattern so a broker
        // outage cannot lose the user's intent. See PEDAGOGICAL_SMELLS.md.
        createOrderKafkaTemplate.send(createOrderTopic, event.eventId, event)
            .whenComplete { result, error ->
                if (error != null) {
                    log.error("Failed to publish create-order event eventId={}: {}", event.eventId, error.message, error)
                } else {
                    log.info("Published create-order eventId={} to partition={} offset={}",
                        event.eventId,
                        result.recordMetadata.partition(),
                        result.recordMetadata.offset())
                }
            }
    }

    companion object {
        private val log = LoggerFactory.getLogger(CreateOrderProducerServiceImpl::class.java)
    }
}
