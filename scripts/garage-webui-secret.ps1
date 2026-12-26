#Requires -Version 7.4
<#
Puts the secret of the Garage web page into Vault, at secret/garage-webui:
Garage's admin token, read from the machine that runs Garage, and a login for
the user you name. External Secrets copies it into the cluster. Safe to run
again, to change the password. Nothing is shown, stored on this PC or passed as
an argument.

  pwsh .\scripts\garage-webui-secret.ps1
#>
param(
    [string]$User = 'admin',
    [string]$GarageHost = 'pitufa',
    # Runs a shell script, piped into it, where "vault" works.
    [scriptblock]$Shell = { $input | ssh -o BatchMode=yes naked 'sudo -n k3s kubectl -n vault exec -i vault-0 -- sh -s' }
)
$ErrorActionPreference = 'Stop'

$token = ssh $GarageHost "sudo sed -n 's/^GARAGE_ADMIN_TOKEN=//p' /etc/garage/secrets.env"
if ($LASTEXITCODE -or -not $token) { throw "No admin token on $GarageHost. Run the 'cluster' job first." }

$password = Read-Host "Password for '$User' on the Garage web page" -MaskInput
if ($password.Length -lt 8) { throw 'Use at least 8 characters.' }

# bcrypt, through htpasswd in a container. The password goes in on its input.
$login = $password | docker run --rm -i httpd:alpine htpasswd -niBC 10 $User
if ($LASTEXITCODE) { throw 'htpasswd failed. Is Docker running?' }
# htpasswd ends with an empty line. @() keeps a single line a list, so that [0]
# is the line and not its first letter.
$login = @($login | Where-Object { $_ })[0].Trim()

$json = @{ 'admin-token' = "$token".Trim(); login = $login } | ConvertTo-Json -Compress

. "$PSScriptRoot\lib\Invoke-Vault.ps1"

$null = Invoke-Vault @"
vault kv put secret/garage-webui - >/dev/null <<'JSON'
$json
JSON
"@
Write-Host 'Stored. The cluster picks it up within five minutes.'
