# Certificates

```
root (kept outside the cluster; your devices trust this)
 └── intermediate, inside Vault
      └── cert-manager asks Vault ──► Secret ──► Traefik
```

cert-manager comes from `clusters/clusterfuck/cert-manager.yaml`; the issuer and
Traefik's certificate from `clusters/clusterfuck/certificates.yaml`.

## Once: give Vault its intermediate

Vault must be unsealed. The root's certificate and key are expected in
`~/ra-root-ca`. It asks for a Vault token and then for the root's passphrase:

```powershell
pwsh .\scripts\vault-pki.ps1
```

It can be run again; what already exists is kept. The intermediate lasts five
years. Vault's private key for it never leaves Vault.

## Machines outside the cluster

They ask Vault themselves, over ACME. homelab-terraform's `vault/` turns that on,
after this script has made the engine. After a new Vault, apply it again.

## Trust the root

Once on each device. On Windows:

```powershell
certutil -user -addstore Root $HOME\ra-root-ca\root.crt
```

If Firefox still warns, import `root.crt` under Settings, Certificates,
Authorities.

## If Vault is lost

Deploy a new one and run the script again. Devices keep trusting the same root.
