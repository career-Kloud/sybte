#!/usr/bin/env bash

set -euo pipefail
export MSYS_NO_PATHCONV=1

BACKEND_IMAGE="${BACKEND_IMAGE:-sybte-backend:staging-integrated-local}"
FRONTEND_IMAGE="${FRONTEND_IMAGE:-sybte-frontend:staging-integrated-local}"
MIGRATION_IMAGE="${MIGRATION_IMAGE:-sybte-backend:staging-integrated-migrations-local}"

RUN_ID="$(date +%s)-$$-$(openssl rand -hex 4)"

NET="sybte-ci-net-$RUN_ID"
DB="sybte-ci-db-$RUN_ID"
APP="sybte-ci-backend-$RUN_ID"
FRONT="sybte-ci-frontend-$RUN_ID"
VOL="sybte-ci-data-$RUN_ID"

PW=$(openssl rand -hex 24)
JWT=$(openssl rand -hex 32)
DB_URL="postgresql://staging:$PW@$DB:5432/sybte_test"

cleanup() {
  RC=$?
  trap - EXIT

  echo "===== CLEANING UP TEST RESOURCES ====="

  docker rm -fv "$FRONT" "$APP" "$DB" \
    >/dev/null 2>&1 || true

  docker network rm "$NET" \
    >/dev/null 2>&1 || true

  docker volume rm "$VOL" \
    >/dev/null 2>&1 || true

  exit "$RC"
}

trap cleanup EXIT

echo "===== CHECKING REQUIRED IMAGES ====="

for IMAGE in \
  postgres:16 \
  "$BACKEND_IMAGE" \
  "$FRONTEND_IMAGE" \
  "$MIGRATION_IMAGE"
do
  docker image inspect "$IMAGE" >/dev/null
done

echo "===== CREATING ISOLATED NETWORK ====="

docker network create --internal "$NET" >/dev/null
docker volume create "$VOL" >/dev/null

echo "===== STARTING TEST DATABASE ====="

docker run -d --pull never \
  --name "$DB" \
  --network "$NET" \
  -v "$VOL:/var/lib/postgresql/data" \
  -e POSTGRES_USER=staging \
  -e POSTGRES_PASSWORD="$PW" \
  -e POSTGRES_DB=sybte_test \
  postgres:16 >/dev/null

READY=0

for ATTEMPT in $(seq 1 60)
do
  if docker exec "$DB" pg_isready -q \
    -h 127.0.0.1 -U staging -d sybte_test
  then
    READY=1
    break
  fi

  sleep 2
done

test "$READY" = "1"

echo "===== APPLYING DATABASE MIGRATIONS ====="

docker run --rm --pull never \
  --network "$NET" \
  -e DATABASE_URL="$DB_URL" \
  -e DIRECT_DATABASE_URL="$DB_URL" \
  --entrypoint sh \
  "$MIGRATION_IMAGE" \
  -c 'exec ./node_modules/.bin/prisma migrate deploy'

echo "===== STARTING BACKEND ====="

docker run -d --pull never \
  --name "$APP" \
  --network "$NET" \
  -e DATABASE_URL="$DB_URL" \
  -e DIRECT_DATABASE_URL="$DB_URL" \
  -e JWT_SECRET="$JWT" \
  -e SYBTE_STAGING_MODE=true \
  -e BILLING_CHECKOUT_PAUSED=true \
  -e PORT=4000 \
  "$BACKEND_IMAGE" >/dev/null

echo "===== STARTING FRONTEND ====="

docker run -d --pull never \
  --name "$FRONT" \
  --network "$NET" \
  -e BACKEND_INTERNAL_URL="http://$APP:4000" \
  -e HOSTNAME=0.0.0.0 \
  -e PORT=3000 \
  "$FRONTEND_IMAGE" >/dev/null

echo "===== RUNNING FUNCTIONAL TESTS ====="

docker exec -i "$FRONT" node - "$APP" <<'JS'
const assert = require('node:assert/strict');

const backend = `http://${process.argv[2]}:4000`;
const frontend = 'http://127.0.0.1:3000';

async function waitFor(url) {
  for (let i = 0; i < 60; i++) {
    try {
      const res = await fetch(url, {
        signal: AbortSignal.timeout(2000)
      });
      if (res.status === 200) return;
    } catch {}
    await new Promise(resolve => setTimeout(resolve, 1000));
  }
  throw new Error(`Readiness failed: ${url}`);
}

async function main() {
  await waitFor(`${backend}/health`);
  console.log('PASS: Backend health');

  await waitFor(frontend);
  console.log('PASS: Frontend homepage');

  const healthtech = await fetch(
    `${frontend}/events/healthtech`
  );
  assert.equal(healthtech.status, 200);
  console.log('PASS: HealthTech page');

  const valid = {
    fullName: 'SYBTE CI Integration Test',
    email: 'sybte-ci@example.com',
    cityRegion: 'Sheffield',
    attendingAs: 'Attendee',
    areasOfInterest: ['Technology']
  };

  const cases = [
    ['Valid submission', valid, 201],
    ['Invalid email', {...valid, email: 'invalid'}, 400],
    ['Missing city', {...valid, cityRegion: ''}, 400]
  ];

  for (const [name, body, expected] of cases) {
    const res = await fetch(`${frontend}/api/join-us`, {
      method: 'POST',
      headers: {'Content-Type': 'application/json'},
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(15000)
    });

    assert.equal(res.status, expected, name);
    console.log(`PASS: ${name} - HTTP ${res.status}`);
  }
}

main().catch(error => {
  console.error(error.message);
  process.exit(1);
});
JS

echo "===== VERIFYING DATABASE PERSISTENCE ====="

COUNT=$(docker exec "$DB" psql \
  -U staging \
  -d sybte_test \
  -v ON_ERROR_STOP=1 \
  -tAc 'SELECT COUNT(*) FROM form_submissions;')

test "$COUNT" = "1"

MATCH=$(docker exec "$DB" psql \
  -U staging \
  -d sybte_test \
  -v ON_ERROR_STOP=1 \
  -tAc "SELECT COUNT(*) FROM form_submissions
        WHERE \"formType\" = 'join-us'
        AND email = 'sybte-ci@example.com'
        AND name = 'SYBTE CI Integration Test'
        AND status = 'new';")

test "$MATCH" = "1"

echo "PASS: Exactly one expected submission persisted"
echo "===== AUTOMATED INTEGRATION TEST PASSED ====="
