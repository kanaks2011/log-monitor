# 🔍 Spring Boot Observability Stack
### Complete Logging, Tracing & Metrics Pipeline with OpenTelemetry, Kafka & SigNoz

---

## 📋 Table of Contents
- [Overview](#overview)
- [Architecture](#architecture)
- [Components](#components)
- [How It Works](#how-it-works)
- [Prerequisites](#prerequisites)
- [Installation & Setup](#installation--setup)
- [Starting the Stack](#starting-the-stack)
- [Stopping the Stack](#stopping-the-stack)
- [Accessing the UIs](#accessing-the-uis)
- [Testing the Application](#testing-the-application)
- [Verifying Data Flow](#verifying-data-flow)
- [Dashboard Guide](#dashboard-guide)
- [Troubleshooting](#troubleshooting)
- [Directory Structure](#directory-structure)

---

## Overview

This project implements a **complete observability system** for a Spring Boot microservice. It automatically collects, processes, stores and visualizes all **Logs, Traces and Metrics** in real time using industry-standard open-source tools.

### What is Observability?

Observability means understanding what's happening **inside your application** by looking at 3 signals:

| Signal | What it tells you | Example |
|---|---|---|
| **Logs** | What happened | `ERROR - Order creation failed` |
| **Traces** | How long it took & flow | `GET /orders took 161ms` |
| **Metrics** | How much / how many | `100 requests/second, 80% CPU` |

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     OBSERVABILITY STACK                         │
│                                                                 │
│  ┌─────────────────────┐                                        │
│  │   Spring Boot App   │  port: 8085                           │
│  │   (OTel SDK)        │  /api/orders                          │
│  │                     │  /api/products                        │
│  │   spring-otel-demo/ │  /api/health                         │
│  └──────────┬──────────┘                                        │
│             │ gRPC port 4319                                    │
│             ▼                                                   │
│  ┌─────────────────────┐                                        │
│  │    OTel Gateway     │  otel-gateway/                        │
│  │                     │                                        │
│  │  ✅ Trace Sampling   │  Keep 20% normal + 100% errors       │
│  │  ✅ Log Filtering    │  Drop DEBUG, keep INFO/WARN/ERROR     │
│  │  ✅ Metrics Segment  │  Label app/runtime/host metrics      │
│  └──────────┬──────────┘                                        │
│             │                                                   │
│      ┌──────┴───────┐                                           │
│      ▼              ▼                                           │
│   Kafka          SigNoz                                         │
│   Topics         Direct                                         │
│      │                                                          │
│      ▼                                                          │
│  ┌─────────────────────┐                                        │
│  │    Kafka Cluster    │  kafka-setup/  port: 9092             │
│  │                     │                                        │
│  │  OTel-Traces-topic  │                                        │
│  │  OTel-Metrics-topic │                                        │
│  │  OTel-Logs-topic    │                                        │
│  └──────────┬──────────┘                                        │
│             │                                                   │
│             ▼                                                   │
│  ┌─────────────────────┐                                        │
│  │   Kafka Consumer    │  kafka-consumer/                      │
│  │                     │                                        │
│  │  Reads all 3 topics │                                        │
│  │  Forwards to SigNoz │                                        │
│  └──────────┬──────────┘                                        │
│             │ gRPC port 4317                                    │
│             ▼                                                   │
│  ┌─────────────────────┐                                        │
│  │  SigNoz OTel        │  signoz/                              │
│  │  Collector          │                                        │
│  │                     │  Processes & writes to ClickHouse     │
│  └──────────┬──────────┘                                        │
│             │                                                   │
│             ▼                                                   │
│  ┌─────────────────────┐                                        │
│  │   ClickHouse DB     │  2-day hot retention TTL              │
│  │                     │                                        │
│  │  signoz_logs        │                                        │
│  │  signoz_traces      │                                        │
│  │  signoz_metrics     │                                        │
│  └──────────┬──────────┘                                        │
│             │                                                   │
│             ▼                                                   │
│  ┌─────────────────────┐                                        │
│  │    SigNoz UI        │  http://localhost:3301                │
│  │                     │                                        │
│  │  ✅ Services         │                                        │
│  │  ✅ Traces Explorer  │                                        │
│  │  ✅ Logs Explorer    │                                        │
│  │  ✅ Dashboards       │                                        │
│  └─────────────────────┘                                        │
└─────────────────────────────────────────────────────────────────┘
```

---

## Components

| Component | Folder | Purpose | Port |
|---|---|---|---|
| **Spring Boot App** | `spring-otel-demo/` | Microservice with OTel SDK | 8085 |
| **OTel Gateway** | `otel-gateway/` | Sampling, filtering, routing | 4319 (gRPC), 4320 (HTTP) |
| **Apache Kafka** | `kafka-setup/` | Message buffer & broker | 9092 |
| **Kafka UI** | `kafka-setup/` | Web UI for Kafka monitoring | 8090 |
| **Kafka Consumer** | `kafka-consumer/` | Reads Kafka → sends to SigNoz | - |
| **SigNoz** | `signoz/` | Observability platform UI | 3301 |
| **SigNoz OTel Collector** | `signoz/` | Telemetry processor | 4317 |
| **ClickHouse** | `signoz/` | Time-series database | 9000 |
| **Zookeeper** | `signoz/` | Kafka coordination | 2181 |

---

## How It Works

### Step-by-Step Data Flow

When someone calls `GET /api/orders`:

**Step 1 — Request hits Spring Boot app**
```
User → GET http://localhost:8085/api/orders
```

**Step 2 — OTel SDK automatically instruments**
- Creates a **TRACE** (request started, tracking time)
- Captures **LOG** messages (`INFO - Fetching all orders`)
- Updates **METRICS** (request count, active requests, latency)

**Step 3 — Data sent to OTel Gateway (port 4319)**
```
Spring Boot → OTel Gateway
```

**Step 4 — Gateway processes the data**
- **Trace Sampling**: Keep this trace? 20% chance for normal, 100% for errors
- **Log Filtering**: Remove DEBUG/TRACE logs, keep INFO/WARN/ERROR
- **Metrics Segregation**: Label metrics as app/runtime/host type

**Step 5 — Gateway sends to Kafka (port 9092)**
```
Traces  → OTel-Traces-topic
Metrics → OTel-Metrics-topic
Logs    → OTel-Logs-topic
```

**Step 6 — Kafka Consumer reads from topics**
```
Kafka Consumer → forwards to → SigNoz OTel Collector (port 4317)
```

**Step 7 — SigNoz Collector writes to ClickHouse**
```
signoz_traces   → stores trace data
signoz_metrics  → stores metric data
signoz_logs     → stores log data
```
All data has **2-day TTL** (auto-deleted after 2 days)

**Step 8 — SigNoz UI reads from ClickHouse**
```
http://localhost:3301 → shows real-time dashboards
```

---

## Prerequisites

Make sure these are installed on your Ubuntu machine:

```bash
# Check Docker
docker --version        # Need: 20.x or higher
docker compose version  # Need: 2.x or higher

# Check Java
java -version           # Need: Java 17 or higher

# Check Maven
mvn -version            # Need: 3.x or higher

# Check Git
git --version
```

**Minimum System Requirements:**
- RAM: 8GB (16GB recommended)
- Disk: 20GB free space
- OS: Ubuntu 20.04 or higher

---

## Installation & Setup

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/log-monitor.git
cd log-monitor
```

### 2. Fix Linux Kernel Setting (Required for Kafka)

```bash
# Apply immediately
sudo sysctl -w vm.max_map_count=262144

# Make permanent (survives reboot)
echo "vm.max_map_count=262144" | sudo tee -a /etc/sysctl.conf
```

### 3. Download Histogram Binary for ClickHouse

```bash
# Download
wget -O ~/histogram-quantile.tar.gz \
  "https://github.com/SigNoz/signoz/releases/download/histogram-quantile%2Fv0.0.1/histogram-quantile_linux_amd64.tar.gz"

# Extract
tar -xzf ~/histogram-quantile.tar.gz

# Copy to signoz folder
sudo cp ~/histogram-quantile \
  ~/log_monitor/signoz/deploy/common/clickhouse/user_scripts/histogramQuantile

sudo chmod +x \
  ~/log_monitor/signoz/deploy/common/clickhouse/user_scripts/histogramQuantile
```

### 4. Build Spring Boot Application

```bash
cd spring-otel-demo
mvn clean package -DskipTests
cd ..
```

---

## Starting the Stack

### Option A — Use the Startup Script (Recommended)

```bash
chmod +x start-observability.sh
./start-observability.sh
```

### Option B — Start Manually Step by Step

**Step 1 — Fix Kafka memory setting**
```bash
sudo sysctl -w vm.max_map_count=262144
```

**Step 2 — Start SigNoz (ClickHouse + Zookeeper + OTel Collector)**
```bash
cd signoz/deploy/docker
docker compose -f docker-compose.yaml up -d
cd ../../..
```
⏳ Wait 40 seconds for all containers to be healthy.

**Step 3 — Verify SigNoz is running**
```bash
docker compose -f signoz/deploy/docker/docker-compose.yaml ps
```
All containers should show **Up** or **healthy**.

**Step 4 — Start Kafka**
```bash
cd kafka-setup
docker compose up -d
cd ..
```
⏳ Wait 15 seconds.

**Step 5 — Create Kafka Topics**
```bash
docker exec signoz-kafka kafka-topics --create \
  --bootstrap-server localhost:9092 \
  --topic OTel-Traces-topic \
  --partitions 3 --replication-factor 1 2>/dev/null || true

docker exec signoz-kafka kafka-topics --create \
  --bootstrap-server localhost:9092 \
  --topic OTel-Metrics-topic \
  --partitions 3 --replication-factor 1 2>/dev/null || true

docker exec signoz-kafka kafka-topics --create \
  --bootstrap-server localhost:9092 \
  --topic OTel-Logs-topic \
  --partitions 3 --replication-factor 1 2>/dev/null || true

# Verify topics created
docker exec signoz-kafka kafka-topics --list \
  --bootstrap-server localhost:9092
```

Expected output:
```
OTel-Logs-topic
OTel-Metrics-topic
OTel-Traces-topic
```

**Step 6 — Start OTel Gateway**
```bash
cd otel-gateway
docker compose up -d
cd ..
```

**Step 7 — Start Kafka Consumer**
```bash
cd kafka-consumer
docker compose up -d
cd ..
```

**Step 8 — Connect Kafka Consumer to SigNoz Network**
```bash
docker network connect signoz-net kafka-consumer 2>/dev/null || true
```

**Step 9 — Verify all containers are running**
```bash
docker ps --format "table {{.Names}}\t{{.Status}}"
```

Expected output:
```
NAMES                    STATUS
kafka-consumer           Up
otel-gateway             Up
kafka-ui                 Up
signoz-kafka             Up
signoz-otel-collector    Up
signoz                   Up (healthy)
signoz-clickhouse        Up (healthy)
signoz-zookeeper-1       Up (healthy)
```

**Step 10 — Start Spring Boot Application**
```bash
cd spring-otel-demo

java \
  -Dotel.service.name=spring-otel-demo \
  -Dotel.exporter.otlp.endpoint=http://localhost:4319 \
  -Dotel.exporter.otlp.protocol=grpc \
  -Dotel.traces.exporter=otlp \
  -Dotel.metrics.exporter=otlp \
  -Dotel.logs.exporter=otlp \
  -Dotel.metric.export.interval=10000 \
  -jar target/spring-otel-demo-0.0.1-SNAPSHOT.jar
```

---

## Stopping the Stack

### Option A — Use Stop Script
```bash
./stop-observability.sh
```

### Option B — Stop Manually
```bash
cd kafka-consumer && docker compose down && cd ..
cd otel-gateway && docker compose down && cd ..
cd kafka-setup && docker compose down && cd ..
cd signoz/deploy/docker && docker compose -f docker-compose.yaml down && cd ../../..
```

---

## Accessing the UIs

| URL | Purpose | Credentials |
|---|---|---|
| `http://localhost:3301` | SigNoz Dashboard | Your registered account |
| `http://localhost:8090` | Kafka UI | No login required |
| `http://localhost:8085/api/health` | App Health Check | No login required |
| `http://localhost:8085/api/orders` | Test Endpoint | No login required |
| `http://localhost:8085/api/products` | Test Endpoint | No login required |

---

## Testing the Application

### Using curl
```bash
# Health check
curl http://localhost:8085/api/health

# Get orders
curl http://localhost:8085/api/orders

# Get products
curl http://localhost:8085/api/products

# Create order (sometimes fails intentionally - 20% error rate for demo)
curl -X POST http://localhost:8085/api/orders \
  -H "Content-Type: application/json" \
  -d '{"item":"laptop","qty":1}'
```

### Generate Bulk Traffic
```bash
for i in {1..30}; do
  curl -s http://localhost:8085/api/orders > /dev/null
  curl -s http://localhost:8085/api/products > /dev/null
  curl -s -X POST http://localhost:8085/api/orders \
    -H "Content-Type: application/json" \
    -d '{"item":"laptop","qty":1}' > /dev/null
  echo "Batch $i done"
  sleep 1
done
```

### Using Postman
1. Import these requests into a Postman Collection:
   - `GET http://localhost:8085/api/health`
   - `GET http://localhost:8085/api/orders`
   - `GET http://localhost:8085/api/products`
   - `POST http://localhost:8085/api/orders` with body `{"item":"laptop","qty":1}`
2. Right-click collection → **Run Collection**
3. Set **Iterations**: 50, **Delay**: 500ms
4. Click **Run**

---

## Verifying Data Flow

### Check Kafka has messages
```bash
docker exec signoz-kafka kafka-run-class kafka.tools.GetOffsetShell \
  --broker-list localhost:9092 \
  --topic OTel-Traces-topic

docker exec signoz-kafka kafka-run-class kafka.tools.GetOffsetShell \
  --broker-list localhost:9092 \
  --topic OTel-Metrics-topic

docker exec signoz-kafka kafka-run-class kafka.tools.GetOffsetShell \
  --broker-list localhost:9092 \
  --topic OTel-Logs-topic
```

### Check ClickHouse has data
```bash
docker exec -it signoz-clickhouse clickhouse-client
```

Then run:
```sql
-- Count logs stored
SELECT count(*) FROM signoz_logs.logs_v2;

-- Count traces stored
SELECT count(*) FROM signoz_traces.signoz_index_v3;

-- Count metrics stored
SELECT count(*) FROM signoz_metrics.samples_v4;

-- See latest logs
SELECT toDateTime(timestamp / 1000000000) as time, severity_text, body
FROM signoz_logs.logs_v2
ORDER BY timestamp DESC
LIMIT 10;

-- See latest traces
SELECT timestamp, serviceName, name, durationNano / 1000000 as duration_ms
FROM signoz_traces.signoz_index_v3
ORDER BY timestamp DESC
LIMIT 10;
```

---

## Dashboard Guide

Go to `http://localhost:3301` → **Dashboards**

### Dashboard 1 — Application Performance
| Panel | Metric | Purpose |
|---|---|---|
| HTTP Request Duration P99 | `http.server.request.duration.bucket` | Find slow requests |
| Request Rate | `http.server.request.duration.count` | Monitor traffic |
| Active Requests | `http.server.active_requests` | Detect overload |
| Error Rate | `http.server.request.duration.count` (status=500) | Detect failures |

### Dashboard 2 — JVM Runtime
| Panel | Metric | Purpose |
|---|---|---|
| JVM Heap Used | `jvm.memory.used` | Detect memory leaks |
| GC Collection Count | `jvm.gc.collections.count` | Monitor garbage collection |
| Thread Count | `jvm.thread.count` | Detect thread leaks |

### Dashboard 3 — System Metrics
| Panel | Metric | Purpose |
|---|---|---|
| CPU Utilization | `process.cpu.utilization` | Monitor CPU usage |
| Memory Usage | `process.memory.usage` | Monitor RAM usage |

### Dashboard 4 — Tracing
Go to **Services** → click `spring-otel-demo` to see:
- Latency (P50, P95, P99)
- Request throughput
- Error rate
- Key operations breakdown

---

## Troubleshooting

### SigNoz not starting
```bash
# Check all container logs
docker compose -f signoz/deploy/docker/docker-compose.yaml logs --tail=20
```

### Kafka connection refused
```bash
# Fix memory setting
sudo sysctl -w vm.max_map_count=262144

# Restart Kafka
cd kafka-setup && docker compose down && docker compose up -d
```

### No data in SigNoz UI
```bash
# 1. Check app is running
curl http://localhost:8085/api/health

# 2. Check gateway is receiving
docker logs otel-gateway --tail=20

# 3. Check kafka has messages
docker exec signoz-kafka kafka-topics --list --bootstrap-server localhost:9092

# 4. Check kafka-consumer is connected to signoz network
docker network connect signoz-net kafka-consumer

# 5. Check signoz collector logs
docker logs signoz-otel-collector --tail=20
```

### Kafka consumer can't connect to SigNoz
```bash
# Reconnect to signoz network
docker network connect signoz-net kafka-consumer
```

### Spring Boot app OTel not sending data
Make sure to run with `-D` JVM flags:
```bash
java \
  -Dotel.service.name=spring-otel-demo \
  -Dotel.exporter.otlp.endpoint=http://localhost:4319 \
  -Dotel.exporter.otlp.protocol=grpc \
  -Dotel.traces.exporter=otlp \
  -Dotel.metrics.exporter=otlp \
  -Dotel.logs.exporter=otlp \
  -jar target/spring-otel-demo-0.0.1-SNAPSHOT.jar
```

---

## Directory Structure

```
log_monitor/
├── spring-otel-demo/          # Spring Boot microservice
│   ├── src/
│   │   └── main/
│   │       ├── java/com/example/spring_otel_demo/
│   │       │   ├── SpringOtelDemoApplication.java
│   │       │   └── controller/
│   │       │       └── OrderController.java
│   │       └── resources/
│   │           └── application.properties
│   └── pom.xml
│
├── otel-gateway/              # OTel Gateway configuration
│   ├── docker-compose.yml
│   └── config.yaml            # Sampling, filtering, routing rules
│
├── kafka-setup/               # Kafka cluster
│   └── docker-compose.yml
│
├── kafka-consumer/            # Kafka → SigNoz bridge
│   ├── docker-compose.yml
│   └── config.yaml
│
├── signoz/                    # SigNoz platform
│   └── deploy/
│       ├── docker/
│       │   ├── docker-compose.yaml
│       │   └── otel-collector-config.yaml
│       └── common/
│           └── clickhouse/
│               └── user_scripts/
│
├── start-observability.sh     # Start everything
├── stop-observability.sh      # Stop everything
├── .gitignore
└── README.md                  # This file
```

---

## Technology Stack

| Technology | Version | Purpose |
|---|---|---|
| Spring Boot | 3.2.5 | Microservice framework |
| OpenTelemetry SDK | 2.25.0 | Auto-instrumentation |
| OTel Collector Contrib | 0.100.0 | Gateway & Kafka consumer |
| Apache Kafka | 7.6.0 (CP) | Message broker |
| SigNoz | v0.120.0 | Observability platform |
| ClickHouse | 25.5.6 | Time-series database |
| Java | 17 | Runtime |
| Docker | 20+ | Containerization |

---

## Key Concepts

**Why OpenTelemetry?**
OTel is a CNCF standard — write instrumentation once, send data anywhere. No vendor lock-in.

**Why Kafka?**
Acts as a buffer between your app and storage. If SigNoz goes down, data is safely stored in Kafka and processed when it comes back up.

**Why ClickHouse?**
Optimized for analytical queries on time-series data. Can query billions of rows in milliseconds.

**What is the 2-day retention policy?**
Data older than 2 days is automatically deleted from ClickHouse to save storage space.

**What is trace sampling?**
Instead of storing 100% of traces (expensive), we store 100% of error traces (important!) and only 20% of successful traces.

---

*Built with ❤️ using OpenTelemetry, Apache Kafka, SigNoz & Spring Boot*
