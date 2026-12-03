[CmdletBinding()]
param(
    [ValidateSet('Debug', 'Release')]
    [string]$Variant = 'Release',
    [ValidateSet('arm64-v8a', 'armeabi-v7a', 'x86', 'x86_64', 'all')]
    [string]$Abi = 'arm64-v8a',
    [string]$JavaHome = 'E:\tools\jdk-17',
    [string]$AndroidSdk = 'E:\tools\android-sdk',
    [string]$GradleHome = 'E:\tools\gradle-home',
    [switch]$InstallDependencies,
    [switch]$InstallSdk
)

$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$SdkPackages = @(
    'platforms;android-37.0',
    'build-tools;36.0.0',
    'build-tools;37.0.0',
    'ndk;27.1.12297006',
    'cmake;3.31.6'
)

function Invoke-Checked {
    param([scriptblock]$Command, [string]$Description)
    & $Command
    if ($LASTEXITCODE -ne 0) {
        throw "$Description failed (exit $LASTEXITCODE)."
    }
}

$env:JAVA_HOME = $JavaHome
$env:ANDROID_HOME = $AndroidSdk
$env:ANDROID_SDK_ROOT = $AndroidSdk
$env:GRADLE_USER_HOME = $GradleHome

if (!(Test-Path (Join-Path $JavaHome 'bin/java.exe'))) {
    throw "JDK not found at $JavaHome."
}
$NodeVersion = & node -p 'process.versions.node'
if ($LASTEXITCODE -ne 0 -or [version]$NodeVersion -lt [version]'22.22.1') {
    throw 'Node.js 22.22.1 or later is required.'
}

Push-Location $Repo
try {
    if ($InstallSdk) {
        $SdkManager = Join-Path $AndroidSdk 'cmdline-tools/latest/bin/sdkmanager.bat'
        if (!(Test-Path $SdkManager)) {
            throw "Android command-line tools not found at $SdkManager."
        }
        Invoke-Checked { & $SdkManager "--sdk_root=$AndroidSdk" @SdkPackages } 'Android SDK installation'
    }
    $Tools = @(
        'platforms/android-37.0/android.jar',
        'build-tools/36.0.0/aapt2.exe',
        'build-tools/37.0.0/aapt2.exe',
        'ndk/27.1.12297006/source.properties',
        'cmake/3.31.6/bin/ninja.exe'
    )
    $Missing = @($Tools | Where-Object { !(Test-Path (Join-Path $AndroidSdk $_)) })
    if ($Missing.Count -gt 0) {
        throw "Missing Android SDK files under ${AndroidSdk}: $($Missing -join ', '). Run with -InstallSdk."
    }
    if ($InstallDependencies) {
        Invoke-Checked { git submodule update --init --recursive } 'Git submodule initialization'
        Invoke-Checked { npm ci --no-audit --no-fund } 'npm ci'
    }
    if (!(Test-Path 'node_modules/react-native/package.json') -or
        !(Test-Path 'cpp/taglib-engine/third_party/taglib/3rdparty/utfcpp/source/utf8.h')) {
        throw 'JavaScript or TagLib dependencies are missing. Run with -InstallDependencies.'
    }
    if ($Variant -eq 'Release' -and !(Test-Path 'android/keystore.properties')) {
        throw 'Release requires android/keystore.properties with the existing Songjian signing key.'
    }

    $Architecture = if ($Abi -eq 'all') { 'armeabi-v7a,arm64-v8a,x86,x86_64' } else { $Abi }
    Push-Location (Join-Path $Repo 'android')
    try {
        Invoke-Checked {
            & .\gradlew.bat ":app:assemble$Variant" "-PreactNativeArchitectures=$Architecture" --no-daemon --console=plain
        } "Gradle $Variant build"
        Get-ChildItem "app/build/outputs/apk/$($Variant.ToLowerInvariant())" -Filter '*.apk' |
            Select-Object -ExpandProperty FullName
    } finally {
        Pop-Location
    }
} finally {
    Pop-Location
}
