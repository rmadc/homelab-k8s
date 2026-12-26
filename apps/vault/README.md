# Vault

Secrets, and later the certificate authority.
https://vault.clusterfuck.ra.mad

Registered by the root app from `clusters/clusterfuck/vault.yaml`.

## Once: initialise

```
kubectl -n vault exec -it vault-0 -- vault operator init
```

It prints five unseal keys and a root token, **once**. Put them in a password
manager, never in git. Without three of the keys the data is lost.

## After every restart: unseal

Vault starts sealed, and Argo CD shows it as not ready until it is unsealed.
Run this three times, with a different key each time; it asks for the key, so
it stays out of the shell history:

```
kubectl -n vault exec -it vault-0 -- vault operator unseal
```

Use this and not the web page: until Vault has a trusted certificate, keys
typed there cross the network unprotected.

## Log in

https://vault.clusterfuck.ra.mad, method **Username**. Make or reset the login
with the root token (Vault unsealed, `vault-pki.ps1` already run):

```powershell
pwsh .\scripts\vault-login.ps1
```

It can use secrets under `secret/`, make certificates and read the settings.
Changing policies, logins or engines takes a root token. Once the login works,
the root token can be revoked; three unseal keys make a new one with
`vault operator generate-root`.

## Secrets for apps

Once per Vault, with a root token:

```powershell
pwsh .\scripts\vault-app-secrets.ps1
```

After that an app needs nothing from an administrator. Put its values at
`secret/<namespace>` with your own login, and give the app a ServiceAccount
`vault-reader`, a SecretStore with the role `app` and an ExternalSecret; see
`apps/garage-webui/base/secret.yaml`.

## Upgrades

The chart does not restart the pod by itself. After an upgrade, delete
`vault-0`, then unseal.

## Not done yet

- Backups. Longhorn's two copies are not one. Put no secret here that exists
  nowhere else until Raft snapshots go to storage outside the cluster.
- Auto-unseal.
