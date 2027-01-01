#!/usr/bin/env bash
# Rigenera template/pnpm-lock.yaml. Da lanciare dopo ogni modifica alle
# dipendenze di template/package.json. Il lockfile non contiene il nome del
# servizio, quindi vale per tutti quelli generati.
#
#   GH_TOKEN=<token con read:packages> scripts/update-template-lock.sh
#
# Il token resta nell'ambiente: su disco va solo il riferimento ${GH_TOKEN}.
set -euo pipefail
: "${GH_TOKEN:?serve un token GitHub con read:packages}"
export GH_TOKEN
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -r "$tmp"' EXIT
mkdir -p "$tmp/repo/docker/compose"
printf 'name: lock-dev\nservices:\n  base:\n    image: busybox\n' > "$tmp/repo/docker/compose/docker-compose.dev.yml"
# Dal servizio generato e non da template/: li' i segnaposto non sono valori validi.
node "$root/create-service.js" lock-service --repo="$tmp/repo" --port=5099 --description=lock > /dev/null
cd "$tmp/repo/services/lock-service"
printf '@vinovalab:registry=https://npm.pkg.github.com\n//npm.pkg.github.com/:_authToken=${GH_TOKEN}\n' > "$tmp/npmrc"
export NPM_CONFIG_USERCONFIG="$tmp/npmrc"
pnpm install --lockfile-only
CI=true pnpm install --prod --frozen-lockfile
node -e 'require("@vinovalab/backbone-shared/BaseService"); require("@vinovalab/backbone-shared/serverFactory")'
cp pnpm-lock.yaml "$root/template/pnpm-lock.yaml"
echo "ok: template/pnpm-lock.yaml aggiornato e verificato"
