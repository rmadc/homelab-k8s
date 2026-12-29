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

https://vault.clusterfuck.ra.mad, method **Username**. Make or update the login
(`-ResetPassword` sets a new password) with the root token (Vault unsealed, `vault-pki.ps1` already run):

```powershell
pwsh .\scripts\vault-login.ps1
```

Everyday login is the method **OIDC**, through Keycloak (homelab-terraform,
`vault/`); this one is for when Keycloak is down.

It can use secrets under `secret/`, make certificates and read the settings.
Changing policies, logins or engines takes a root token. Once the login works,
the root token can be revoked, after you have made a new one this way once.

## A new root token

Three unseal keys make one, but since Vault 2.0 only while this line is in the
config in `values.yaml`, or with a token you no longer have:

```
enable_unauthenticated_access = ["generate-root"]
```

While it is there, anyone who reaches Vault can start (not finish) the process,
so merge it, use it and take it out again.

The pod does not restart for a config change, and a restart would seal Vault.
Once Argo CD has synced (a minute or two), reload instead:

```
kubectl -n vault exec vault-0 -- sh -c 'cp /vault/config/extraconfig-from-values.hcl /tmp/storageconfig.hcl && kill -HUP $(pidof vault)'
```

Then, on your own screen only, because the two values printed at the end of
steps 1 and 2 together give the token:

```
kubectl -n vault exec -it vault-0 -- vault operator generate-root -init
kubectl -n vault exec -it vault-0 -- vault operator generate-root
kubectl -n vault exec vault-0 -- vault operator generate-root -decode=<encoded token> -otp=<OTP>
```

1. Prints an OTP. Keep it until step 3.
2. Run three times, with a different unseal key each time. The third prints the
   encoded token.
3. Prints the root token.

After removing the line, reload the same way.

## Upgrades

The chart does not restart the pod by itself. After an upgrade, delete
`vault-0`, then unseal.

## Limits

There are no backups. Longhorn's two copies are not one, so put no secret here
that exists nowhere else.
