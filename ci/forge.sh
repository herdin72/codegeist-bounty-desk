#!/usr/bin/env bash
# Bounty Desk - Forge CI helper. Called by .github/workflows/forge.yml
# Usage: bash ci/forge.sh <register|deploy|install> [site]
# deploy  = deploy to development AND production (production is needed for the
#           shareable installation link in the developer console)
set -euo pipefail
ACTION="${1:-deploy}"
SITE="${2:-}"

# 1) Unpack app bundle, keep a committed manifest.yml (holds the registered app id)
if [ -f manifest.yml ]; then cp manifest.yml /tmp/manifest.keep; fi
base64 -d app.tar.gz.b64 | tar -xzf -
if [ -f /tmp/manifest.keep ]; then cp /tmp/manifest.keep manifest.yml; fi

# 2) Tools + tests
npm install -g @forge/cli@16
npm ci || npm install
npm test --if-present

dev_space_id() {
  forge developer-spaces list --json 2>/dev/null \
    | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const a=JSON.parse(s.slice(s.indexOf("[")));if(a.length)console.log(a[0].id)}catch(e){}})'
}

create_dev_space() {
  local auth
  auth=$(printf '%s:%s' "$FORGE_EMAIL" "$FORGE_API_TOKEN" | base64 -w0)
  curl -sS https://api.atlassian.com/graphql \
    -H "Authorization: Basic ${auth}" \
    -H "Content-Type: application/json" \
    -d '{"query":"mutation CreateDeveloperSpace($input: DevConsoleCreateDeveloperSpaceInput!) { ecosystem { devConsole { createDeveloperSpace(input: $input) { devSpace { id name } success errors { message } } } } }","variables":{"input":{"name":"Herdin Dev Space"}}}'
  echo
}

case "$ACTION" in
  register)
    SPACE_ID="$(dev_space_id || true)"
    if [ -z "$SPACE_ID" ]; then
      echo "No Developer Space yet - creating one"
      create_dev_space
      sleep 5
      SPACE_ID="$(dev_space_id || true)"
    fi
    if [ -z "$SPACE_ID" ]; then
      echo "Could not find or create a Developer Space"; exit 1
    fi
    echo "Using Developer Space: $SPACE_ID"
    forge register "Bounty Desk" --developer-space-id "$SPACE_ID" --accept-terms --non-interactive
    git config user.name "github-actions"
    git config user.email "github-actions@users.noreply.github.com"
    git add manifest.yml
    git commit -m "Register Forge app id" || echo "nothing to commit"
    git push
    ;;
  deploy)
    forge lint
    forge deploy --environment development --non-interactive
    echo "=== Deploying to production (needed for the installation link) ==="
    forge deploy --environment production --non-interactive
    ;;
  install)
    forge lint
    forge deploy --environment development --non-interactive
    if [ -z "$SITE" ]; then
      echo "No site given - provisioning (or reusing) the free Forge developer site"
      forge site provision 2>&1 | tee /tmp/site.log || true
      SITE=$(grep -oE '[a-zA-Z0-9-]+\.atlassian\.net' /tmp/site.log | head -1 || true)
      if [ -z "$SITE" ]; then echo "Site not ready yet - run install again in a few minutes"; exit 1; fi
      echo "Using site: $SITE"
    fi
    forge install --site "$SITE" --product jira --environment development --non-interactive --confirm-scopes
    ;;
  *)
    echo "Unknown action: $ACTION"; exit 1 ;;
esac
