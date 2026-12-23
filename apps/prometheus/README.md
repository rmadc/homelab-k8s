# Prometheus

Metrics of the homelab machines. It runs in the cluster so that it keeps
collecting while INTELi7 sleeps. Namespace `monitoring`.

Register once: `kubectl apply -f clusters/clusterfuck/prometheus.yaml`.

## Add a machine

Add it to `overlays/clusterfuck/prometheus.yml` and merge. No restart is needed.
The machine's firewall must let in both cluster nodes.

## Look

It has no login, so it is reachable only inside the cluster for now. From a
machine with `kubectl`:

```
kubectl -n monitoring port-forward svc/prometheus 9090
```

Then open http://localhost:9090/targets.

## Limits

- Samples are kept for 15 days or 8 GB, whichever comes first.
- The volume has a copy on each node, but no backup.
- If the whole cluster is down, nothing here can report it.
