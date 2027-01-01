# oauth2-proxy

A Keycloak login in front of the apps that have none of their own. To put an app
behind it, add to its Ingress:

```yaml
traefik.ingress.kubernetes.io/router.entrypoints: websecure
traefik.ingress.kubernetes.io/router.tls: "true"
traefik.ingress.kubernetes.io/router.middlewares: oauth2-proxy-oauth2-proxy-auth@kubernetescrd
```

Only people with the client role `admin` get in. The login cookie is shared by
every name under `clusterfuck.ra.mad`, so other apps there receive it too
(encrypted, 12 hours).

The client, role and both secrets come from `homelab-terraform`, `keycloak/`.
Registered by the root app from `clusters/clusterfuck/oauth2-proxy.yaml`.
