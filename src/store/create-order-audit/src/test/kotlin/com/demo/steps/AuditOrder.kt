package com.demo.steps

import com.demo.events.CreateOrderEvent
import com.demo.persistence.entity.Audit
import com.demo.service.CreateOrderConsumerServiceImpl
import com.demo.service.DocumentDBService
import com.demo.service.OrderEventMapper
import io.cucumber.java.en.Given
import io.cucumber.java.en.Then
import io.cucumber.java.en.When
import org.mockito.kotlin.argumentCaptor
import org.mockito.kotlin.mock
import org.mockito.kotlin.verify
import org.springframework.boot.autoconfigure.EnableAutoConfiguration
import org.springframework.boot.autoconfigure.jdbc.DataSourceAutoConfiguration
import org.springframework.boot.test.context.SpringBootTest
import org.springframework.kafka.support.Acknowledgment
import org.springframework.stereotype.Component
import java.util.UUID

@SpringBootTest
@EnableAutoConfiguration(exclude = [DataSourceAutoConfiguration::class])
@Component
class AuditOrder {

    private val documentDBService: DocumentDBService = mock()
    private val orderEventMapper = OrderEventMapper()
    private val consumer = CreateOrderConsumerServiceImpl(documentDBService, orderEventMapper)
    private val ack: Acknowledgment = mock()

    private lateinit var event: CreateOrderEvent

    @Given("a valid order message with bookId {string}, userId {string}, quantity {string}, and orderDate {string}")
    fun givenAValidOrderMessage(bookId: String, userId: String, quantity: String, orderDate: String) {
        event = CreateOrderEvent(
            eventId = UUID.randomUUID().toString(),
            bookId = bookId,
            userId = userId,
            quantity = quantity,
            orderDate = orderDate
        )
    }

    @When("the message is consumed")
    fun whenTheMessageIsConsumed() {
        consumer.createOrderListener(event, ack)
    }

    @Then("the document is saved in the audit repository with bookId {string}, userId {string}, quantity {string}, and orderDate {string}")
    fun thenTheDocumentIsSaved(bookId: String, userId: String, quantity: String, orderDate: String) {
        val captor = argumentCaptor<Audit>()
        verify(documentDBService).upsert(captor.capture())
        val saved = captor.firstValue
        check(saved.id == event.eventId) { "Audit id must equal eventId for idempotency" }
        check(saved.rawPayload["bookId"]    == bookId)
        check(saved.rawPayload["userId"]    == userId)
        check(saved.rawPayload["quantity"]  == quantity)
        check(saved.rawPayload["orderDate"] == orderDate)
        verify(ack).acknowledge()
    }
}
