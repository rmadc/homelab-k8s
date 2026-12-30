# Once per Vault: lets the nightly backup job (apps/vault, snapshot.yaml) take a
# snapshot, and nothing else. Needs vault-pki.ps1 to have run, and a root token.
# Safe to run again.
param(
    # Runs a shell script, piped into it, where "vault" works. It has to pass
    # $input on: PowerShell does not do that by itself.
    [scriptblock]$Shell = { $input | ssh -o BatchMode=yes naked 'sudo -n k3s kubectl -n vault exec -i vault-0 -- sh -s' }
)
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot\lib\Invoke-Vault.ps1"

$null = Invoke-Vault @'
vault policy write vault-snapshot-policy - >/dev/null <<'HCL'
path "sys/storage/raft/snapshot" {
  capabilities = ["read"]
}
HCL
vault write auth/kubernetes/role/vault-snapshot-role \
    bound_service_account_names=vault-snapshot bound_service_account_namespaces=vault \
    audience=vault-snapshot token_policies=vault-snapshot-policy token_ttl=10m >/dev/null
'@

Write-Host 'Done. The backup job may take snapshots of Vault.'
