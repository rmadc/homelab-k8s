# Makes a person's login for Vault, with fewer rights than the root token: it
# reads and writes secrets under secret/, makes certificates and looks at the
# settings, but cannot change policies, logins or engines. It may configure
# only what homelab-terraform's vault/ manages: ACME and the Keycloak login.
# Run vault-pki.ps1 first. Safe to run again: it updates the rights and leaves
# the password alone. It asks for one only for a new login, or with -ResetPassword.
param(
    [ValidatePattern('^[a-z][a-z0-9-]*$')]
    [string]$User = 'ra',
    [switch]$ResetPassword,
    # Runs a shell script, piped into it, where "vault" works. It has to pass
    # $input on: PowerShell does not do that by itself.
    [scriptblock]$Shell = { $input | ssh -o BatchMode=yes naked 'sudo -n k3s kubectl -n vault exec -i vault-0 -- sh -s' }
)
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot\lib\Invoke-Vault.ps1"

$rights = "token_policies=person-$User token_ttl=8h token_max_ttl=24h"
$exists = @(Invoke-Vault "if vault read auth/userpass/users/$User >/dev/null 2>&1; then echo yes; fi") -contains 'yes'
if ($ResetPassword -or -not $exists) {
    $password = Read-Host "New password for $User" -MaskInput
    if ($password -cne (Read-Host 'The same again' -MaskInput)) { throw 'The two differ.' }
    if ($password.Length -lt 12) { throw 'Use at least 12 characters.' }
    # Inside single quotes in the shell, only a single quote needs care.
    $quoted = $password.Replace("'", "'\''")
    $login = "printf %s '$quoted' | vault write auth/userpass/users/$User password=- $rights >/dev/null"
}
else { $login = "vault write auth/userpass/users/$User $rights >/dev/null" }

$null = Invoke-Vault @"
vault secrets list | grep -q '^secret/' || vault secrets enable -path=secret kv-v2 >/dev/null
vault auth list | grep -q '^userpass/' || vault auth enable userpass >/dev/null

# For certificates made by hand. The "home" role signs any kind of key, and
# Vault only makes a key itself when the role names one.
vault write pki/roles/hand allowed_domains=ra.mad allow_subdomains=true \
    allow_bare_domains=true allow_wildcard_certificates=true \
    require_cn=false key_type=rsa key_bits=2048 max_ttl=2160h >/dev/null

vault policy write person-$User - >/dev/null <<'HCL'
path "secret/*" {
  capabilities = ["create", "read", "update", "patch", "delete", "list"]
}
path "pki/issue/hand" {
  capabilities = ["create", "update"]
}
path "pki/sign/home" {
  capabilities = ["create", "update"]
}
path "auth/userpass/users/$User/password" {
  capabilities = ["update"]
}
path "sys/mounts" {
  capabilities = ["read"]
}
path "sys/auth" {
  capabilities = ["read"]
}
path "sys/policies/acl" {
  capabilities = ["list"]
}
path "sys/policies/acl/*" {
  capabilities = ["read"]
}
path "pki/roles" {
  capabilities = ["list"]
}
path "pki/roles/*" {
  capabilities = ["read"]
}
path "auth/kubernetes/role" {
  capabilities = ["list"]
}
path "auth/kubernetes/role/*" {
  capabilities = ["read"]
}
# homelab-terraform, vault/: ACME on the certificate engine. Nothing here can
# remove the engine or touch another role.
path "sys/mounts/pki" {
  capabilities = ["read"]
}
path "sys/mounts/pki/tune" {
  capabilities = ["read", "update"]
}
path "pki/config/cluster" {
  capabilities = ["read", "update"]
}
path "pki/config/acme" {
  capabilities = ["read", "update"]
}
path "pki/roles/machine-certificate-role" {
  capabilities = ["create", "read", "update", "delete"]
}
# homelab-terraform, vault/: the login through Keycloak. It can set up that one
# method and its role, not remove the method or add another.
path "sys/auth/oidc" {
  capabilities = ["create", "read", "update", "sudo"]
}
path "sys/auth/oidc/tune" {
  capabilities = ["read", "update", "sudo"]
}
path "sys/mounts/auth/oidc" {
  capabilities = ["read"]
}
# Vault counts this path as root's, so sudo is needed here too.
path "sys/mounts/auth/oidc/tune" {
  capabilities = ["read", "update", "sudo"]
}
path "auth/oidc/config" {
  capabilities = ["create", "read", "update"]
}
path "auth/oidc/role/homelab-admin-role" {
  capabilities = ["create", "read", "update", "delete"]
}
HCL

$login
"@

Write-Host "Done. Log in at https://vault.clusterfuck.ra.mad with the method Username, as $User."
