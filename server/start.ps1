param([string]$Device = 'emulator-5554')
$ErrorActionPreference = 'Stop'
$sdk = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA/Android/Sdk")
$properties = Join-Path $PSScriptRoot '../android/local.properties'
if (Test-Path $properties) {
    $line = Get-Content $properties | Where-Object { $_ -like 'sdk.dir=*' } | Select-Object -First 1
    if ($line) { $sdk += $line.Substring(8).Replace('\\','\').Replace('\:',':') }
}
$adb = $sdk | Where-Object { $_ } | ForEach-Object { Join-Path $_ 'platform-tools/adb.exe' } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (!$adb) { $adb = (Get-Command adb.exe).Source }
& $adb -s $Device reverse tcp:43871 tcp:43871
if ($LASTEXITCODE -ne 0) { throw 'ADB reverse failed' }
node (Join-Path $PSScriptRoot 'api.js')
