#!/usr/bin/env bash
set -euo pipefail

CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

client=./apps/editor-desktop
if [[ ! -x apps/editor/node_modules/.bin/vite || ! -f "$client/node_modules/electron/shared-runtime.cjs" || ! -x "$client/node_modules/.bin/electron" ]]; then
  pnpm run setup:desktop
fi

if [[ ! -f "$client/dist/web/index.html" ]]; then
  pnpm --filter @behaviortrees/editor-desktop build
fi

exec "$client/node_modules/.bin/electron" "$client" "$@"
