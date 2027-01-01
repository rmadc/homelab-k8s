# homelab-k8s

Kubernetes manifests for the home lab. Argo CD watches this repository and
applies what is in it. Nothing here is applied by hand.

The root application (`bootstrap/root.yaml`) watches `clusters/clusterfuck/`,
so adding an app there is a merge. homelab-ansible installs Argo CD and applies
the root; that is the only step from outside git.

Status: skeleton. Apps defined so far: `jenkins`, `headlamp`, `longhorn`, `longhorn-ui`, `prometheus`, `backstage`, `cloudflared`, `vault`, `cert-manager`, `certificates`, `homepage`, `grafana`, `loki`, `argocd` (its route only), `cloudnative-pg`, `plugin-barman-cloud`, `keycloak`, `polaris`, `krr`, `goldilocks`, `external-secrets`, `ascender`, `root-ca-page`. The plan, the order of work and the
reasons are in the Nexus Audio repository, `docs/delivery-plan.md`.

## Layout

```
apps/
  <name>/                one directory per app
    base/                the manifests every environment shares
    overlays/<cluster>/  what differs on that cluster
bootstrap/
  root.yaml            the application that registers the others
clusters/
  clusterfuck/           Argo CD Applications for the one cluster there is so far
platform/                shared pieces that apps depend on, added when needed
```

Each Argo CD Application points at one path, for example
`apps/jenkins/overlays/clusterfuck`. A change under another app's directory does not
touch it. Manifests are plain Kubernetes YAML, built with Kustomize.

## Names

Each app is at `<app>.clusterfuck.ra.mad`. That name and everything under it
points at the cluster's floating address, so a new app needs no DNS record.
Manifests name no machine: ask for a node label such as `builder`.

## Rules

- No secrets in this repository. It is public. Real secrets are added later
  encrypted (Sealed Secrets or SOPS) or live only in the cluster.
- Images are referenced by commit hash, never `latest`. A release is a change to
  the `images:` entry in an overlay's `kustomization.yaml`.
  (The Backstage portal works this way, and its merge is applied at once.)
- `main` is protected. Changes arrive by pull request. Production apps are
  merged by hand; that merge is the decision, and Argo CD then applies it.
