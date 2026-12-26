#Requires -Version 7.4
<#
Sets one new webhook secret in Jenkins, Argo CD and GitHub. Safe to run again.
The secret is never shown, stored on this PC or passed as an argument.

  pwsh .\scripts\webhooks.ps1 -Url https://<the tunnel's hostname>

Jenkins is restarted to read it.
#>
param(
    [Parameter(Mandatory)][string]$Url,
    [string]$Owner = 'rmadc',
    [string]$GitOpsRepository = 'homelab-k8s',
    [string]$Node = 'naked'
)
$ErrorActionPreference = 'Stop'
$Url = $Url.TrimEnd('/')

function Invoke-Checked([scriptblock]$Command) {
    & $Command
    if ($LASTEXITCODE) { throw "Failed: $Command" }
}

# Repositories with a Jenkinsfile get the Jenkins hook.
$repositories = Invoke-Checked { gh repo list $Owner --source --no-archived --limit 100 --json name --jq '.[].name' }
$jenkins = foreach ($name in $repositories) {
    $root = Invoke-Checked { gh api "repos/$Owner/$name/contents" --jq '.[].name' }
    if ($root -ccontains 'Jenkinsfile') { $name }
}

$secret = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32)).ToLower()

$patch = @{ stringData = @{ 'webhook-secret' = $secret } } | ConvertTo-Json -Compress
Invoke-Checked { $patch | ssh $Node 'sudo k3s kubectl -n jenkins patch secret jenkins-secrets --type merge --patch-file /dev/stdin' }
$patch = @{ stringData = @{ 'webhook.github.secret' = $secret } } | ConvertTo-Json -Compress
Invoke-Checked { $patch | ssh $Node 'sudo k3s kubectl -n argocd patch secret argocd-secret --type merge --patch-file /dev/stdin' }
Invoke-Checked { ssh $Node 'sudo k3s kubectl -n jenkins rollout restart statefulset jenkins' }

function Set-Hook([string]$Repository, [string]$Target, [string[]]$Events) {
    $id = Invoke-Checked { gh api "repos/$Owner/$Repository/hooks" --jq ".[] | select(.config.url == `"$Target`") | .id" }
    $body = @{
        active = $true
        events = $Events
        config = @{ url = $Target; content_type = 'json'; secret = $secret; insecure_ssl = '0' }
    } | ConvertTo-Json -Depth 3
    $method, $path = $id ? ('PATCH', "repos/$Owner/$Repository/hooks/$id") : ('POST', "repos/$Owner/$Repository/hooks")
    Invoke-Checked { $body | gh api -X $method $path --input - --silent }
    "$Repository -> $Target"
}

foreach ($name in $jenkins) { Set-Hook $name "$Url/github-webhook/" 'push', 'pull_request' }
Set-Hook $GitOpsRepository "$Url/api/webhook" 'push'
