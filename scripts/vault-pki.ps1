# Sets up Vault as the certificate authority under a root kept outside the
# cluster, and lets cert-manager ask it for certificates.
# See apps/certificates/README.md. Safe to run again.
param(
    # Holds root.crt and root.key. The key is only read on this machine.
    [string]$RootDir = "$HOME\ra-root-ca",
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

$token = Read-Host 'Vault token' -MaskInput
if ($token -notmatch '^[\w.-]+$') { throw 'That does not look like a Vault token.' }

# The token travels inside the script, on standard input, never as an argument.
# The closing "#" takes the carriage return PowerShell adds after the last line.
function Invoke-Vault([string]$Script) {
    $text = "set -eu`nexport VAULT_TOKEN='$token' VAULT_ADDR=http://127.0.0.1:8200`n$Script`necho`necho finished`n#"
    $output = $text.Replace("`r", '') | & $Shell
    if ($LASTEXITCODE -ne 0) { throw "Vault command failed (exit $LASTEXITCODE)." }
    if (@($output)[-1] -ne 'finished') { throw 'The script did not reach Vault.' }
    $output | Select-Object -SkipLast 1
}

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

Write-Host 'Done. Vault signs for names under ra.mad, and cert-manager may ask it.'
