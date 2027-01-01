# The Semaphore job "apply semaphore" gets a second AppRole of its own: it reads
# the keys that reach every node, which "apply keycloak" must never do.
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

# The second job's login. "patch" keeps the other fields of the entry.
$second = @'
vault policy write semaphore-apply-semaphore-policy - >/dev/null <<'HCL'
path "secret/data/homelab-terraform/state" {
  capabilities = ["read"]
}
path "secret/data/homelab-terraform/semaphore" {
  capabilities = ["read"]
}
path "secret/data/homelab-terraform/apply-semaphore" {
  capabilities = ["read"]
}
path "secret/data/homelab-terraform/ansible-runner-keys" {
  capabilities = ["read"]
}
HCL
role=auth/approle/role/semaphore-apply-semaphore-role
vault write $role token_policies=semaphore-apply-semaphore-policy \
    token_ttl=20m token_max_ttl=1h secret_id_ttl=0 >/dev/null
role_id=$(vault read -field=role_id $role/role-id)
entry=homelab-terraform/apply-semaphore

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
  echo kept-second
else
  secret_id=$(vault write -f -field=secret_id $role/secret-id)
  if vault kv get -mount=secret $entry >/dev/null 2>&1; then how=patch; else how=put; fi
  printf %s "$secret_id" | vault kv $how -mount=secret $entry \
      TF_VAR_vault_role_id="$role_id" TF_VAR_vault_role_secret_id=- >/dev/null
  echo stored-second
fi
'@
$secondResult = Invoke-Vault "rotate=$rotation`n$second"
if ($secondResult -contains 'stored-second') { Write-Host 'Stored a new login at secret/homelab-terraform/apply-semaphore. Apply homelab-terraform, semaphore/.' }

if ($result -contains 'stored') { Write-Host 'Stored a new login at secret/homelab-terraform/semaphore. Apply homelab-terraform, semaphore/.' }
else { Write-Host 'The stored login works. Nothing was replaced.' }
