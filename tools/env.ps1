# TADBIRI - Environnement de developpement local
# A dot-sourcer dans chaque terminal de travail :  . .\tools\env.ps1
#
# La toolchain vit dans .toolchain/ (ignoree par Git) : aucune installation systeme,
# aucune permission administrateur, desinstallation = supprimer le dossier.

$ErrorActionPreference = 'Stop'

$script:Root = Split-Path -Parent $PSScriptRoot
$toolchain = Join-Path $script:Root '.toolchain'

$env:FLUTTER_ROOT = Join-Path $toolchain 'flutter'
$env:JAVA_HOME = Join-Path $toolchain 'jdk'
$env:ANDROID_SDK_ROOT = Join-Path $toolchain 'android-sdk'
$env:ANDROID_HOME = $env:ANDROID_SDK_ROOT
$env:ANDROID_USER_HOME = Join-Path $toolchain 'android-home'
$env:PUB_CACHE = Join-Path $toolchain 'pub-cache'
$env:GRADLE_USER_HOME = Join-Path $toolchain 'gradle'

# Temp isolé : sans cela, pub/dart echouent sur "Creation of temporary directory failed"
$env:TMP = Join-Path $toolchain 'tmp'
$env:TEMP = $env:TMP

# Isole les fichiers de configuration utilisateur dans le dossier projet
$env:APPDATA = Join-Path $toolchain 'appdata'
$env:LOCALAPPDATA = Join-Path $toolchain 'localappdata'
$env:HOME = Join-Path $toolchain 'home'

foreach ($dir in @($env:ANDROID_USER_HOME, $env:PUB_CACHE, $env:GRADLE_USER_HOME, $env:APPDATA, $env:LOCALAPPDATA, $env:HOME, $env:TMP)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
}

$paths = @(
    (Join-Path $env:FLUTTER_ROOT 'bin'),
    (Join-Path $env:JAVA_HOME 'bin'),
    (Join-Path $toolchain 'git\cmd'),
    (Join-Path $env:ANDROID_SDK_ROOT 'cmdline-tools\latest\bin'),
    (Join-Path $env:ANDROID_SDK_ROOT 'platform-tools')
)

$current = $env:PATH -split ';'
foreach ($p in $paths) {
    if ((Test-Path $p) -and ($current -notcontains $p)) {
        $env:PATH = "$p;$env:PATH"
    }
}

Write-Host "TADBIRI dev env" -ForegroundColor Cyan
Write-Host "  Flutter      : $env:FLUTTER_ROOT"
Write-Host "  Dart         : (fourni par Flutter)"
Write-Host "  JDK          : $env:JAVA_HOME"
Write-Host "  Android SDK  : $env:ANDROID_SDK_ROOT"
Write-Host "  Pub cache    : $env:PUB_CACHE"
Write-Host "  Gradle home  : $env:GRADLE_USER_HOME"
