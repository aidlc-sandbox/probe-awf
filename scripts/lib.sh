# Sourced by the scripts that run inside awf.
set +e
results=/tmp/gh-aw/probe/results.md
mkdir -p /tmp/gh-aw/probe
# The lock puts the tool cache's bin folders on PATH inside the sandbox the same way.
tool_bins="$(find "$RUNNER_TOOL_CACHE" -maxdepth 5 -type d -name bin 2> /dev/null | tr '\n' ':')"
export PATH="${JAVA_HOME:+$JAVA_HOME/bin:}$PATH${tool_bins:+:}${tool_bins%:}"

record() { echo "$*" | tee -a "$results"; }

context() {
  record "#### Inside \`$1\`"
  record "- id: \`$(id)\`; cwd: \`$(pwd)\`"
  record "- HTTPS_PROXY=\`${HTTPS_PROXY:-}\` NO_PROXY=\`${NO_PROXY:-}\` DOCKER_HOST=\`${DOCKER_HOST:-}\`"
  record "- JAVA_TOOL_OPTIONS=\`${JAVA_TOOL_OPTIONS:-}\` MAVEN_OPTS=\`${MAVEN_OPTS:-}\`"
  record "- java: \`$(java -version 2>&1 | head -1)\`; node: \`$(node --version 2>&1)\`; docker CLI: \`$(command -v docker || echo none)\`"
  record "- \`~/.m2\` readable: $(test -r "$HOME/.m2/repository/com/northwindlending" && echo yes || echo no) (HOME=$HOME)"
}

# url <url>: through the sandbox's proxy, as any client that honours HTTPS_PROXY.
url() {
  local out code
  out="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 30 "$1" 2>&1)"
  code=$?
  record "- \`curl $1\`: exit $code, \`$(echo "$out" | tr '\n' ' ' | cut -c1-160)\`"
}

# step <label> <seconds> <command...>: runs it, keeps its log, records the exit and the last lines.
step() {
  local label="$1" seconds="$2"; shift 2
  local log="/tmp/gh-aw/probe/$(echo "$label" | tr -c 'a-zA-Z0-9' '-').log"
  echo "::group::$label"
  timeout "$seconds" "$@" > "$log" 2>&1
  local code=$?
  tail -60 "$log"
  echo "::endgroup::"
  record "- **$label**: exit $code"
  record '  ```'
  grep -E '^[0-9]{3}$|Could not resolve|BUILD (SUCCESS|FAILURE)|Tests run:.*Fail|ERROR\]|Could not|Connection refused|denied|Cannot connect|Server Version|Version:' "$log" \
    | grep -v -E '^\[ERROR\] *$' | head -12 | cut -c1-220 | sed 's/^/  /' | tee -a "$results"
  record '  ```'
  return $code
}
