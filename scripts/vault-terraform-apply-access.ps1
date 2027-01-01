# The jobs "apply semaphore" and "apply ascender" each get an AppRole of their
# own: they read the keys that reach every node, which "apply keycloak" must
# never do.
#
# Once per Vault: gives the Semaphore job "apply keycloak" (homelab-terraform,
# semaphore/) a login of its own, an AppRole, that may read Terraform's Keycloak
# login and write the apps' client secrets, and nothing else. A person's login
# may not change that: whoever could, could give the job any right and then log
# in as it. Needs a root token. Safe to run again: the stored login is kept while
# it works.
#
# -Rotate ends every login given out before and stores a new one. Then apply
# homelab-terraform, semaphore/, with secrets_version raised.
param(
    [switch]$Rotate,
    # Runs a shell script, piped into it, where "vault" works.
    [scriptblock]$Shell = { $input | ssh -o BatchMode=yes naked 'sudo -n k3s kubectl -n vault exec -i vault-0 -- sh -s' }
)
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot\lib\Invoke-Vault.ps1"

$rotation = if ($Rotate) { 'yes' } else { 'no' }
$script = @'
vault auth list | grep -q '^approle/' || vault auth enable approle >/dev/null
vault policy write semaphore-terraform-apply-policy - >/dev/null <<'HCL'
path "secret/data/homelab-terraform/keycloak" {
  capabilities = ["read"]
}
path "secret/data/apps/+/oidc-client" {
  capabilities = ["create", "read", "update"]
}
path "secret/metadata/apps/+/oidc-client" {
  capabilities = ["read"]
}
path "secret/data/apps/+/backstage-jenkins-api-token" {
  capabilities = ["create", "read", "update"]
}
path "secret/metadata/apps/+/backstage-jenkins-api-token" {
  capabilities = ["read"]
}
HCL
role=auth/approle/role/semaphore-terraform-apply-role
# The token outlives a plan that waits a while for approval.
vault write $role token_policies=semaphore-terraform-apply-policy \
    token_ttl=20m token_max_ttl=1h secret_id_ttl=0 >/dev/null
role_id=$(vault read -field=role_id $role/role-id)

works=no
if [ "$rotate" = no ]; then
  stored=$(vault kv get -mount=secret -field=TF_VAR_vault_role_secret_id homelab-terraform/semaphore 2>/dev/null) || stored=
  if [ -n "$stored" ] && printf %s "$stored" | vault write auth/approle/login role_id="$role_id" secret_id=- >/dev/null 2>&1; then
    works=yes
  fi
else
  for accessor in $(vault list $role/secret-id 2>/dev/null | tail -n +3); do
    vault write $role/secret-id-accessor/destroy secret_id_accessor="$accessor" >/dev/null
  done
fi

if [ $works = yes ]; then
  echo kept
else
  secret_id=$(vault write -f -field=secret_id $role/secret-id)
  printf %s "$secret_id" | vault kv put -mount=secret homelab-terraform/semaphore \
      TF_VAR_vault_role_id="$role_id" TF_VAR_vault_role_secret_id=- >/dev/null
  echo stored
fi
'@
$result = Invoke-Vault "rotate=$rotation`n$script"

# The other jobs, each with a login of its own. Their entry is named after the
# job, and "patch" keeps the other fields of it.
$others = [ordered]@{
    'apply-semaphore' = 'homelab-terraform/state', 'homelab-terraform/semaphore', 'homelab-terraform/apply-semaphore',
                        'homelab-terraform/apply-ascender', 'homelab-terraform/ansible-runner-keys'
    'apply-ascender'  = 'homelab-terraform/state', 'homelab-terraform/ansible-runner-keys', 'apps/ascender'
}
foreach ($job in $others.Keys) {
    $paths = $others[$job] | ForEach-Object { "path `"secret/data/$_`" {`n  capabilities = [`"read`"]`n}" }
    $text = @'
vault policy write semaphore-@job@-policy - >/dev/null <<'HCL'
@paths@
HCL
role=auth/approle/role/semaphore-@job@-role
vault write $role token_policies=semaphore-@job@-policy \
    token_ttl=20m token_max_ttl=1h secret_id_ttl=0 >/dev/null
role_id=$(vault read -field=role_id $role/role-id)
entry=homelab-terraform/@job@

works=no
if [ "$rotate" = no ]; then
  stored=$(vault kv get -mount=secret -field=TF_VAR_vault_role_secret_id $entry 2>/dev/null) || stored=
  if [ -n "$stored" ] && printf %s "$stored" | vault write auth/approle/login role_id="$role_id" secret_id=- >/dev/null 2>&1; then
    works=yes
  fi
else
  for accessor in $(vault list $role/secret-id 2>/dev/null | tail -n +3); do
    vault write $role/secret-id-accessor/destroy secret_id_accessor="$accessor" >/dev/null
  done
fi

if [ $works = yes ]; then
  echo kept-other
else
  secret_id=$(vault write -f -field=secret_id $role/secret-id)
  if vault kv get -mount=secret $entry >/dev/null 2>&1; then how=patch; else how=put; fi
  printf %s "$secret_id" | vault kv $how -mount=secret $entry \
      TF_VAR_vault_role_id="$role_id" TF_VAR_vault_role_secret_id=- >/dev/null
  echo stored-other
fi
'@
    $text = $text.Replace('@job@', $job).Replace('@paths@', $paths -join "`n")
    $answer = Invoke-Vault "rotate=$rotation`n$text"
    if ($answer -contains 'stored-other') { Write-Host "Stored a new login at secret/homelab-terraform/$job. Apply homelab-terraform, semaphore/." }
}

if ($result -contains 'stored') { Write-Host 'Stored a new login at secret/homelab-terraform/semaphore. Apply homelab-terraform, semaphore/.' }
else { Write-Host 'The stored login works. Nothing was replaced.' }
