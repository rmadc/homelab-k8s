# Jenkins

Jenkins controller on the clusterfuck cluster, reachable at
`https://jenkins.clusterfuck.ra.mad`. Everything is defined in this directory: the
configuration is code, and no setting is made in the web interface.

## How it works

- **Install:** the official Helm chart, at the version pinned in
  `clusters/clusterfuck/jenkins.yaml`, with `values.yaml`. Argo CD renders it.
  `overlays/clusterfuck` adds the namespace, the ingress and the image pre-pull.
- **Controller:** one StatefulSet pod. It runs no builds.
- **Agents:** the Kubernetes plugin creates one pod per build and deletes it
  afterwards. At most two run at once. Builds ask for the label `practice`.
- **Configuration:** Jenkins Configuration as Code, under
  `controller.JCasC.configScripts` in `values.yaml`: the users, the agent pod
  template, the GitHub credential and the `homelab` Organization Folder.
- **Plugins:** `controller/plugins.txt`, baked into our controller image at exact
  versions. The data volume's plugin folder is emptied at every start, so a plugin
  installed in the web interface is gone at the next one.
- **Data:** one 5 Gi Longhorn volume, claim `home-jenkins-0` (`base/pvc.yaml`), holds job history
  and credentials. Deleting the claim deletes that data.

## Changing the configuration

Merge a change to the JCasC in `values.yaml`. Argo CD updates a ConfigMap and the
chart's `config-reload` sidecar makes Jenkins read it again, without a restart.
If a change does not show, look at
`kubectl -n jenkins logs jenkins-0 -c config-reload`. A changed Secret, or a
change elsewhere in `values.yaml`, still restarts Jenkins.

The reload address asks for a token, which the chart sets to the pod's name, so
anyone on the home network could make Jenkins read its configuration again. The
tunnel from the internet does not pass that path.

## Changing plugins or the Jenkins version

1. Change `controller/plugins.txt` or `controller/Dockerfile` on a branch and
   push. GitHub Actions builds `ghcr.io/rmadc/jenkins-controller:<commit>`.
2. Put that tag in `values.yaml` and `base/prepull.yaml`, and merge.

The list is complete, dependencies included. This lists what has an update:

```sh
docker run --rm ghcr.io/rmadc/jenkins-controller:<tag> jenkins-plugin-cli \
  --plugin-file /usr/share/jenkins/plugins.txt --available-updates --output txt
```

## Secrets (not in Git)

The repository is public, so the secrets live only in the cluster. Create them
once; until they exist the pod stays in `CreateContainerConfigError`.

People log in through Keycloak; members of `homelab-admins-group` are
administrators. `admin`, with the password below, is the one local login, for
when Keycloak is down. The client secret is `jenkins-oidc-secrets`, made by
homelab-terraform (`keycloak/`, the Semaphore job `apply keycloak`).

The developer portal calls as `portal`, which may only look, with an API token.
It is not a Keycloak user. homelab-terraform (`keycloak/`) makes the token,
External Secrets brings it here as `backstage-jenkins-api-token`, and a startup
script makes the account and registers the token, so there is nothing to type. To
change it, raise `backstage_jenkins_api_token_version` there, then restart Jenkins
and the portal.

`scripts/webhooks.ps1` adds `webhook-secret` and restarts Jenkins to read it.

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
requests from forks are not run. Jenkins looks for changes every five minutes,
and at once when GitHub's webhook arrives.

The folder's script runs twice in the configuration on purpose: Jenkins puts
once-a-day timers on a folder as it creates it, and the second run replaces them.

## Restarts and the volume handoff

The data volume can be attached to one node at a time, so moving Jenkins means
detaching it from one node and attaching it to the other. Measured on a test
copy on 2026-12-26, in seconds from deleting the pod, three moves:

| Step | 1 | 2 | 3 |
|---|---|---|---|
| Old pod gone, new one scheduled | 2.0 | 1.5 | 1.5 |
| Longhorn starts detaching | 10.4 | 2.5 | 5.2 |
| Detached | 12.4 | 4.1 | 6.7 |
| Attaching | 16.7 | 5.0 | 7.4 |
| Attached to the new node | 21.0 | 11.7 | 11.4 |
| Volume mounted, first container running | 31.8 | 24.1 | 26.3 |
| Jenkins ready | 69.9 | 68.3 | 65.4 |

The copy had no job history to speak of. Most of the handoff is waiting between
steps, and the last step (mount and first container) is the longest.

To test it again. It restarts Jenkins, and cordons the current node until the
move is done:

```sh
sudo sh volume-handoff.sh            # the real Jenkins
sudo sh volume-handoff.sh <namespace>
```

A restart on the same node took from 50 to 90 seconds. The chart's
`config-reload-init` container alone takes about 8 of them.
