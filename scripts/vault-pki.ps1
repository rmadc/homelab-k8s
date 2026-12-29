# Sets up Vault as the certificate authority under a root kept outside the
# cluster, and lets cert-manager ask it for certificates.
# See apps/certificates/README.md. Safe to run again.
param(
    # Holds root.crt and root.key. The key is only read on this machine.
    [string]$RootDir = "$HOME\ra-root-ca",
    # The Proxmox host that gets its certificate over ACME, as root over SSH.
    [string]$ProxmoxHost = 'proxmaxxing',
    # Runs a shell script, piped into it, where "vault" works. It has to pass
    # $input on: PowerShell does not do that by itself.
    [scriptblock]$Shell = { $input | ssh -o BatchMode=yes naked 'sudo -n k3s kubectl -n vault exec -i vault-0 -- sh -s' }
)
$ErrorActionPreference = 'Stop'

$openssl = (Get-Command openssl -ErrorAction SilentlyContinue).Source
if (-not $openssl) { $openssl = "$env:ProgramFiles\Git\ucrt64\bin\openssl.exe" }
foreach ($file in $openssl, "$RootDir\root.crt", "$RootDir\root.key") {
    if (-not (Test-Path $file)) { throw "Not found: $file" }
}

. "$PSScriptRoot\lib\Invoke-Vault.ps1"

$state = Invoke-Vault @'
vault token lookup >/dev/null
vault secrets list | grep -q '^pki/' || vault secrets enable pki >/dev/null
vault secrets tune -max-lease-ttl=43800h pki >/dev/null
if vault read pki/issuer/default >/dev/null 2>&1; then echo HAVE; else echo NONE; fi
'@

if ($state -contains 'NONE') {
    # Vault makes the key and keeps it; only the signing request comes out.
    $csr = Invoke-Vault @'
vault write -field=csr pki/intermediate/generate/internal \
    common_name="Ra Home Vault Intermediate CA" key_type=rsa key_bits=4096
'@
    $work = New-Item -ItemType Directory -Force "$RootDir\vault-intermediate"
    Set-Content "$work\intermediate.csr" $csr
    Set-Content "$work\intermediate.ext" @(
        'basicConstraints=critical,CA:TRUE,pathlen:0'
        'keyUsage=critical,keyCertSign,cRLSign'
        'subjectKeyIdentifier=hash'
        'authorityKeyIdentifier=keyid'
    )
    Write-Host 'Signing with the root. openssl asks for its passphrase.'
    & $openssl x509 -req -in "$work\intermediate.csr" -CA "$RootDir\root.crt" -CAkey "$RootDir\root.key" `
        -CAcreateserial -days 1825 -sha256 -extfile "$work\intermediate.ext" -out "$work\intermediate.crt"
    if ($LASTEXITCODE -ne 0) { throw 'openssl could not sign the intermediate.' }
    & $openssl verify -CAfile "$RootDir\root.crt" "$work\intermediate.crt"
    if ($LASTEXITCODE -ne 0) { throw 'The signed intermediate does not verify against the root.' }

    $pem = (Get-Content "$work\intermediate.crt") -join "`n"
    $null = Invoke-Vault @"
vault write pki/intermediate/set-signed certificate=- >/dev/null <<'PEM'
$pem
PEM
"@

    # Vault dates what it signs 30 seconds back and refuses to start before its
    # intermediate does. Wait before cert-manager is let in, or its first request
    # fails and it does not try again for an hour.
    Write-Host 'Waiting until the new intermediate can sign.'
    Start-Sleep -Seconds 35
}

$null = Invoke-Vault @'
vault write pki/roles/home allowed_domains=ra.mad allow_subdomains=true \
    allow_bare_domains=true allow_wildcard_certificates=true \
    require_cn=false key_type=any max_ttl=2160h >/dev/null
vault policy write pki-sign-home - >/dev/null <<'HCL'
path "pki/sign/home" {
  capabilities = ["create", "update"]
}
HCL
vault auth list | grep -q '^kubernetes/' || vault auth enable kubernetes >/dev/null
vault write auth/kubernetes/config kubernetes_host=https://kubernetes.default.svc >/dev/null
vault write auth/kubernetes/role/cert-manager \
    bound_service_account_names=vault-issuer bound_service_account_namespaces=cert-manager \
    audience=vault://home token_policies=pki-sign-home token_ttl=10m >/dev/null
'@

# ACME, the protocol of Let's Encrypt, for machines that cert-manager does not
# serve. Only the role below can be asked, only for these names, and only with a
# registration key that Vault hands out here.
$role = 'proxmox-certificate-role'
$vaultUrl = 'https://vault.clusterfuck.ra.mad/v1/pki'
$null = Invoke-Vault @"
vault secrets tune -passthrough-request-headers=If-Modified-Since \
    -allowed-response-headers=Last-Modified -allowed-response-headers=Location \
    -allowed-response-headers=Replay-Nonce -allowed-response-headers=Link pki >/dev/null
vault write pki/config/cluster path=$vaultUrl aia_path=$vaultUrl >/dev/null
vault write pki/roles/$role allowed_domains=proxmox.ra.mad,proxmaxxing.ra.mad \
    allow_bare_domains=true allow_subdomains=false allow_wildcard_certificates=false \
    key_type=any max_ttl=2160h >/dev/null
vault write pki/config/acme enabled=true allowed_roles=$role \
    default_directory_policy=forbid eab_policy=always-required >/dev/null
"@

# Proxmox registers once, with a key that works once. It goes from Vault to the
# host without being shown.
$accounts = ssh $ProxmoxHost 'pvesh get /cluster/acme/account --output-format json'
if ($LASTEXITCODE) { throw "Could not ask $ProxmoxHost for its ACME accounts." }
if (-not ($accounts | ConvertFrom-Json)) {
    $eab = (Invoke-Vault "vault write -f -format=json pki/roles/$role/acme/new-eab") -join "`n" | ConvertFrom-Json
    ssh $ProxmoxHost "pvesh create /cluster/acme/account --name default --contact root@ra.mad --directory $vaultUrl/roles/$role/acme/directory --eab-kid $($eab.data.id) --eab-hmac-key $($eab.data.key)"
    if ($LASTEXITCODE) { throw "$ProxmoxHost could not register with Vault." }
}

Write-Host 'Done. Vault signs for names under ra.mad, cert-manager may ask it, and so may Proxmox.'
