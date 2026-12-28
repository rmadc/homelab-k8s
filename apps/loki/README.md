# Loki

The logs of the homelab. Namespace `monitoring`, registered by the root app from
`clusters/clusterfuck/loki.yaml`. Lines are kept for 30 days.

Machines send to `https://loki.clusterfuck.ra.mad/loki/api/v1/push` and must
trust the lab's root certificate. Inside the cluster Loki is `loki:3100`.

## Limits

- No login: anyone on the LAN can send lines. Only sending is exposed.
- The volume has a copy on each node, but no backup.
