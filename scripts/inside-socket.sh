#!/usr/bin/env bash
# Inside awf with the rootless Podman socket mounted: the API answers, the published ports do not.
source "$(dirname "$0")/lib.sh"
context "socket route"
record "- socket in the sandbox: \`$(ls -la /home/agent-containers/podman.sock 2>&1)\`"
step "docker version" 60 docker version
step "docker run -d -p 18080:80 nginx (pulled by the engine, outside the proxy)" 300 docker run -d --name web -p 18080:80 docker.io/library/nginx:alpine
sleep 5
record "- published port: \`$(docker port web 2>&1 | tr '\n' ' ')\`"
for target in 127.0.0.1:18080 172.30.0.1:18080 host.docker.internal:18080; do
  out="$(curl -sS --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 10 "http://$target/" 2>&1)"
  record "- \`curl --noproxy '*' http://$target/\`: exit $?, \`$(echo "$out" | cut -c1-160)\`"
done
out="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 10 "http://172.30.0.1:18080/" 2>&1)"
record "- \`curl http://172.30.0.1:18080/\` through the proxy: exit $?, \`$(echo "$out" | cut -c1-160)\`"
step "egress of a container the engine starts: curl https://example.com" 300 docker run --rm docker.io/curlimages/curl:8.11.1 -sS -o /dev/null -w '%{http_code}\n' --max-time 20 https://example.com/
step "./mvnw -B -ntp verify (Dev Services on the socket)" 900 ./mvnw -B -ntp verify
docker rm -f web > /dev/null 2>&1
exit 0
