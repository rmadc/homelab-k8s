# homelab-k8s

Kubernetes manifests for the home lab. Argo CD watches this repository and
applies its registered applications. Bootstrap, secrets and recovery can need
separate operator steps; each app describes its own prerequisites.

The root application (`clusters/clusterfuck/root.yaml`) watches its own folder,
so adding an app there is a merge. homelab-ansible applies Argo CD and the root
once, to a new cluster; after that Argo CD manages both.

Apps include: `jenkins`, `headlamp`, `longhorn`, `longhorn-ui`, `prometheus`, `backstage`, `cloudflared`, `vault`, `cert-manager`, `certificates`, `homepage`, `grafana`, `loki`, `argocd` (itself), `cloudnative-pg`, `plugin-barman-cloud`, `keycloak`, `polaris`, `krr`, `goldilocks`, `external-secrets`, `ascender`, `root-ca-page`. The whole-lab plan and architecture are in the private `homelab` repository;
application-specific instructions remain beside their configuration.

## Layout

```
apps/
  <name>/                one directory per app
    base/                the manifests every environment shares
    overlays/<cluster>/  what differs on that cluster
clusters/
  clusterfuck/           Argo CD Applications for the one cluster there is so far;
                         root.yaml registers the others
platform/                shared pieces that apps depend on, added when needed
```

An Argo CD Application points at its configuration, for example
`apps/homepage/overlays/clusterfuck`. Most local manifests use Kustomize; some
applications also use Helm charts, such as Jenkins. See each Application in
`clusters/clusterfuck/` for its sources.

## Deliver a cluster application

1. In a branch and worktree, add or change its configuration under `apps/`.
   Follow the existing app's runbook for prerequisites such as secrets and
   storage; those are not created merely by adding an Application file.
2. For a new app, add an Argo CD Application under `clusters/clusterfuck/`
   pointing at the appropriate configuration or chart. Existing apps already
   have one there.
3. Open a pull request, review the rendered changes and checks, then merge.
   The root Application watches that directory on `main`; Argo CD registers the
   new Application and its sync policy determines what it applies.
4. Check the Application's sync and health and then verify the service itself.

The root Application does **not** prune: removing or renaming an Application
file alone does not unregister the old app. Plan removal explicitly. Machine
and cluster bootstrap belongs to `homelab-ansible`, not this deployment path.

## App access and short notes

| App | Access and ownership |
|---|---|
| Headlamp | Read-only dashboard at `https://headlamp.clusterfuck.ra.mad`; registered by `clusters/clusterfuck/headlamp.yaml`. Create a 30-day viewer token with `kubectl -n headlamp create token headlamp-viewer --duration=720h`. |
| Homepage | `https://homepage.clusterfuck.ra.mad` shows status without a login, so anyone on the LAN can see it. Cards are in `apps/homepage/base/config/services.yaml`; the root app registers `clusters/clusterfuck/homepage.yaml`. |
| Longhorn UI | `https://longhorn.clusterfuck.ra.mad`, behind the Keycloak login in `apps/oauth2-proxy`. The root app registers `clusters/clusterfuck/longhorn-ui.yaml`; Longhorn itself is `clusters/clusterfuck/longhorn.yaml`. |

Other app directories contain their own operating instructions where needed.

The detailed runbooks live with their apps: [Ascender](apps/ascender/README.md),
[Backstage](apps/backstage/README.md), [certificates](apps/certificates/README.md),
[cloudflared](apps/cloudflared/README.md), [Garage web UI](apps/garage-webui/README.md),
[Grafana](apps/grafana/README.md), [Jenkins](apps/jenkins/README.md),
[Keycloak](apps/keycloak/README.md), [Loki](apps/loki/README.md),
[Prometheus](apps/prometheus/README.md) and [Vault](apps/vault/README.md).

## Names

Each app is at `<app>.clusterfuck.ra.mad`. That name and everything under it
points at the cluster's floating address, so a new app needs no DNS record.
Manifests name no machine: ask for a node label such as `builder`.

## Rules

- No secrets in this public repository. Some apps receive secrets from Vault
  through External Secrets; others need separate cluster bootstrap steps. See
  the app runbook.
- Keep image and chart references pinned. The Backstage portal releases by
  changing the image tag in its overlay; other apps and charts declare their
  versions in their own configuration. This is an accepted exception to the rule
  against versions in public repositories. It covers applications only, never
  operating system versions.
- `main` is protected. Changes arrive by pull request. Production apps are
  merged by hand; that merge is the decision, and Argo CD then applies it.
