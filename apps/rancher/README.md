# Rancher

Cluster management, https://rancher.clusterfuck.ra.mad, for the cluster it runs on.

Registered by the root app from `clusters/clusterfuck/rancher.yaml`, with
`clusters/clusterfuck/cert-manager.yaml` for its certificate. The certificate is
signed by Rancher's own authority, so the browser warns about it.

First login: user `admin`, and the password Rancher made up on its first start:

```
kubectl -n cattle-system get secret bootstrap-secret -o go-template='{{.data.bootstrapPassword|base64decode}}{{"\n"}}'
```

## What is not in git

Rancher installs more parts itself (Fleet, its webhook and others), and what is
changed in its web page goes straight to the cluster. Argo CD puts back what it
manages; everything else stays as clicked.

Removing the two Application files does not uninstall it (the root app does not
prune), and Rancher leaves many CRDs behind. Use Rancher's `rancher-cleanup`.
