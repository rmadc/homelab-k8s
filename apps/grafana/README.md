# Grafana

<https://grafana.clusterfuck.ra.mad>. Namespace `monitoring`, registered by the
root app from `clusters/clusterfuck/grafana.yaml`.

Dashboards, data sources and alerts are the files in `base/`. Change them by
merging; the interface cannot save over them.

## The admin password (not in Git)

Once, before the first start:

```sh
kubectl -n monitoring create secret generic grafana-secrets \
  --from-literal=admin-password='<choose one>'
```
