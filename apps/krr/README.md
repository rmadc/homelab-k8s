# krr

Says how much memory and CPU each app should ask for, from what Prometheus
measured over the last two weeks. It runs every morning, prints a table and
ends; there is no web page. It changes nothing: the advice goes into the apps'
manifests by hand.

Registered by the root app from `clusters/clusterfuck/krr.yaml`.

Run it now and read the table:

```
kubectl -n krr create job --from=cronjob/krr krr-now
kubectl -n krr logs -f job/krr-now
kubectl -n krr delete job krr-now
```

## Know

- It needs the jobs `kubelet` and `kubernetes` of Prometheus (`apps/prometheus`).
- It leaves out the namespace `kube-system`.
- An app that is rarely busy looks small. Check its worst day before lowering
  its memory.
- It does not count apps killed for using too much memory. It can, as an
  experiment, with `--use_oomkill_data`.
- To look at any time: the dashboard "App resources" in Grafana.
