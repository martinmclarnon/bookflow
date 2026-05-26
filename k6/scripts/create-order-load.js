// k6 synthetic load generator for demo-create-order-command.
//
// Posts a steady stream of CreateOrderRequest payloads at a constant rate.
// Each call:
//   - exercises the full HTTP → Kafka path on the producer side,
//   - propagates a fresh W3C traceparent (k6 auto-generates one) that the
//     OTel Java agent picks up on the server side,
//   - results in a single end-to-end trace visible in Tempo:
//     POST → controller → producer → Kafka → audit listener → Mongo upsert.
//
// Metrics are written to Prometheus inside otel-lgtm via remote write
// (see K6_PROMETHEUS_RW_SERVER_URL in docker-compose.yaml).

import http from 'k6/http';
import { check } from 'k6';

const COMMAND_API_URL    = __ENV.COMMAND_API_URL    || 'http://demo-create-order-command:8080';
const COMMAND_CONTEXT    = __ENV.COMMAND_CONTEXT_PATH || '/wy6lr1lqj4fc6nqel99s';
const TARGET             = `${COMMAND_API_URL}${COMMAND_CONTEXT}/v1/x1wwg6t2hdc5ukvejdf5`;

export const options = {
    scenarios: {
        create_order: {
            executor: 'constant-arrival-rate',
            rate: 2,                 // 2 requests per second
            timeUnit: '1s',
            duration: '30m',          // long enough for any reasonable demo
            preAllocatedVUs: 4,
            maxVUs: 8,
        },
    },
    thresholds: {
        // Soft thresholds — Grafana will still show breaches, but we don't want
        // the demo to abort mid-talk if a single request goes slow.
        http_req_failed:   ['rate<0.05'],
        http_req_duration: ['p(95)<2000'],
    },
};

export default function () {
    const payload = JSON.stringify({
        bookId:    `book-${1 + Math.floor(Math.random() * 50)}`,
        userId:    `user-${1 + Math.floor(Math.random() * 25)}`,
        quantity:  String(1 + Math.floor(Math.random() * 3)),
        orderDate: new Date().toISOString(),
    });
    const res = http.post(TARGET, payload, {
        headers: { 'Content-Type': 'application/json' },
        tags:    { endpoint: 'create-order' },
    });
    check(res, {
        'status is 202 Accepted': r => r.status === 202,
        'response has orderId':   r => r.body && r.body.includes('orderId'),
    });
}
