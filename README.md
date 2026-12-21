# homelab-k8s

Kubernetes manifests for the home lab. Argo CD watches this repository and
applies what is in it. Nothing here is applied by hand.

Status: skeleton. Apps defined so far: `jenkins`. The plan, the order of work and the
reasons are in the Nexus Audio repository, `docs/delivery-plan.md`.

## Layout

```
apps/
  <name>/                one directory per app
    base/                the manifests every environment shares
    overlays/test/       what differs on the test cluster
    overlays/prod/       what differs on the production cluster
clusters/
  test/                  Argo CD Applications for the test cluster (naked)
  prod/                  Argo CD Applications for the production cluster
platform/                shared pieces that apps depend on, added when needed
```

Each Argo CD Application points at one path, for example
`apps/nexus/overlays/prod`. A change under another app's directory does not
touch it. Manifests are plain Kubernetes YAML, built with Kustomize.

## Rules

- No secrets in this repository. It is public. Real secrets are added later
  encrypted (Sealed Secrets or SOPS) or live only in the cluster.
- Images are referenced by commit hash, never `latest`. A release is a change to
  the `images:` entry in an overlay's `kustomization.yaml`.
- `main` is protected. Changes arrive by pull request. Test overlays may merge
  automatically after CI; production overlays need a manual merge and a manual
  sync in Argo CD.
