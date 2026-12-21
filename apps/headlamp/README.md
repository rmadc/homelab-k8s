# Headlamp

Cluster dashboard, https://headlamp.ra.mad. Read-only.

Register once: `kubectl apply -f clusters/clusterfuck/headlamp.yaml`.

Get a login token (valid 30 days):

```
kubectl -n headlamp create token headlamp-viewer --duration=720h
```
