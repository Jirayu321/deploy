#!/usr/bin/env sh
set -eu

mkdir -p config data/logs data/repos

if [ ! -f .env ]; then
  cp .env.example .env
  echo "Created .env. Edit ADMIN_TOKEN and WEBHOOK_SECRET before exposing the service."
fi

if [ ! -f config/deployments.json ]; then
  cp config/deployments.example.json config/deployments.json
  echo "Created config/deployments.json. Edit it for your real repositories and services."
fi

docker build -t deploy-system:local .
echo "Built deploy-system:local"
echo "Run: docker stack deploy -c docker-stack.yml deploy-system"
