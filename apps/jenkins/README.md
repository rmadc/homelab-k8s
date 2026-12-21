# Jenkins

Jenkins controller on the clusterfuck cluster, reachable at
`http://jenkins.ra.mad`. Everything is defined in this directory: the
configuration is code, and no setting is made in the web interface.

## How it works

- **Controller:** one StatefulSet pod. It runs no builds (`numExecutors: 0`).
- **Agents:** the Kubernetes plugin creates one pod per build and deletes it
  afterwards. At most two run at once. Builds ask for the label `practice`.
- **Configuration:** `base/casc/jenkins.yaml` (Jenkins Configuration as Code)
  sets the admin user, the agent pod template, the GitHub credential and the
  `hello-github` multibranch job.
- **Plugins:** `base/plugins.txt`, installed by an init container at start.
- **Data:** one 5 Gi volume (k3s `local-path`) holds job history and
  credentials. Deleting the volume claim deletes that data.

## Secrets (not in Git)

The repository is public, so the two secrets live only in the cluster. Create
them once; until they exist the pod stays in `CreateContainerConfigError`.

```sh
kubectl -n jenkins create secret generic jenkins-secrets \
  --from-literal=admin-password='<choose one>' \
  --from-literal=github-token='<fine-grained token>'
```

The token needs Contents (read), Pull requests (read) and Commit statuses
(read and write) on `rmadc/nixos-config`. Replace this step with Sealed
Secrets or SOPS later.

## Register with Argo CD (once)

```sh
kubectl apply -f clusters/clusterfuck/jenkins.yaml
```

## To do

- Pin the plugin versions in `plugins.txt` from the first successful start.
- Replace the stock agent image with one that has the lint and scan tools
  (ShellCheck, Ruff, yamllint, Alloy, Trivy), built by CI.
- Back up the data volume.
