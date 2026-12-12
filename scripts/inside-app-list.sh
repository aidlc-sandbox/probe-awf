#!/usr/bin/env bash
# Inside awf with code-app's allow-list: npm passes, Maven Central and the rest are refused.
source "$(dirname "$0")/lib.sh"
context "code-app list"
url https://registry.npmjs.org/
url https://repo.maven.apache.org/maven2/
url https://ghcr.io/v2/
url https://example.com/
step "npm ping" 120 npm ping
step "npm view react version" 120 npm view react version
exit 0
