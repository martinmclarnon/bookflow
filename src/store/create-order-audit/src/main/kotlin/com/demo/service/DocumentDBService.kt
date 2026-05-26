package com.demo.service

import com.demo.persistence.entity.Audit

interface DocumentDBService {
    // Persists the supplied Audit. Implementations MUST be idempotent on Audit.id
    // (replays of the same event MUST NOT create duplicate documents).
    // Throws on persistence failure so the caller can decide whether to ack or NACK.
    fun upsert(audit: Audit)
}
