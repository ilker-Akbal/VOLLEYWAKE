[CmdletBinding(DefaultParameterSetName='Publisher')]
param(
    [Parameter(Mandatory,ParameterSetName='Publisher')][string] $Config,
    [Parameter(Mandatory,ParameterSetName='Local')][switch] $LocalVerification,
    [Parameter(ParameterSetName='Publisher')][SecureString] $KeystorePassword,
    [string] $AndroidSdkRoot
)
. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'python.ps1')
. (Join-Path $PSScriptRoot 'admob/sdk.ps1')
$sdk = if ($AndroidSdkRoot) { (Resolve-Path -LiteralPath $AndroidSdkRoot).Path } elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT } else { Get-ProjectAndroidSdk }
$qa = Get-BuildDirectory 'release/1.0.0-build14/qa/bundles'
$dest = Get-BuildDirectory 'release/1.0.0-build14/android'
$verify = @("$PSScriptRoot/admob/verify_bundles.py",'--qa',$qa,'--build-tools',(Join-Path $sdk 'build-tools/36.0.0'))
if ($LocalVerification) {
    & "$PSScriptRoot/Export.ps1" -Target Production -AndroidSdkRoot $sdk
    $local = Join-Path $dest 'VOLLEYWAKE-production-local.aab'
    Invoke-ProjectPython ($verify + @('--bundle',$local))
    Write-Output $local
    return
}
$inputFile = (Resolve-Path -LiteralPath $Config).Path
$settings = Get-Content -Raw -Encoding UTF8 -LiteralPath $inputFile | ConvertFrom-Json
$work = Join-Path ([IO.Path]::GetTempPath()) ('volleywake-publisher-' + [Guid]::NewGuid().ToString('N'))
$names = @('VOLLEY_FIREBASE_ANDROID_CONFIG','VOLLEY_CLOUD_TRANSACTIONS','VOLLEYWAKE_PUBLISHER_CONFIG','VOLLEYWAKE_PLAY_PUBLIC_KEY','VOLLEYWAKE_PRODUCTION_CHECKOUT_CONFIRMED','GERIGONDER_AD_CONFIG','GODOT_ANDROID_KEYSTORE_RELEASE_PATH','GODOT_ANDROID_KEYSTORE_RELEASE_USER','GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD','VOLLEYWAKE_VENDOR_CACHE')
$previous = @{}
foreach ($name in $names) { $previous[$name] = [Environment]::GetEnvironmentVariable($name) }
try {
    Invoke-ProjectPython -Modules @('cryptography') -PythonArgs @("$PSScriptRoot/release/publisher_config.py",'stage',$inputFile,$work)
    $inputData = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $work 'inputs.json') | ConvertFrom-Json
    $env:VOLLEYWAKE_PUBLISHER_CONFIG = $inputFile
    if ($settings.firebase_config) {
        $firebaseFile = [string]$settings.firebase_config
        if (-not [IO.Path]::IsPathRooted($firebaseFile)) { $firebaseFile = Join-Path (Split-Path -Parent $inputFile) $firebaseFile }
        $env:VOLLEY_FIREBASE_ANDROID_CONFIG = (Resolve-Path -LiteralPath $firebaseFile).Path
    }
    $env:VOLLEY_CLOUD_TRANSACTIONS = if ($settings.cloud_transactions -eq $true) { '1' } else { '0' }
    $env:VOLLEYWAKE_PLAY_PUBLIC_KEY = ($settings.play_public_key -replace '\s','')
    $env:VOLLEYWAKE_PRODUCTION_CHECKOUT_CONFIRMED = if ($settings.enable_billing) { '1' } else { '0' }
    $env:GERIGONDER_AD_CONFIG = Join-Path $work 'ads.json'
    $env:VOLLEYWAKE_VENDOR_CACHE = Join-Path $ProjectRoot 'build/phase-6/vendor'
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $inputData.keystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $settings.alias
    if (-not $KeystorePassword) { $KeystorePassword = Read-Host 'Upload keystore password' -AsSecureString }
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($KeystorePassword)
    try { $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
    $source = Join-Path $work 'source'
    $gradle = Get-BuildDirectory 'phase-6/gradle-cache'
    & (Join-Path $source 'tools/Export.ps1') -Target Production -PublisherSigning -EnableLive:([bool]$settings.enable_ads) -EnableProductionCheckout:([bool]$settings.enable_billing) -GradleHome $gradle -AndroidSdkRoot $sdk
    $bundle = Join-Path $source 'build/release/1.0.0-build14/android/VOLLEYWAKE-production-publisher.aab'
    $argsVerify = $verify + @('--bundle',$bundle)
    if ($settings.enable_ads) { $argsVerify += '--live' }
    if ($settings.enable_billing) { $argsVerify += '--checkout' }
    Invoke-ProjectPython $argsVerify
    Invoke-ProjectPython -Modules @('cryptography') -PythonArgs @("$PSScriptRoot/release/publisher_config.py",'signer',$bundle,$inputData.keystore,$settings.alias)
    $output = Join-Path $dest 'VOLLEYWAKE.aab'
    $candidate = Join-Path $dest ([Guid]::NewGuid().ToString('N') + '.aab')
    [IO.File]::Copy($bundle,$candidate)
    if ([IO.File]::Exists($output)) { [IO.File]::Replace($candidate,$output,$null) } else { [IO.File]::Move($candidate,$output) }
    Write-Output ("Source " + $inputData.commit)
    Get-FileHash -Algorithm SHA256 -LiteralPath $output
} finally {
    foreach ($name in $names) { [Environment]::SetEnvironmentVariable($name,$previous[$name],'Process') }
    if (Test-Path -LiteralPath $work) {
        $actual = (Resolve-Path -LiteralPath $work).Path
        $parent = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
        if ([IO.Path]::GetDirectoryName($actual) -eq $parent -and [IO.Path]::GetFileName($actual) -match '^volleywake-publisher-[a-f0-9]{32}$') {
            Remove-Item -LiteralPath $actual -Recurse -Force
        }
    }
}
