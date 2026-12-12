#!/usr/bin/env bash
# Inside awf with an engine container attached as a topology peer (route A).
source "$(dirname "$0")/lib.sh"
context "peer route ($PROBE_MODE)"
record "- \`getent hosts aidlc-engine\`: \`$(getent hosts aidlc-engine 2>&1)\`"
step "docker version" 60 docker version
step "egress of a container the engine starts: curl https://example.com" 300 docker run --rm docker.io/curlimages/curl:8.11.1 -sS -o /dev/null -w '%{http_code}\n' --max-time 20 https://example.com/
step "egress of a container the engine starts: curl https://repo.maven.apache.org/maven2/" 300 docker run --rm docker.io/curlimages/curl:8.11.1 -sS -o /dev/null -w '%{http_code}\n' --max-time 20 https://repo.maven.apache.org/maven2/
step "egress of a container the engine starts, told to use Squid: curl https://example.com" 300 docker run --rm -e https_proxy=http://172.30.0.10:3128 docker.io/curlimages/curl:8.11.1 -sS -o /dev/null -w '%{http_code}\n' --max-time 20 https://example.com/
step "egress of a container the engine starts, told to use Squid: curl https://repo.maven.apache.org/maven2/" 300 docker run --rm -e https_proxy=http://172.30.0.10:3128 docker.io/curlimages/curl:8.11.1 -sS -o /dev/null -w '%{http_code}\n' --max-time 20 https://repo.maven.apache.org/maven2/
step "docker run -d -p 18080:80 nginx" 300 docker run -d --name web -p 18080:80 docker.io/library/nginx:alpine
sleep 5
out="$(curl -sS --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 10 http://aidlc-engine:18080/ 2>&1)"
record "- \`curl --noproxy '*' http://aidlc-engine:18080/\` (raw TCP to a published port): exit $?, \`$(echo "$out" | cut -c1-160)\`"
step "docker run -d -p 18083:80 --network pasta nginx" 120 docker run -d --name web-pasta --network pasta -p 18083:80 docker.io/library/nginx:alpine
sleep 5
out="$(curl -sS --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 10 http://aidlc-engine:18083/ 2>&1)"
record "- \`curl --noproxy '*' http://aidlc-engine:18083/\` (pasta's published port): exit $?, \`$(echo "$out" | cut -c1-160)\`"
record "- \`docker port web\`: \`$(docker port web 2>&1 | tr '\\n' ' ')\`"
if ! maven "./mvnw verify (Dev Services on the peer, Ryuk on)" 1200 verify; then
  TESTCONTAINERS_RYUK_DISABLED=true maven "./mvnw verify (Dev Services on the peer, Ryuk off)" 1200 verify
fi
exit 0
