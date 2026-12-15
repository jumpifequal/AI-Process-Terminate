# Run after building the application and build_obj\security-tests.exe.
$ErrorActionPreference = 'Stop'
if (([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this test as a standard user.'
}
$root = Split-Path $PSScriptRoot
$key = 'fixture' + [guid]::NewGuid().ToString('N')
$directory = (New-Item -ItemType Directory -Path (Join-Path $root "build_obj\$key")).FullName
$app = Join-Path $directory 'AIProcess-Terminate.exe'
$target = Join-Path $directory "$key.exe"
$control = Join-Path $directory 'control.exe'
$ini = Join-Path $directory 'AIProcess-Terminate.ini'
if ($app.Length -ge 260) { throw 'Fixture path too long' }
Copy-Item -LiteralPath (Join-Path $root 'AIProcess-Terminate.exe') -Destination $app
Copy-Item -LiteralPath (Join-Path $root 'build_obj\security-tests.exe') -Destination $target
Copy-Item -LiteralPath $target -Destination $control
Set-Content -LiteralPath $ini -Encoding ASCII -Value @('[Targets]', "keywords=$key")
if ((Get-Content -LiteralPath $ini -Raw).Trim() -ne "[Targets]`r`nkeywords=$key") {
    throw 'Unexpected target configuration'
}
$bystander = Start-Process -FilePath $control -ArgumentList '--fixture' -WindowStyle Hidden -PassThru
foreach ($switch in @('-auto', '/auto')) {
    $child = Start-Process -FilePath $target -ArgumentList '--fixture' -WindowStyle Hidden -PassThru
    Start-Sleep -Milliseconds 250
    if ($child.HasExited) { throw 'Fixture exited early' }
    $run = Start-Process -FilePath $app -ArgumentList $switch -WindowStyle Hidden -PassThru
    if (!$run.WaitForExit(5000) -or $run.ExitCode -ne 0) { throw "Application failed for $switch" }
    if (!$child.WaitForExit(1000) -or $child.ExitCode -ne 1 -or $bystander.HasExited) {
        throw "Unexpected process selection for $switch"
    }
    Write-Output "PASS $switch selected the disposable target and left the control running"
}
if (!$bystander.WaitForExit(16000) -or $bystander.ExitCode -ne 0) { throw 'Control failed' }
Remove-Item -LiteralPath $target,$control,$ini,$app
Remove-Item -LiteralPath $directory
