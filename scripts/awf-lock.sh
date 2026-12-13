#!/usr/bin/env bash
# Runs a script inside awf with the lock's invocation of code-service and the lock's own mounts,
# given as extra flags: unlike awf.sh, no settings.xml is removed and no ~/.m2 mount is added.
# Usage: awf-lock.sh <config> <inside script> [extra awf flags...]
set -uo pipefail
config="$1"; inside="$2"; shift 2
mkdir -p /tmp/gh-aw /tmp/gh-aw/probe
tool_cache_mount=""
if [ -d "$RUNNER_TOOL_CACHE" ] && [[ "$RUNNER_TOOL_CACHE" != /opt/* ]]; then
  tool_cache_mount="$RUNNER_TOOL_CACHE:$RUNNER_TOOL_CACHE:ro"
fi
set -x
awf --config "$config" --container-workdir "$GITHUB_WORKSPACE/work" \
  ${tool_cache_mount:+--mount "$tool_cache_mount"} \
  --tty --env-all --exclude-env ACTIONS_ID_TOKEN_REQUEST_TOKEN --exclude-env ACTIONS_ID_TOKEN_REQUEST_URL \
  --mount /tmp/gh-aw:/tmp/gh-aw:rw "$@" --log-level info --skip-pull \
  -- /bin/bash "$GITHUB_WORKSPACE/scripts/$inside"
status=$?
set +x
echo "- awf exit status of \`$inside\`: $status" >> "$GITHUB_STEP_SUMMARY"
if [ -f /tmp/gh-aw/probe/results.md ]; then
  cat /tmp/gh-aw/probe/results.md >> "$GITHUB_STEP_SUMMARY"
  rm /tmp/gh-aw/probe/results.md
fi
dest="/tmp/gh-aw/probe/firewall-${inside%.sh}"
sudo cp -r /tmp/gh-aw/sandbox/firewall "$dest" 2> /dev/null
sudo chmod -R a+rX "$dest" 2> /dev/null
{
  echo "#### Firewall log summary of \`$inside\`"
  awf logs summary --source "$dest/logs" --format markdown 2>&1 | head -80
} >> "$GITHUB_STEP_SUMMARY"
exit "$status"
