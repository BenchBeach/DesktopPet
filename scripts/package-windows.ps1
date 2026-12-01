# Run with Windows PowerShell on Windows 10/11 x64.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$dist = Join-Path $root 'dist'
$stage = Join-Path ([IO.Path]::GetTempPath()) ('mycat-' + [guid]::NewGuid())
New-Item -ItemType Directory -Force -Path $stage, $dist | Out-Null
Push-Location (Join-Path $root 'Windows')
try {
    $exe = Join-Path $stage 'MyCat.exe'
    $references = @('System.dll', 'System.Xml.dll', 'System.Drawing.dll', 'System.Windows.Forms.dll',
        'WPF\WindowsBase.dll', 'WPF\PresentationCore.dll', 'WPF\PresentationFramework.dll', 'System.Xaml.dll')
    $options = $references | ForEach-Object { '/reference:' + (Join-Path $framework $_) }
    & "$framework\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /utf8output /codepage:65001 `
        "/out:$exe" /win32manifest:MyCat.manifest /win32icon:Art/MyCat.ico `
        /resource:Art/Sprites.png,Sprites.png /resource:Art/Sprites.txt,Sprites.txt `
        @options AssemblyInfo.cs Scene.cs MyCat.cs
    if ($LASTEXITCODE -ne 0) { throw 'MyCat compilation failed' }
    $version = [Diagnostics.FileVersionInfo]::GetVersionInfo($exe)
    $zip = Join-Path $dist ("MyCat-v{0}.{1}.{2}-windows-x64.zip" -f $version.FileMajorPart, $version.FileMinorPart, $version.FileBuildPart)
    $tempZip = Join-Path $stage 'release.zip'
    Compress-Archive -LiteralPath $exe -DestinationPath $tempZip
    $verify = Join-Path $stage 'extracted'
    Expand-Archive -LiteralPath $tempZip -DestinationPath $verify
    $smoke = Start-Process -FilePath (Join-Path $verify 'MyCat.exe') -ArgumentList '--smoke-test' -PassThru -RedirectStandardError (Join-Path $stage 'errors.txt')
    if (-not $smoke.WaitForExit(90000)) { $smoke.Kill(); throw 'Windows smoke test timed out' }
    if ($smoke.ExitCode -ne 0) { throw ("Windows smoke test failed: " + (Get-Content (Join-Path $stage 'errors.txt') -Raw)) }
    Move-Item -Force $tempZip $zip
    Get-FileHash $zip -Algorithm SHA256
} finally {
    Pop-Location
    Remove-Item -Recurse -Force $stage
}
