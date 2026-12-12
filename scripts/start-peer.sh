#!/usr/bin/env bash
# Starts rootless Podman in an unprivileged container on the runner's Docker, trying the fewest
# relaxations first, and records which flags it needed. Usage: start-peer.sh <open|confined>
set -uo pipefail
mode="$1"
image=quay.io/podman/stable:v5
summary() { echo "$*" | tee -a "$GITHUB_STEP_SUMMARY"; }
docker pull -q "$image"
summary "### Engine peer ($mode)"
summary "- image: \`$(docker inspect --format '{{index .RepoDigests 0}}' "$image")\`"
summary "- \`kernel.apparmor_restrict_unprivileged_userns\` on the runner: $(sysctl -n kernel.apparmor_restrict_unprivileged_userns)"
variants=(
  ""
  "--device /dev/fuse --device /dev/net/tun"
  "--device /dev/fuse --device /dev/net/tun --security-opt seccomp=unconfined"
  "--device /dev/fuse --device /dev/net/tun --security-opt seccomp=unconfined --security-opt apparmor=unconfined"
  "--device /dev/fuse --device /dev/net/tun --security-opt seccomp=unconfined --security-opt apparmor=unconfined --security-opt systempaths=unconfined"
)
found=""
for userns in keep 0; do
if [ "$userns" = 0 ]; then
  sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0 > /dev/null
  summary "- retrying with \`kernel.apparmor_restrict_unprivileged_userns=0\` on the runner"
fi
for flags in "${variants[@]}"; do
  docker rm -f aidlc-engine > /dev/null 2>&1
  # shellcheck disable=SC2086
  docker run -d --name aidlc-engine --user podman -e CONTAINERS_CONF_OVERRIDE=/home/podman/override.conf $flags "$image" sleep infinity > /dev/null
  # The image runs its containers in the peer's own namespaces (netns "host"): published ports
  # would be ignored. Each container gets a private network, pasta's, instead.
  docker exec aidlc-engine sh -c 'printf "[containers]\nnetns = \"private\"\n" > /home/podman/override.conf'
  if out="$(docker exec aidlc-engine podman run --rm quay.io/podman/hello 2>&1)"; then
    found="yes"
    summary "- flags that work: \`${flags:-none}\` (not privileged: $(docker inspect --format '{{.HostConfig.Privileged}}' aidlc-engine))"
    break
  fi
  summary "- flags \`${flags:-none}\`: refused: \`$(echo "$out" | grep -v '^$' | tail -2 | tr '\n' ' ' | cut -c1-300)\`"
done
[ -n "$found" ] && break
done
if [ -z "$found" ]; then
  summary "- **no variant ran rootless Podman in an unprivileged container**"
  exit 1
fi
docker exec aidlc-engine podman info --format '{{.Host.Security.Rootless}} {{.Store.GraphDriverName}} {{.Host.NetworkBackend}} {{.Version.Version}}' \
  | sed 's/^/- podman info (rootless, storage, network, version): /' | tee -a "$GITHUB_STEP_SUMMARY"
proxy_env=()
if [ "$mode" = confined ]; then
  # Off the runner's network: the only network left is an internal one, and awf adds awf-net,
  # whose Squid (172.30.0.10:3128) is the only exit.
  docker network create --internal aidlc-engine-net > /dev/null
  docker network connect aidlc-engine-net aidlc-engine
  docker network disconnect bridge aidlc-engine
  proxy_env=(-e HTTPS_PROXY=http://172.30.0.10:3128 -e HTTP_PROXY=http://172.30.0.10:3128
    -e https_proxy=http://172.30.0.10:3128 -e http_proxy=http://172.30.0.10:3128
    -e NO_PROXY=localhost,127.0.0.1 -e no_proxy=localhost,127.0.0.1)
fi
summary "- networks of the peer before awf: \`$(docker inspect --format '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' aidlc-engine)\`"
docker exec -d "${proxy_env[@]}" aidlc-engine podman system service --time=0 tcp://0.0.0.0:2375
docker exec -d aidlc-engine podman system service --time=0 unix:///tmp/podman.sock
sleep 3
docker exec aidlc-engine podman run -d --name diag -p 18081:80 docker.io/library/nginx:alpine > /dev/null
sleep 3
summary "- before awf, inside the peer, \`curl 127.0.0.1:18081\`: $(docker exec aidlc-engine curl -sS -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:18081/ 2>&1)"
peer_ip="$(docker inspect --format '{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' aidlc-engine | awk '{print $1}')"
summary "- before awf, from the runner, \`curl $peer_ip:18081\`: $(curl -sS -o /dev/null -w '%{http_code}' --max-time 5 "http://$peer_ip:18081/" 2>&1)"
summary "- the peer's listeners: \`$(docker exec aidlc-engine sh -c 'ss -ltnH 2> /dev/null || cat /proc/net/tcp' | tr '\n' ' ' | cut -c1-400)\`"
summary "- the peer's network command: \`$(docker exec aidlc-engine podman info --format '{{.Host.RootlessNetworkCmd}}' 2>&1)\`"
docker exec aidlc-engine podman rm -f diag > /dev/null
docker exec aidlc-engine sh -c 'curl -sS --max-time 5 http://127.0.0.1:2375/version' | head -c 200; echo
