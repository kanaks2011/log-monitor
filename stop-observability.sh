#!/bin/bash
echo "🛑 Stopping Observability Stack..."

cd ~/log_monitor/kafka-consumer && docker compose down
cd ~/log_monitor/otel-gateway && docker compose down
cd ~/log_monitor/kafka-setup && docker compose down
cd ~/log_monitor/signoz/deploy/docker && docker compose -f docker-compose.yaml down

echo "✅ All stopped!"
