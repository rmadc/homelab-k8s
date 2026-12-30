#Requires -Version 7.4
<#
Puts Ascender's secrets into Vault, at secret/apps/ascender, once: the key that
encrypts the credentials in its database, the password of its user "admin", the
database's password and the secret of its Keycloak client. All four are made
here at random and never shown.
External Secrets copies them into the cluster. Needs your own Vault token, and
vault-app-secrets.ps1 to have run.

Safe to run again: it only adds what is missing and never replaces. A new encryption key would
make every credential stored in Ascender unreadable.

  pwsh .\scripts\ascender-secret.ps1
#>
param(
    # Runs a shell script, piped into it, where "vault" works. It has to pass
    # $input on: PowerShell does not do that by itself.
    [scriptblock]$Shell = { $input | ssh -o BatchMode=yes naked 'sudo -n k3s kubectl -n vault exec -i vault-0 -- sh -s' }
)
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot\lib\Invoke-Vault.ps1"

$clientSecret = [Security.Cryptography.RandomNumberGenerator]::GetHexString(64, $true)

# Letters and digits only: Ascender's operator refuses quotes and backslashes.
$json = @{
    'secret-key'     = [Security.Cryptography.RandomNumberGenerator]::GetHexString(64, $true)
    'admin-password' = [Security.Cryptography.RandomNumberGenerator]::GetHexString(32, $true)
    'db-password'    = [Security.Cryptography.RandomNumberGenerator]::GetHexString(48, $true)
    'oidc-client-secret' = $clientSecret
} | ConvertTo-Json -Compress

# cas=0: Vault itself refuses to write if anything was ever stored there. Only
# "nothing there" (exit code 2) leads to a write, not a Vault that fails.
$result = Invoke-Vault @"
code=0
vault kv metadata get secret/apps/ascender >/dev/null 2>&1 || code=`$?
if [ `$code -eq 0 ]; then
  # Stored before there was a Keycloak client: add its secret, on standard input.
  if vault kv get -field=oidc-client-secret secret/apps/ascender >/dev/null 2>&1; then
    echo kept
  else
    printf %s '$clientSecret' | vault kv patch secret/apps/ascender oidc-client-secret=- >/dev/null
    echo added
  fi
elif [ `$code -eq 2 ] && vault token lookup >/dev/null; then
  vault kv put -cas=0 secret/apps/ascender - >/dev/null <<'JSON'
$json
JSON
  echo stored
else
  exit 1
fi
"@
if ($result -contains 'stored') { Write-Host 'Stored. The cluster picks it up within five minutes.' }
elseif ($result -contains 'added') { Write-Host 'Added the Keycloak client secret. The rest was left as it was.' }
else { Write-Host 'Already there. Nothing was changed.' }
