#!/usr/bin/env bash
# Inside awf with the lock's fixes alone: the build reaches Maven Central through Squid, with no
# truststore of the probe's and no settings.xml removed.
source "$(dirname "$0")/lib.sh"
context "code-service build, the lock's fixes"
url https://repo.maven.apache.org/maven2/
url https://example.com/
# The target branch predates spotless:apply (ticket 79): its format check is not under test.
step "./mvnw -DskipTests verify, the lock's fixes alone" 1200 ./mvnw -B -ntp -e -Dspotless.check.skip=true -DskipTests verify
