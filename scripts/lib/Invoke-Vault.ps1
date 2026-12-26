# Dot-sourced by the vault-*.ps1 scripts. It asks for a Vault token once and
# defines Invoke-Vault, which runs a shell script where "vault" works. The
# caller sets $Shell: a script block that runs what is piped into it.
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
