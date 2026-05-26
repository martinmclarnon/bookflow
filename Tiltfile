# -*- mode: Python -*-
#
# BookFlow — Local Development Environment
# (event-driven bookstore demo platform)
#
# Prerequisites:
#   - Docker Desktop running (uses 'docker compose' V2)
#   - tilt (v0.30+)
#   - node (only required if you want the grafana-dashboards local_resource to run)
#
# Start everything:                  tilt up
# Stop (preserve volumes/databases): tilt down
# Full wipe (databases too):         trigger the 'nuclear' resource in the Tilt UI
#                                    then: tilt down && tilt up
#
# Ports:
#   Zookeeper          : 2181
#   Kafka              : 9092
#   AKHQ UI            : 8080   http://localhost:8080
#   MongoDB            : 27017
#   Marketing DB (pg)  : 5432
#   Store DB (pg)      : 5433
#   pgAdmin            : 8090   http://localhost:8090
#   BFF Web Blog       : 8081   (jdwp 5005)
#   BFF Web Inventory  : 8082   (jdwp 5006)
#   Store Frontend     : 8083   http://localhost:8083
#   Create-Order Cmd   : 8084
#   Create-Order Audit : 8085
#   Grafana            : 3000   http://localhost:3000   (admin / admin)
#   OTLP gRPC          : 4317
#   OTLP HTTP          : 4318

# ── Docker Compose ────────────────────────────────────────────────────────────
docker_compose('./docker-compose.yaml', project_name = 'bookflow')

# ── Resource wrappers: labels, links, trigger modes ──────────────────────────

# Message broker — auto-start
dc_resource('demo-zookeeper', labels = ['message-broker'])
dc_resource('demo-kafka',     labels = ['message-broker'])
dc_resource('demo-akhq',
            labels = ['message-broker'],
            links  = [link('http://localhost:8080', 'AKHQ — Kafka UI')])

# Observability — auto-start. Grafana, Loki, Tempo, Prometheus in one image.
dc_resource('otel-lgtm',
            labels = ['observability'],
            links  = [
                link('http://localhost:3000',                            'Grafana (admin/admin)'),
                link('http://localhost:3000/d/bookflow-event-flow',           'Create-order event flow dashboard'),
                link('http://localhost:3000/explore?left=%7B%22datasource%22:%22tempo%22%7D', 'Explore traces (Tempo)'),
            ])

# Persistent storage — auto-start
dc_resource('demo-mongodb',      labels = ['persistent-storage'])
dc_resource('demo-marketing-db', labels = ['persistent-storage'])
dc_resource('demo-store-db',     labels = ['persistent-storage'])
dc_resource('demo-pgadmin',
            labels = ['persistent-storage'],
            links  = [link('http://localhost:8090', 'pgAdmin (email@example.com / pgadminpassword)')])

# Schema migrations — auto-start, gated on DBs being healthy
dc_resource('demo-marketing-db-change-management', labels = ['schema-migrations'])
dc_resource('demo-store-db-change-management',     labels = ['schema-migrations'])

# Application services — manual trigger (start from the Tilt UI when needed)
dc_resource('demo-bff-web-blog',
            labels = ['services'],
            links  = [link('http://localhost:8081/q824phylj42i77kdpvrq', 'Blog BFF (root)')],
            trigger_mode = TRIGGER_MODE_MANUAL)
dc_resource('demo-bff-web-inventory',
            labels = ['services'],
            links  = [link('http://localhost:8082/n86e5252c4bve2egkraw/v1/q91ts0d5hix47glh552o', 'Inventory BFF — list books')],
            trigger_mode = TRIGGER_MODE_MANUAL)
dc_resource('demo-create-order-command',
            labels = ['services'],
            links  = [link('http://localhost:8084/wy6lr1lqj4fc6nqel99s/v1/x1wwg6t2hdc5ukvejdf5', 'Create-Order Command — POST orders here')],
            trigger_mode = TRIGGER_MODE_MANUAL)
dc_resource('demo-create-order-audit',
            labels = ['services'],
            trigger_mode = TRIGGER_MODE_MANUAL)

# Web — manual trigger
dc_resource('demo-store-frontend',
            labels = ['web'],
            links  = [link('http://localhost:8083', 'Store frontend')],
            trigger_mode = TRIGGER_MODE_MANUAL)

# Synthetic load — manual trigger. Submits orders at 2 req/s once started.
# Useful for populating the Grafana dashboards during a demo.
dc_resource('k6',
            labels = ['load-testing'],
            links  = [
                link('http://localhost:3000/d/bookflow-event-flow', 'Watch traffic on the Create-order event flow dashboard'),
            ],
            trigger_mode = TRIGGER_MODE_MANUAL)

# ── Grafana dashboard + datasource provisioner ────────────────────────────────
# Runs on the HOST (needs Node.js). Waits for otel-lgtm's Grafana API to come
# up, then upserts Prometheus / Loki / Tempo datasources and imports every
# JSON dashboard from grafana/dashboards/. Re-runs automatically whenever a
# file in grafana/ changes.
local_resource(
    'grafana-dashboards',
    cmd = 'node grafana/provision.js',
    deps = ['grafana/provision.js', 'grafana/dashboards'],
    resource_deps = ['otel-lgtm'],
    labels = ['observability'],
    links = [link('http://localhost:3000/dashboards', 'Browse imported dashboards')],
)

# ── Nuclear reset (manual trigger) ───────────────────────────────────────────
# Tears down all compose services AND removes the named volumes (databases,
# mongo, pgadmin, otel-lgtm state — all gone). Use when the DB is in a broken
# state or you want a guaranteed clean start. After triggering: tilt down && tilt up.
local_resource(
    'nuclear',
    cmd = 'docker compose --project-name bookflow down --volumes --remove-orphans',
    labels = ['nuclear'],
    trigger_mode = TRIGGER_MODE_MANUAL,
)
