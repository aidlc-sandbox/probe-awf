#!/usr/bin/env bash
# Inside awf with code-service's allow-list: Maven Central passes, the rest is refused.
source "$(dirname "$0")/lib.sh"
context "code-service list"
url https://repo.maven.apache.org/maven2/
url https://registry.npmjs.org/
url https://ghcr.io/v2/
url https://example.com/
url https://api.anthropic.com/
for port in $(cat /tmp/gh-aw/probe/host-ports 2> /dev/null); do
  timeout 5 bash -c "exec 3<> /dev/tcp/172.30.0.1/$port" 2> /dev/null
  record "- raw TCP from the agent to the runner's listener 172.30.0.1:$port: exit $?"
done
step "./mvnw -B -ntp -DskipTests verify (dependencies through the proxy)" 1200 ./mvnw -B -ntp -DskipTests verify
exit 0
