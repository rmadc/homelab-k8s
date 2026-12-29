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

## Proxmox

Proxmox is not in the cluster, so it asks Vault itself, over ACME. The script
turns ACME on for one role, for the host's two names, and registers the host
once. homelab-ansible then orders the certificate, and Proxmox renews it on its
own while Vault is unsealed. It proves it owns a name by answering on port 80,
which it opens only for that moment.

After a new Vault, remove the old account first, then run the script again:

```powershell
ssh proxmaxxing pvenode acme account deactivate default
```

## Trust the root

Once on each device. On Windows:

```powershell
certutil -user -addstore Root $HOME\ra-root-ca\root.crt
```

If Firefox still warns, import `root.crt` under Settings, Certificates,
Authorities.

## If Vault is lost

Deploy a new one and run the script again. Devices keep trusting the same root.
