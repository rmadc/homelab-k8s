# Jenkins

Jenkins controller on the clusterfuck cluster, reachable at
`http://jenkins.clusterfuck.ra.mad`. Everything is defined in this directory: the
configuration is code, and no setting is made in the web interface.

## How it works

- **Controller:** one StatefulSet pod. It runs no builds (`numExecutors: 0`).
- **Agents:** the Kubernetes plugin creates one pod per build and deletes it
  afterwards. At most two run at once. Builds ask for the label `practice`.
- **Configuration:** `base/casc/jenkins.yaml` (Jenkins Configuration as Code)
  sets the admin user, the agent pod template, the GitHub credential and the
  `hello-github` multibranch job.
- **Plugins:** `base/plugins.txt`, installed by an init container at start.
- **Data:** one 5 Gi Longhorn volume holds job history and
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

## Registration

The root app registers it from `clusters/clusterfuck/jenkins.yaml`.

## Planned: every repository, with no job to add

Decided, not yet written into `casc/jenkins.yaml`, which still defines the
single `hello-github` job.

- One **Organization Folder** for the `rmadc` account replaces the per-repository
  jobs. Any repository with a `Jenkinsfile` in its root is picked up; no list of
  names. The folder is defined as code, like the rest of this setup (Job DSL
  `organizationFolder`; not yet tried).
- Forks are skipped, and pull requests from strangers are not run.
- The GitHub token covers **all repositories** of the account, or a new one
  stays invisible.
- `nixos-config` moves its `Jenkinsfile` from `containers/jenkins/` to the root,
  so no repository needs its own path. Move it at the same time as the job that
  reads it, or its required check never reports.
- Both Jenkins instances would report a check of the same name. Turn off the
  jobs of the Docker Jenkins when this one takes over.
- The developer portal (`homelab-backstage`) reads only top-level jobs today.
  Teach it to look inside the folder before the switch.

Until then the Docker Jenkins stays as it is.

## To do

- Pin the plugin versions in `plugins.txt` from the first successful start.
- Back up the data volume.
