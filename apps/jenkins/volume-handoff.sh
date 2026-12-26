#!/bin/sh
# Moves Jenkins to the other storage node and prints when each step of the
# volume handoff happened, in seconds from the start. It restarts Jenkins.
# Run on a server node:  sudo sh volume-handoff.sh [namespace]
# It cordons the current node for the move, and uncordons it when it ends.
set -eu
ns=${1:-jenkins}
k() { k3s kubectl "$@"; }
from=$(k -n "$ns" get pod jenkins-0 -o jsonpath='{.spec.nodeName}')
old=$(k -n "$ns" get pod jenkins-0 -o jsonpath='{.metadata.uid}')
volume=$(k -n "$ns" get pvc -o jsonpath='{.items[0].spec.volumeName}')
trap 'k uncordon "$from" >/dev/null' EXIT INT TERM
k cordon "$from" >/dev/null
start=$(date +%s.%N)
seen='|'
mark() {
  case "$seen" in *"|$1|"*) return 0 ;; esac
  seen="$seen$1|"
  awk -v a="$(date +%s.%N)" -v b="$start" -v s="$1" 'BEGIN { printf "%6.1f  %s\n", a - b, s }'
}
echo "moving jenkins-0 of $ns away from $from"
k -n "$ns" delete pod jenkins-0 --wait=false >/dev/null
while :; do
  set -- $(k -n longhorn-system get volumes.longhorn.io "$volume" \
    -o jsonpath='{.status.state} {.status.currentNodeID}' || true)
  state=${1:-} node=${2:-}
  [ "$state" = detaching ] && mark "Longhorn: detaching"
  [ "$state" = detached ] && mark "Longhorn: detached"
  [ "$state" = attaching ] && mark "Longhorn: attaching"
  [ "$state" = attached ] && [ "$node" != "$from" ] && mark "Longhorn: attached"
  pod=$(k -n "$ns" get pod jenkins-0 --ignore-not-found -o \
    jsonpath='{.metadata.uid} {.spec.nodeName} [{.status.initContainerStatuses[*].state}] [{.status.conditions[?(@.type=="Ready")].status}]' 2>/dev/null || true)
  [ -n "$pod" ] || continue
  [ "${pod%% *}" = "$old" ] && continue
  mark "old pod gone"
  to=$(echo "$pod" | awk '{ print $2 }')
  case "$to" in '' | '['*) continue ;; esac
  mark "new pod scheduled"
  case "$pod" in *running* | *terminated*) mark "volume mounted, first container running" ;; esac
  case "$pod" in *'[True]') mark "Jenkins ready"; break ;; esac
done
