#!/usr/bin/env bash
set -euo pipefail

CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

client=./apps/editor-desktop
if [[ ! -f "$client/node_modules/electron/shared-runtime.cjs" || ! -x "$client/node_modules/.bin/electron" ]]; then
  pnpm install --frozen-lockfile --prod=false
fi

if [[ ! -f "$client/dist/web/index.html" ]]; then
  pnpm --filter @behaviortrees/editor-desktop build
fi

exec "$client/node_modules/.bin/electron" "$client" "$@"
