#!/bin/bash
echo "🚀 Starting Observability Stack..."

# Fix Kafka memory prereq
echo "📌 Setting vm.max_map_count..."
sudo sysctl -w vm.max_map_count=262144

# Start SigNoz
echo "📌 Starting SigNoz..."
cd ~/log_monitor/signoz/deploy/docker
docker compose -f docker-compose.yaml up -d
echo "⏳ Waiting 40s for SigNoz..."
sleep 40

# Start Kafka
echo "📌 Starting Kafka..."
cd ~/log_monitor/kafka-setup
docker compose up -d
echo "⏳ Waiting 15s for Kafka..."
sleep 15

# Recreate Kafka topics
echo "📌 Creating Kafka topics..."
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

# Start OTel Gateway
echo "📌 Starting OTel Gateway..."
cd ~/log_monitor/otel-gateway
docker compose up -d
sleep 5

# Start Kafka Consumer
echo "📌 Starting Kafka Consumer..."
cd ~/log_monitor/kafka-consumer
docker compose up -d
sleep 5

# Connect kafka-consumer to signoz network
echo "📌 Connecting kafka-consumer to signoz-net..."
docker network connect signoz-net kafka-consumer 2>/dev/null || true

# Final status
echo ""
echo "✅ All components started!"
echo ""
docker ps --format "table {{.Names}}\t{{.Status}}"
echo ""
echo "🌐 Open these URLs:"
echo "   SigNoz UI:  http://localhost:3301"
echo "   Kafka UI:   http://localhost:8090"
echo "   App Health: http://localhost:8085/api/health"
echo ""
echo "▶️  Start Spring Boot app:"
echo "cd ~/log_monitor/spring-otel-demo && java \\"
echo "  -Dotel.service.name=spring-otel-demo \\"
echo "  -Dotel.exporter.otlp.endpoint=http://localhost:4319 \\"
echo "  -Dotel.exporter.otlp.protocol=grpc \\"
echo "  -Dotel.traces.exporter=otlp \\"
echo "  -Dotel.metrics.exporter=otlp \\"
echo "  -Dotel.logs.exporter=otlp \\"
echo "  -Dotel.metric.export.interval=10000 \\"
echo "  -jar target/spring-otel-demo-0.0.1-SNAPSHOT.jar"
