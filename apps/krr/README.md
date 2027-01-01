# krr

Says how much memory and CPU each app should ask for, from what Prometheus
measured over the last two weeks. It runs every morning. The results, to
search and sort:
https://krr.clusterfuck.ra.mad, behind the Keycloak login (`apps/oauth2-proxy`).
It changes nothing: the advice goes into the apps'
manifests by hand.

Registered by the root app from `clusters/clusterfuck/krr.yaml`.

Measure again now:

```
kubectl -n krr create job --from=cronjob/krr krr-now
kubectl -n krr wait --for=condition=complete job/krr-now --timeout=5m
kubectl -n krr delete job krr-now
```

## Know

- The page is simple-krr-dashboard, by others than krr's makers. It does not say
  how old its numbers are; `kubectl -n krr get cronjob` shows the last run. If a
  run fails, the last report stays.
- It needs the jobs `kubelet` and `kubernetes` of Prometheus (`apps/prometheus`).
- It leaves out the namespace `kube-system`.
- An app that is rarely busy looks small. Check its worst day before lowering
  its memory.
- It does not count apps killed for using too much memory. It can, as an
  experiment, with `--use_oomkill_data`.
- To look at any time: the dashboard "App resources" in Grafana. Click an app for its graph; "Clusterfuck app
  resources" shows a whole namespace: the same advice worked out from 1, 7, 14 and 30 days of
  history, and how it has moved.
