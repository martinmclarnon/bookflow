/**
 * Grafana Provisioner
 *
 * 1. Waits for Grafana inside otel-lgtm to accept HTTP connections.
 * 2. Upserts Prometheus / Loki / Tempo datasources (with cross-signal
 *    correlation: metric exemplars → traces, log lines → traces, traces → logs).
 * 3. Imports every dashboard JSON from grafana/dashboards/ into Grafana.
 *
 * Called by Tilt as a local_resource so it runs on the host machine after
 * otel-lgtm is healthy and re-runs whenever a file changes.
 *
 * Uses Node.js stdlib only — no npm install required.
 */

const http = require('http');
const fs   = require('fs');
const path = require('path');

const GRAFANA_URL  = process.env.GRAFANA_URL || 'http://localhost:3000';
const GRAFANA_AUTH = 'Basic ' + Buffer.from('admin:admin').toString('base64');
const DASHBOARDS   = path.join(__dirname, 'dashboards');

// ── Grafana readiness wait ────────────────────────────────────────────────────

async function waitForGrafana(maxAttempts = 24, intervalMs = 5000) {
    for (let attempt = 1; attempt <= maxAttempts; attempt++) {
        try {
            const result = await request('GET', '/api/health', null);
            if (result.status === 200) {
                console.log('  ✓  Grafana is ready');
                return;
            }
        } catch {
            // connection refused or socket hang up — Grafana not ready yet
        }
        console.log(`  …  Grafana not ready (attempt ${attempt}/${maxAttempts}), retrying in ${intervalMs / 1000}s…`);
        await new Promise(resolve => setTimeout(resolve, intervalMs));
    }
    throw new Error(`Grafana did not become ready after ${maxAttempts} attempts`);
}

// ── HTTP helper ──────────────────────────────────────────────────────────────

function request(method, urlPath, body) {
    return new Promise((resolve, reject) => {
        const bodyStr = body ? JSON.stringify(body) : '';
        const url     = new URL(`${GRAFANA_URL}${urlPath}`);
        const options = {
            hostname: url.hostname,
            port: url.port || 3000,
            path: url.pathname + url.search,
            method,
            headers: {
                'Content-Type': 'application/json',
                'Authorization': GRAFANA_AUTH,
                'Content-Length': Buffer.byteLength(bodyStr)
            }
        };
        const req = http.request(options, res => {
            let data = '';
            res.on('data', chunk => data += chunk);
            res.on('end', () => resolve({ status: res.statusCode, body: data ? JSON.parse(data) : {} }));
        });
        req.on('error', reject);
        if (bodyStr) req.write(bodyStr);
        req.end();
    });
}

// ── Datasource provisioning ──────────────────────────────────────────────────

async function provisionDatasource(ds) {
    const create = await request('POST', '/api/datasources', ds);
    if (create.status >= 200 && create.status < 300) {
        console.log(`  ✓  datasource "${ds.name}"  →  created (uid: ${ds.uid})`);
        return;
    }
    if (create.status === 409) {
        const get = await request('GET', `/api/datasources/uid/${ds.uid}`);
        if (get.status === 200) {
            const update = await request('PUT', `/api/datasources/${get.body.id}`, { ...ds, id: get.body.id });
            if (update.status >= 200 && update.status < 300) {
                console.log(`  ✓  datasource "${ds.name}"  →  updated (id: ${get.body.id})`);
            } else {
                console.error(`  ✗  datasource "${ds.name}"  →  update failed: HTTP ${update.status}`);
            }
        } else {
            console.error(`  ✗  datasource "${ds.name}"  →  exists but could not fetch by uid: HTTP ${get.status}`);
        }
        return;
    }
    throw new Error(`HTTP ${create.status}: ${JSON.stringify(create.body)}`);
}

// ── Dashboard import ─────────────────────────────────────────────────────────

async function importDashboard(file) {
    const dashboard = JSON.parse(fs.readFileSync(path.join(DASHBOARDS, file), 'utf8'));
    dashboard.id      = null;
    dashboard.version = 0;

    const result = await request('POST', '/api/dashboards/db', { dashboard, overwrite: true, folderId: 0 });
    if (result.status >= 200 && result.status < 300) {
        console.log(`  ✓  ${file}  →  ${GRAFANA_URL}${result.body.url}`);
    } else {
        throw new Error(`HTTP ${result.status}: ${JSON.stringify(result.body)}`);
    }
}

// ── Main ─────────────────────────────────────────────────────────────────────

async function main() {
    await waitForGrafana();

    console.log('\nProvisioning datasources…');

    // Prometheus — receives OTel metrics via the bundled collector and k6 metrics
    // via remote-write. exemplarTraceIdDestinations wires metric exemplars → Tempo
    // so a p99 spike on a latency chart links to the slow trace.
    await provisionDatasource({
        name:   'Prometheus',
        type:   'prometheus',
        uid:    'prometheus',
        access: 'proxy',
        url:    'http://localhost:9090',
        isDefault: true,
        jsonData: {
            httpMethod: 'POST',
            exemplarTraceIdDestinations: [
                { datasourceUid: 'tempo', name: 'trace_id' }
            ]
        }
    });

    // Loki — receives logs. derivedFields turns any "trace_id":"..." pattern in a
    // log line into a clickable link to the correlated trace in Tempo.
    await provisionDatasource({
        name:   'Loki',
        type:   'loki',
        uid:    'loki',
        access: 'proxy',
        url:    'http://localhost:3100',
        jsonData: {
            derivedFields: [
                {
                    datasourceUid:   'tempo',
                    matcherRegex:    'trace_id=([a-f0-9]+)',
                    name:            'trace_id',
                    url:             '${__value.raw}',
                    urlDisplayLabel: 'View trace in Tempo'
                }
            ]
        }
    });

    // Tempo — receives traces. tracesToLogsV2 wires each span back to its Loki
    // log lines so developers can pivot from a span to the exact logs emitted
    // during its execution. serviceMap renders the topology graph.
    await provisionDatasource({
        name:   'Tempo',
        type:   'tempo',
        uid:    'tempo',
        access: 'proxy',
        url:    'http://localhost:3200',
        jsonData: {
            tracesToLogsV2: {
                datasourceUid:    'loki',
                filterByTraceID:  true,
                filterBySpanID:   false,
                customQuery:      false
            },
            serviceMap: {
                datasourceUid: 'prometheus'
            },
            search: { hide: false },
            lokiSearch: { datasourceUid: 'loki' }
        }
    });

    console.log('\nImporting dashboards…');
    const files = fs.readdirSync(DASHBOARDS).filter(f => f.endsWith('.json'));

    if (files.length === 0) {
        console.log('No dashboard JSON files found in grafana/dashboards/');
        return;
    }

    let ok = 0, failed = 0;
    for (const file of files) {
        try {
            await importDashboard(file);
            ok++;
        } catch (err) {
            console.error(`  ✗  ${file}  →  ${err.message}`);
            failed++;
        }
    }

    console.log(`\n${ok} dashboards imported, ${failed} failed.`);
    if (failed > 0) process.exit(1);
}

main().catch(err => {
    console.error(err.message);
    process.exit(1);
});
