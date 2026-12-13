#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
REVISION=4422d3c07634a93dfea46d9b70acdeb815cf55de
TARGET="$ROOT/.runtime/supergateway"
if [ -d "$TARGET/node_modules/express" ] && [ -f "$TARGET/dist/index.js" ] \
  && [ "$(cat "$TARGET/.hibiscus-build" 2>/dev/null || true)" = "$REVISION" ]; then
  exit 0
fi

command -v git >/dev/null 2>&1 || {
  echo 'git is required once to prepare the pinned Supergateway source.' >&2
  exit 1
}
NODE_BIN="${HIBISCUS_MCP_NODE:?HIBISCUS_MCP_NODE is required}"
export PATH="$(dirname "$NODE_BIN"):$PATH"
mkdir -p "$ROOT/.runtime"
tmp="$(mktemp -d "$ROOT/.runtime/.supergateway.XXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
git -C "$tmp" init -q
git -C "$tmp" remote add origin https://github.com/safrano9999/safrano9999-supergateway-multi.git
git -C "$tmp" fetch -q --depth=1 origin "$REVISION"
git -C "$tmp" checkout -q --detach FETCH_HEAD
test "$(git -C "$tmp" rev-parse HEAD)" = "$REVISION"
npm --prefix "$tmp" ci
npm --prefix "$tmp" run build
"$NODE_BIN" "$tmp/scripts/verify-bearer.mjs" "$tmp" HIBISCUS_MCP_REQUEST_BEARER
npm --prefix "$tmp" prune --omit=dev
printf '%s\n' "$REVISION" > "$tmp/.hibiscus-build"
rm -rf -- "$TARGET"
mv "$tmp" "$TARGET"
trap - EXIT
