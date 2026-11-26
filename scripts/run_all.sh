#!/bin/bash
# Run every analysis script against the Docker database and save the output.
# Usage (from the project folder, after `docker compose up -d`):
#     bash scripts/run_all.sh
set -euo pipefail
cd "$(dirname "$0")/.."
CONTAINER=retail-analytics-db
mkdir -p results

if ! docker info >/dev/null 2>&1; then
  echo "Docker is not running. Start Docker Desktop, wait for it to finish starting, then run this again."; exit 1
fi
if [ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]; then
  echo "The database container is not running. Start it with:  docker compose up -d"; exit 1
fi

echo "Waiting for the database ..."
# Check over TCP (127.0.0.1): during the first-start data load Postgres only listens on a local
# socket, so this succeeds only once loading has finished and the real server is up.
for _ in $(seq 1 60); do
  docker exec "$CONTAINER" pg_isready -h 127.0.0.1 -U analyst -d retail_analytics -q && break
  sleep 2
done

for file in sql/analysis/*.sql; do
  name=$(basename "$file" .sql)
  if docker exec "$CONTAINER" psql -U analyst -d retail_analytics \
       -v ON_ERROR_STOP=1 -P pager=off -f "/sql/analysis/$name.sql" > "results/$name.txt" 2>&1; then
    echo "OK     $name"
  else
    echo "FAILED $name  (see results/$name.txt)"; exit 1
  fi
done
echo "All scripts ran. Results are in results/"
