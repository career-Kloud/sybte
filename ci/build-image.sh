#!/usr/bin/env bash

set -euo pipefail
export MSYS_NO_PATHCONV=1

COMPONENT="${1:?Provide a component name}"

case "$COMPONENT" in
  backend)
    CONTEXT="${BACKEND_CONTEXT:-backend}"
    TARGET="runtime"
    ;;

  backend-migrations)
    CONTEXT="${BACKEND_CONTEXT:-backend}"
    TARGET="migration"
    ;;

  frontend)
    CONTEXT="${FRONTEND_CONTEXT:-frontend}"
    TARGET="runtime"
    ;;

  idea-engine)
    CONTEXT="${IDEA_CONTEXT:-backend/idea-engine}"
    TARGET=""
    ;;

  *)
    echo "Unknown component: $COMPONENT"
    exit 1
    ;;
esac

test -f "$CONTEXT/Dockerfile"

IMAGE="sybte-${COMPONENT}:ci-${GITHUB_SHA:-local}"

ARGS=(
  --platform linux/amd64
  --tag "$IMAGE"
)

if [[ -n "$TARGET" ]]; then
  ARGS+=(--target "$TARGET")
fi

if [[ "$COMPONENT" == "frontend" ]]; then
  ARGS+=(
    --build-arg NEXT_PUBLIC_API_URL=http://127.0.0.1:4400
    --build-arg NEXT_PUBLIC_IDEA_ENGINE_URL=http://127.0.0.1:8800
    --build-arg NEXT_PUBLIC_PROPOSAL_URL=http://127.0.0.1:1
    --build-arg NEXT_PUBLIC_PITCH_DECK_URL=http://127.0.0.1:1
    --build-arg NEXT_PUBLIC_MARKET_RESEARCH_URL=http://127.0.0.1:1
    --build-arg NEXT_PUBLIC_GENERATORS_URL=http://127.0.0.1:1
    --build-arg NEXT_PUBLIC_GOOGLE_CLIENT_ID=local-staging-only.apps.googleusercontent.com
  )
fi

docker build "${ARGS[@]}" "$CONTEXT"

PLATFORM=$(docker image inspect "$IMAGE" \
  --format '{{.Os}}/{{.Architecture}}')

test "$PLATFORM" = "linux/amd64"

echo "PASS: Built $IMAGE"
echo "PASS: Platform $PLATFORM"
