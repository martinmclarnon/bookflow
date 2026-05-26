package com.demo.service

import com.demo.persistence.entity.Audit
import com.demo.persistence.repository.AuditRepository
import org.springframework.stereotype.Service

@Service
class DocumentDBServiceImpl(
    private val auditRepository: AuditRepository
) : DocumentDBService {

    override fun upsert(audit: Audit) {
        // MongoRepository.save() upserts by _id, so a replay of the same eventId
        // overwrites the existing document rather than creating a duplicate.
        auditRepository.save(audit)
    }
}
