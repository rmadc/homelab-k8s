# Argo CD

https://argocd.clusterfuck.ra.mad. On the command line:
`argocd login argocd.clusterfuck.ra.mad`.

## Who installs it

Argo CD manages itself from this folder:

- `base/` is the upstream manifest at a pinned tag with the lab's changes.
- `overlays/clusterfuck/` adds the route, the Keycloak login and its secret.
  `clusters/clusterfuck/argocd.yaml` points Argo CD at it.

On a cluster without Argo CD, homelab-ansible (role argocd) applies `base/` and
the root Application once. It never touches them again, so a change is a merge
here. The Application does not prune: Argo CD must not remove parts of itself.

## After a change

The server reads some settings only when it starts. After changing `argocd-cm`
(the login), and once on a new cluster when Keycloak is set up:

```
kubectl -n argocd rollout restart deployment/argocd-server
```

## If Argo CD is broken

Apply the folder by hand from a checkout of `main`, on a server:

```
kubectl apply --server-side --force-conflicts -k apps/argocd/overlays/clusterfuck
```

## Login

**Log in via Keycloak**; members of `homelab-admins-group` are admins. The
`admin` password login stays for when Keycloak is down.
