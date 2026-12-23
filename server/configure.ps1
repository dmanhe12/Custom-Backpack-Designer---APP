param([Parameter(Mandatory)][string]$PublicKey)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'PackCraft'
$config = Join-Path $dir 'db.json'
$key = Join-Path $dir 'public_key.pem'
if ((Test-Path $config) -or (Test-Path $key)) { throw 'Existing PackCraft configuration. No changes made.' }
$pem = (Get-Content -LiteralPath $PublicKey -Raw).Trim()
if ($pem -notmatch '^-----BEGIN PUBLIC KEY-----\s+[a-zA-Z0-9+/=\s]+-----END PUBLIC KEY-----$') {
    throw 'Expected the complete MySQL public key in PEM format.'
}
$secret = Read-Host 'MySQL password for packcraft_app' -AsSecureString
if (!$secret.Length) { throw 'Password required' }
$credential = [System.Management.Automation.PSCredential]::new('packcraft_app', $secret)
$settings = @{
    host = '127.0.0.1'
    port = 3306
    database = 'packcraft'
    user = $credential.UserName
    password = $credential.GetNetworkCredential().Password
}
New-Item -ItemType Directory -Path $dir -Force | Out-Null
[IO.File]::WriteAllText($key, $pem)
[IO.File]::WriteAllText($config, ($settings | ConvertTo-Json))
Write-Output 'PackCraft local configuration created.'
