# probe-awf

A throwaway probe for ticket 14, "Probe `awf` without an engine", of the map
`sandbox-before-production` in `aidlc-sandbox/aidlc`. It runs the firewall of GitHub Agentic
Workflows (`awf` v0.29.11, as `gh-aw` v1.2.2 pins it) on its own, with no engine key and no
secret, on the Target `aidlc-sandbox/probe-79` (branch `target`):

- `allow-list`: the network blocks of the generated `code-service` and `code-app` workflows;
- `socket`: the rootless Podman of `agent.yml` reached through a mounted socket;
- `peer`: route A, rootless Podman in an unprivileged container attached with `topologyAttach`,
  `open` (on the runner's network) and `confined` (on an internal network, pulls through Squid).

Each run's step summary records what each route printed; the firewall logs are its artifacts.
Safe to delete.
