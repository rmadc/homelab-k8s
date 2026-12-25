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
  `homelab` Organization Folder.
- **Plugins:** `base/plugins.txt`, installed by an init container at start.
- **Data:** one 5 Gi Longhorn volume holds job history and
  credentials. Deleting the volume claim deletes that data.

## Secrets (not in Git)

The repository is public, so the two secrets live only in the cluster. Create
them once; until they exist the pod stays in `CreateContainerConfigError`.

The developer portal signs in as `portal`, which may only look. Its password is
the key `portal-password`, added by `cluster-secrets.ps1` in homelab-backstage.

```sh
kubectl -n jenkins create secret generic jenkins-secrets \
  --from-literal=admin-password='<choose one>' \
  --from-literal=github-token='<fine-grained token>'
```

The token needs Contents (read), Pull requests (read) and Commit statuses
(read and write) on all repositories of the account, or a new repository stays
invisible. Replace this step with Sealed Secrets or SOPS later.

## Registration

The root app registers it from `clusters/clusterfuck/jenkins.yaml`.

## Which repositories are built

Every repository of the `rmadc` account with a `Jenkinsfile` in its root gets a
pipeline under `homelab/`. There is no list to keep. Forks are skipped, and pull
requests from forks are not run. Jenkins looks for changes every five minutes.

The folder's script runs twice in `casc/jenkins.yaml` on purpose: Jenkins puts
once-a-day timers on a folder as it creates it, and the second run replaces them.

## Taking over from the Docker Jenkins

Both report `continuous-integration/jenkins/pr-head`, so turn off its jobs once
this one has built every repository.

## To do

- Pin the plugin versions in `plugins.txt` from the first successful start.
- Back up the data volume.
