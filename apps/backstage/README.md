# Backstage

The developer portal, reachable at `https://backstage.clusterfuck.ra.mad`. Its
code and image come from the homelab-backstage repository. Traefik serves a
certificate from the home CA; devices need to trust that root.

Sign-in is with GitHub, for the accounts that repository lists. The GitHub App
needs the callback `https://backstage.clusterfuck.ra.mad/api/auth/github/handler/frame`.

## Releases

Change `newTag` in `overlays/clusterfuck/kustomization.yaml` to a commit that
ran on pre, and merge. Argo CD applies it. Rolling back is reverting that commit.

## Secrets (not in Git)

`backstage-secrets` holds the tokens and `ghcr-pull` lets the node pull the
private image. Both are made by `pwsh cluster-secrets.ps1 -Apply` in
homelab-backstage. The Jenkins token is not among them: it comes from Vault, as
the Secret `backstage-jenkins-api-token`.

## Data

One 1 Gi Longhorn volume holds settings. Everything else is collected again.

## Registration

The root app registers it from `clusters/clusterfuck/backstage.yaml`.
