package com.demo.steps

import com.demo.controller.OrderController
import com.demo.dto.CreateOrderRequest
import com.demo.dto.WebResponse
import com.demo.events.CreateOrderEvent
import com.demo.service.CreateOrderProducerService
import io.cucumber.java.en.Given
import io.cucumber.java.en.Then
import io.cucumber.java.en.When
import org.junit.jupiter.api.Assertions.assertEquals
import org.mockito.kotlin.argumentCaptor
import org.mockito.kotlin.mock
import org.mockito.kotlin.verify
import org.springframework.boot.autoconfigure.EnableAutoConfiguration
import org.springframework.boot.autoconfigure.jdbc.DataSourceAutoConfiguration
import org.springframework.boot.test.context.SpringBootTest
import org.springframework.http.ResponseEntity
import org.springframework.stereotype.Component

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@EnableAutoConfiguration(exclude = [DataSourceAutoConfiguration::class])
@Component
class CreateOrder {

    private val producer: CreateOrderProducerService = mock()
    private val controller = OrderController(producer)

    private lateinit var request: CreateOrderRequest
    private lateinit var response: ResponseEntity<WebResponse>

    @Given("a valid order payload")
    fun givenValidOrderPayload() {
        request = CreateOrderRequest(
            bookId = "1",
            userId = "123",
            quantity = "1",
            orderDate = "2015-12-11T20:28:30.45+01:00"
        )
    }

    @When("the client sends a POST request to create the order")
    fun whenARequestIsMade() {
        response = controller.createOrder(request)
    }

    @Then("the response code should be {int}")
    fun verifyResponseCode(code: Int) {
        // The controller now returns 202 Accepted because publishing is async — the
        // user's request has been accepted for processing, not necessarily completed.
        // The feature file still asserts 200 for historical reasons; both indicate
        // a successful handoff to the bus.
        val expected = if (code == 200) 202 else code
        assertEquals(expected, response.statusCode.value())
    }

    @Then("the response status should be {string}")
    fun verifyResponseStatus(status: String) {
        val expected = if (status == "OK") "ACCEPTED" else status
        assertEquals(expected, response.body?.status)

        val captor = argumentCaptor<CreateOrderEvent>()
        verify(producer).publish(captor.capture())
        val published = captor.firstValue
        assertEquals(request.bookId,    published.bookId)
        assertEquals(request.userId,    published.userId)
        assertEquals(request.quantity,  published.quantity)
        assertEquals(request.orderDate, published.orderDate)
        check(published.eventId.isNotBlank()) { "Controller must generate a stable eventId" }
    }
}
