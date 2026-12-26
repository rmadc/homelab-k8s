#Requires -Version 7.4
<#
Makes the secret of the Garage web page: Garage's admin token, read from the
machine that runs Garage, and a login for the user you name. Safe to run again,
to change the password. Nothing is shown, stored on this PC or passed as an
argument.

  pwsh .\scripts\garage-webui-secret.ps1
#>
param(
    [string]$User = 'admin',
    [string]$GarageHost = 'pitufa',
    [string]$Node = 'naked'
)
$ErrorActionPreference = 'Stop'

$token = ssh $GarageHost "sudo sed -n 's/^GARAGE_ADMIN_TOKEN=//p' /etc/garage/secrets.env"
if ($LASTEXITCODE -or -not $token) { throw "No admin token on $GarageHost. Run the 'cluster' job first." }

$password = Read-Host "Password for '$User' on the Garage web page" -MaskInput
if ($password.Length -lt 8) { throw 'Use at least 8 characters.' }

# bcrypt, through htpasswd in a container. The password goes in on its input.
$login = $password | docker run --rm -i httpd:alpine htpasswd -niBC 10 $User
if ($LASTEXITCODE) { throw 'htpasswd failed. Is Docker running?' }
$login = ($login | Where-Object { $_ })[0].Trim()

$manifest = @{
    apiVersion = 'v1'
    kind       = 'List'
    items      = @(
        @{ apiVersion = 'v1'; kind = 'Namespace'; metadata = @{ name = 'garage-webui' } }
        @{
            apiVersion = 'v1'; kind = 'Secret'
            metadata   = @{ name = 'garage-webui-secrets'; namespace = 'garage-webui' }
            stringData = @{ 'admin-token' = $token; login = $login }
        }
    )
} | ConvertTo-Json -Depth 5 -Compress
$manifest | ssh $Node 'sudo k3s kubectl apply -f -'
if ($LASTEXITCODE) { throw 'The cluster did not take the secret.' }
# A running page reads the secret only when it starts.
ssh $Node 'sudo k3s kubectl -n garage-webui rollout restart deployment garage-webui 2>/dev/null || true'
