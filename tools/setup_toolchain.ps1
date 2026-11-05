# TADBIRI - Installation locale de la toolchain (Flutter / JDK / Git / Android SDK)
#
# Prerequis : archives presentes dans .toolchain/downloads (voir tools/download_toolchain.py).
# A executer :  pwsh -NoProfile -File .\tools\setup_toolchain.ps1
#
# Le script est idempotent : il ne re-extrait pas ce qui est deja en place.

$ErrorActionPreference = 'Stop'

$Root = Split-Path -Parent $PSScriptRoot
$tc = Join-Path $Root '.toolchain'
$dl = Join-Path $tc 'downloads'

function Write-Step($msg) { Write-Host "`n=== $msg ===" -ForegroundColor Cyan }
function Write-Ok($msg) { Write-Host "  OK  $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "  WARN $msg" -ForegroundColor Yellow }

function Expand-Zip([string]$zip, [string]$dest, [string]$stripPrefix = '') {
    # Extraction via bsdtar (livre avec Windows 10/11), plus rapide qu'Expand-Archive.
    if (-not (Test-Path $zip)) { throw "Archive introuvable : $zip" }
    New-Item -ItemType Directory -Path $dest -Force | Out-Null

    if ($stripPrefix -eq '') {
        & tar -xf $zip -C $dest
        if ($LASTEXITCODE -ne 0) { throw "Extraction echouee : $zip" }
        return
    }

    $tmp = Join-Path $env:TEMP ("tadbiri-x-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        & tar -xf $zip -C $tmp
        if ($LASTEXITCODE -ne 0) { throw "Extraction echouee : $zip" }
        $src = Join-Path $tmp $stripPrefix
        if (-not (Test-Path $src)) { throw "Dossier '$stripPrefix' absent de $zip" }
        Copy-Item -Path (Join-Path $src '*') -Destination $dest -Recurse -Force
    }
    finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Step '1/5 Flutter SDK'
$flutterDir = Join-Path $tc 'flutter'
if (Test-Path (Join-Path $flutterDir 'bin\flutter.bat')) {
    Write-Ok 'Flutter deja extrait'
}
else {
    $zip = Join-Path $dl 'flutter_windows_3.47.9-stable.zip'
    Write-Host "  extraction de $zip ..."
    Expand-Zip $zip $tc
    if (-not (Test-Path (Join-Path $flutterDir 'bin\flutter.bat'))) { throw 'Extraction Flutter invalide' }
    Write-Ok 'Flutter extrait'
}

Write-Step '2/5 JDK'
$jdkDir = Join-Path $tc 'jdk'
if (Test-Path (Join-Path $jdkDir 'bin\java.exe')) {
    Write-Ok 'JDK deja extrait'
}
else {
    $zip = Join-Path $dl 'jdk21.zip'
    $tmp = Join-Path $env:TEMP ("tadbiri-jdk-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        & tar -xf $zip -C $tmp
        if ($LASTEXITCODE -ne 0) { throw 'Extraction JDK echouee' }
        $inner = Get-ChildItem $tmp -Directory | Select-Object -First 1
        if (-not $inner) { throw 'Contenu JDK inattendu' }
        Move-Item -Path $inner.FullName -Destination $jdkDir -Force
        Write-Ok "JDK extrait ($($inner.Name))"
    }
    finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Step '3/5 Git (MinGit)'
$gitDir = Join-Path $tc 'git'
if (Test-Path (Join-Path $gitDir 'cmd\git.exe')) {
    Write-Ok 'Git deja extrait'
}
else {
    $zip = Join-Path $dl 'mingit.zip'
    if (Test-Path $zip) {
        Expand-Zip $zip $gitDir
        Write-Ok 'MinGit extrait'
    }
    else {
        Write-Warn 'mingit.zip absent : Git ne sera pas disponible'
    }
}

Write-Step '4/5 Android SDK (cmdline-tools)'
$sdk = Join-Path $tc 'android-sdk'
$cmdline = Join-Path $sdk 'cmdline-tools\latest'
if (Test-Path (Join-Path $cmdline 'bin\sdkmanager.bat')) {
    Write-Ok 'cmdline-tools deja extraits'
}
else {
    $zip = Join-Path $dl 'commandlinetools-win.zip'
    New-Item -ItemType Directory -Path (Join-Path $sdk 'cmdline-tools') -Force | Out-Null
    Expand-Zip $zip (Join-Path $sdk 'cmdline-tools') 'cmdline-tools'
    if (-not (Test-Path (Join-Path $cmdline 'bin\sdkmanager.bat'))) { throw 'cmdline-tools: structure inattendue' }
    Write-Ok 'cmdline-tools extraits'
}

Write-Step '5/5 Verification'
. (Join-Path $PSScriptRoot 'env.ps1')
Write-Host ''
& flutter --version
Write-Host ''
& git --version
Write-Host ''
& java -version 2>&1
Write-Host "`nTermine. Ouvre un nouveau terminal et fais :  . .\tools\env.ps1" -ForegroundColor Green
