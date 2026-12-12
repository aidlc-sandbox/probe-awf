#!/usr/bin/env bash
# Inside awf with code-service's allow-list: Maven Central passes, the rest is refused.
source "$(dirname "$0")/lib.sh"
context "code-service list"
url https://repo.maven.apache.org/maven2/
url https://registry.npmjs.org/
url https://ghcr.io/v2/
url https://example.com/
url https://api.anthropic.com/
step "./mvnw -B -ntp -DskipTests verify (dependencies through the proxy)" 1200 ./mvnw -B -ntp -DskipTests verify
exit 0
