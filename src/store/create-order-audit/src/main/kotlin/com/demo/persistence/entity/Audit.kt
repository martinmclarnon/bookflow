package com.demo.persistence.entity

import org.springframework.data.annotation.Id
import org.springframework.data.mongodb.core.mapping.Document

// Audit record stored in MongoDB. The 'id' is the producer-supplied eventId,
// which makes inserts idempotent: replays of the same event upsert into the
// same document instead of creating duplicates.
@Document(collection = "audit")
data class Audit(
    @Id val id: String,
    val rawPayload: Map<String, Any>
)
