#!/usr/bin/env bash
# Writes an awf-config.json like the lock's: its network block with the given allow-lists, the
# lock's image tag and digests, the lock's log directories, and no apiProxy block (no engine key).
# Usage: config.sh <out> <attach name or ""> <list.json>...
set -euo pipefail
out="$1"; attach="$2"; shift 2
domains="$(jq -s 'add | unique' "$@")"
jq -n --argjson domains "$domains" --arg attach "$attach" '{
  "$schema": "https://github.com/github/gh-aw-firewall/releases/download/v0.29.11/awf-config.schema.json",
  network: ({allowDomains: $domains, isolation: true}
    + (if $attach == "" then {} else {topologyAttach: [$attach]} end)),
  container: {
    imageTag: "0.29.11,squid=sha256:861739ecf924dd2db5e5fb652db2ad82aaafd1615623297ddabc8f41a36b2847,agent=sha256:8774a73c351395b41d2ad0af4ddb4689007c67de3cd08bd9f43bb8a0e300690e,agent-act=sha256:ab786b54e96f95204366fdf195f80758e14891ebb17afe9e2ddc8d98555ebb46,api-proxy=sha256:88d2d0e315a504d93fd4fb8847fd0f6b7f4469f41a6fc6047b3dc9654c56ab2c,cli-proxy=sha256:97782bc0d8ff7f80f19ae2fdc5e1668517aa732a6fa077e64b8d3919238496d2",
    agentTimeout: 60
  },
  logging: {proxyLogsDir: "/tmp/gh-aw/sandbox/firewall/logs", auditDir: "/tmp/gh-aw/sandbox/firewall/audit"}
}' > "$out"
echo "allowDomains: $(jq '.network.allowDomains | length' "$out") hosts; topologyAttach: $(jq -c '.network.topologyAttach // []' "$out")"
