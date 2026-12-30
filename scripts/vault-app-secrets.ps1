# Once per Vault: lets every app read its own secrets and no others. The account
# "vault-reader" in a namespace may read secret/apps/<namespace> and anything
# under it, so a new app needs nothing here. What is filed outside apps/, such
# as Terraform's keys, no namespace can read, whatever it is called. Needs
# vault-pki.ps1 and vault-login.ps1 to have run, and a root token. Safe to run
# again.
param(
    # Runs a shell script, piped into it, where "vault" works.
    [scriptblock]$Shell = { $input | ssh -o BatchMode=yes naked 'sudo -n k3s kubectl -n vault exec -i vault-0 -- sh -s' }
)
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot\lib\Invoke-Vault.ps1"

# The policy names the caller's own namespace. Vault knows it from the login,
# and finds it through the identifier of that login method.
$null = Invoke-Vault @'
accessor=$(vault read -field=accessor sys/auth/kubernetes)
ns="{{identity.entity.aliases.$accessor.metadata.service_account_namespace}}"
vault policy write app-secrets-read-policy - >/dev/null <<HCL
path "secret/data/apps/$ns" {
  capabilities = ["read"]
}
path "secret/data/apps/$ns/*" {
  capabilities = ["read"]
}
HCL
vault write auth/kubernetes/role/app-secrets-read-role \
    bound_service_account_names=vault-reader bound_service_account_namespaces='*' \
    audience=vault token_policies=app-secrets-read-policy token_ttl=10m >/dev/null
'@
Write-Host 'Done. Each app may read the secrets filed under apps/<its namespace>.'
