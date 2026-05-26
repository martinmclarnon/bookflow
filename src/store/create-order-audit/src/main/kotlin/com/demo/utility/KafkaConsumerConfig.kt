package com.demo.utility

import com.demo.events.CreateOrderEvent
import org.apache.kafka.clients.consumer.ConsumerConfig
import org.apache.kafka.common.serialization.StringDeserializer
import org.springframework.beans.factory.annotation.Value
import org.springframework.context.annotation.Bean
import org.springframework.context.annotation.Configuration
import org.springframework.kafka.annotation.EnableKafka
import org.springframework.kafka.config.ConcurrentKafkaListenerContainerFactory
import org.springframework.kafka.core.ConsumerFactory
import org.springframework.kafka.core.DefaultKafkaConsumerFactory
import org.springframework.kafka.listener.ContainerProperties
import org.springframework.kafka.support.serializer.JsonDeserializer
import java.util.UUID

@EnableKafka
@Configuration("NotificationConfiguration")
class KafkaConsumerConfig(
    @Value("\${kafka.order.bootstrap-servers}") private val bootstrapServers: String,
    @Value("\${kafka.order.consumer.group-id.notification}") private val groupId: String
) {

    @Bean("NotificationConsumerFactory")
    fun createOrderConsumerFactory(): ConsumerFactory<String, CreateOrderEvent> {
        val props: MutableMap<String, Any> = HashMap()
        props[ConsumerConfig.BOOTSTRAP_SERVERS_CONFIG] = bootstrapServers
        props[ConsumerConfig.GROUP_ID_CONFIG] = groupId
        props[ConsumerConfig.CLIENT_ID_CONFIG] = UUID.randomUUID().toString()
        props[ConsumerConfig.ENABLE_AUTO_COMMIT_CONFIG] = false
        return DefaultKafkaConsumerFactory(
            props,
            StringDeserializer(),
            JsonDeserializer(CreateOrderEvent::class.java).apply { addTrustedPackages("com.demo.events") }
        )
    }

    @Bean("NotificationContainerFactory")
    fun createOrderKafkaListenerContainerFactory(): ConcurrentKafkaListenerContainerFactory<String, CreateOrderEvent> {
        val factory = ConcurrentKafkaListenerContainerFactory<String, CreateOrderEvent>()
        factory.consumerFactory = createOrderConsumerFactory()
        factory.containerProperties.ackMode = ContainerProperties.AckMode.MANUAL_IMMEDIATE
        return factory
    }
}
