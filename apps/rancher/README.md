# Rancher

Cluster management, https://rancher.clusterfuck.ra.mad, for the cluster it runs on.

Registered by the root app from `clusters/clusterfuck/rancher.yaml`. Its
certificate is signed by the home CA (`apps/certificates`), so a device that
trusts the root gets no warning. `overlays/clusterfuck/cacerts.pem` is that
root's public certificate: replace it if the root is ever made again.

First login: user `admin`, and the password Rancher made up on its first start:

```
kubectl -n cattle-system get secret bootstrap-secret -o go-template='{{.data.bootstrapPassword|base64decode}}{{"\n"}}'
```

## What is not in git

Rancher installs more parts itself (Fleet, its webhook and others), and what is
changed in its web page goes straight to the cluster. Argo CD puts back what it
manages; everything else stays as clicked.

Removing its Application file does not uninstall it (the root app does not
prune), and Rancher leaves many CRDs behind. Use Rancher's `rancher-cleanup`.
