#!/usr/bin/env bash
# Runs one full demo (seed -> fuzzy search test -> report) for a given row count.
#
# usage:
#   ./demo.sh 1000
#   ./demo.sh 10000
#   ./demo.sh 100000
#   ./demo.sh 1000000
#
# Requires the postgres container from docker-compose.yml to already be up:
#   docker compose up -d

set -euo pipefail

ROWS="${1:?usage: ./demo.sh <rows>  e.g. ./demo.sh 10000}"
CONTAINER="pgtrgm-demo"

if ! [[ "$ROWS" =~ ^[0-9]+$ ]]; then
    echo "error: <rows> must be a positive integer, got: $ROWS" >&2
    exit 1
fi

echo "############################################################"
echo "# demo: ${ROWS} rows"
echo "############################################################"

echo ">>> seeding ${ROWS} rows"
docker exec -i "$CONTAINER" psql -U demo -d demo -v rows="$ROWS" -f /sql-manual/02-seed.sql

echo ">>> fuzzy search smoke test"
docker exec -i "$CONTAINER" psql -U demo -d demo -f /sql-manual/00-fuzzy-search-test.sql

echo ">>> report"
docker exec -i "$CONTAINER" psql -U demo -d demo -f /sql-manual/03-report.sql
