param([ValidateSet('Both','Windows','Android','AdFree','AdTest','MonetizationTest','Verification','Production')] [string] $Target = 'Both', [string] $AndroidSdkRoot, [switch] $PublisherSigning, [switch] $EnableLive, [switch] $EnableProductionCheckout, [switch] $EnableLicenseCheckout, [switch] $LicenseRehearsal, [string] $GradleHome, [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]*$')] [string] $OutputLabel = '1.0.0-build14')
. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'python.ps1')
. (Join-Path $PSScriptRoot 'private_editor.ps1')
. (Join-Path $PSScriptRoot 'admob/sdk.ps1')
if ($EnableLicenseCheckout -and $Target -notin @('AdTest','MonetizationTest')) { throw 'License checkout requires a dedicated monetization test build.' }
$publishing = $PublisherSigning -or $EnableLive -or $EnableProductionCheckout
if ($publishing -and -not $env:VOLLEYWAKE_PUBLISHER_CONFIG) { throw "Use tools/Build-Release.ps1 with the publisher configuration." }
if ($publishing -and $Target -ne 'Production') { throw 'Publisher options require -Target Production.' }
if ($LicenseRehearsal -and ($EnableLicenseCheckout -or $Target -ne 'MonetizationTest')) { throw 'License rehearsal requires the separate MonetizationTest target.' }
$qa = Get-BuildDirectory "release/$OutputLabel/qa"
Invoke-ProjectImport
if ($Target -in @('Both','Windows')) {
    $exe = Join-Path (Get-BuildDirectory "release/$OutputLabel/windows") 'VOLLEYWAKE.exe'
    Invoke-Godot -EngineArgs @('--headless','--export-release','Windows Desktop',$exe)
    $runLog = Join-Path $qa 'windows-runtime.log'
    $probeData = Join-Path $qa 'windows-smoke-profile'
    $null = New-Item -ItemType Directory -Path $probeData -Force
    $originalAppData = $env:APPDATA
    try {
        $env:APPDATA = $probeData
        $process = Start-Process -FilePath $exe -ArgumentList @('--rendering-method','gl_compatibility','--quit-after','120','--log-file',('"' + $runLog + '"')) -WindowStyle Hidden -PassThru -Wait
    } finally {
        $env:APPDATA = $originalAppData
    }
    if ($process.ExitCode -ne 0 -or (Select-String -LiteralPath $runLog -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $runLog -Pattern 'OpenGL')) { throw "Windows startup failed. See $runLog" }
    Write-Output $exe
}
if ($Target -eq 'Windows') { return }
$sdk = if ($AndroidSdkRoot) { (Resolve-Path -LiteralPath $AndroidSdkRoot).Path } else { Get-ProjectAndroidSdk }
$bt = Join-Path $sdk 'build-tools/36.0.0'
$editor = Get-AndroidExportEditor $sdk
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$env:GRADLE_USER_HOME = if ($GradleHome) { (Resolve-Path -LiteralPath $GradleHome).Path } else { Get-BuildDirectory 'phase-6/gradle-cache' }
$variants = switch ($Target) {
    'AdFree' { 'adfree' }
    'AdTest' { 'adtest' }
    'MonetizationTest' { 'adtest' }
    'Verification' { 'verification' }
    'Production' { 'production' }
    default { 'adfree'; 'adtest'; 'verification'; 'production' }
}
$signNames = @('GODOT_ANDROID_KEYSTORE_RELEASE_PATH','GODOT_ANDROID_KEYSTORE_RELEASE_USER','GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')
$tempKey = $null
$previous = @{}
foreach ($name in $signNames) { $previous[$name] = [Environment]::GetEnvironmentVariable($name) }
try {
    if ($publishing) {
        foreach ($name in $signNames) { if (-not $previous[$name]) { throw "Publisher signing setting missing: $name" } }
    } elseif ('verification' -in $variants -or 'production' -in $variants) {
        $tempKey = Join-Path ([IO.Path]::GetTempPath()) ('gerigonder-local-' + [guid]::NewGuid() + '.p12')
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $tempKey
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'local-verification'
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [guid]::NewGuid().ToString('N')
        & keytool -genkeypair -keystore $tempKey -storetype PKCS12 -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -alias local-verification -keyalg RSA -keysize 2048 -validity 7 -dname 'CN=GeriGonder Local Verification'
        if ($LASTEXITCODE) { throw 'Local key generation failed.' }
    }
    foreach ($variant in $variants) {
        $gate = @('--variant',$variant)
        if ($EnableLive) { $gate += '--enable-live' }
        Invoke-ProjectPython (@("$PSScriptRoot/admob/config_gate.py") + $gate)
        if ($EnableProductionCheckout) { $gate += '--production-checkout' }
        if ($EnableLicenseCheckout) { $gate += '--license-checkout' }
        if ($LicenseRehearsal) { $gate += '--license-rehearsal' }
        if ($variant -ne 'adfree') {
            $prepareArgs = @("$PSScriptRoot/admob/prepare.py") + $gate
            if ($EnableLicenseCheckout -or $EnableProductionCheckout) {
                Invoke-ProjectPython -Modules @('cryptography') -PythonArgs $prepareArgs
            } else {
                Invoke-ProjectPython -PythonArgs $prepareArgs
            }
        }
        $jobs = switch ($variant) {
            'adfree' { ,@('Android','research-debug.apk','--export-debug') }
            'adtest' {
                if ($LicenseRehearsal) { ,@('Android License Test','license-rehearsal.apk','--export-debug') }
                elseif ($EnableLicenseCheckout) { ,@('Android License Test','license-test.apk','--export-debug') }
                else { ,@('Android Monetization Test','monetization-test.apk','--export-debug') }
            }
            'verification' {
                ,@('Android Release Verification','verification-release.apk','--export-release')
                ,@('Android Verification Bundle','verification-release.aab','--export-release')
            }
            'production' {
                $suffix = if ($publishing) { 'production-publisher.aab' } else { 'production-local.aab' }
                ,@('Android Production',$suffix,'--export-release')
            }
        }
        if ($jobs[0] -is [string]) { $jobs = ,$jobs }
        foreach ($job in $jobs) {
            $file = Join-Path (Get-BuildDirectory "release/$OutputLabel/android") ('VOLLEYWAKE-' + $job[1])
            $log = Join-Path $qa ($job[1] + '-export.log')
            $savedPreference = $ErrorActionPreference
            try {
                $ErrorActionPreference = 'Continue'
                $lines = & $editor --path $ProjectRoot --headless $job[2] $job[0] $file 2>&1
                $code = $LASTEXITCODE
            } finally { $ErrorActionPreference = $savedPreference }
            $lines | ForEach-Object {
                $line = $_.ToString() -replace '(?i)(apksigner\.bat.*?\bsign\b).*', '$1 [arguments omitted]'
                if ($env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD) { $line = $line.Replace($env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD,'[omitted]') }
                $line
            } | Set-Content -Encoding UTF8 -LiteralPath $log
            if ($code -ne 0 -or (Select-String -LiteralPath $log -Pattern '^ERROR:|SCRIPT ERROR|BUILD FAILED')) { throw "Export failed. See $log" }
            if ($file.EndsWith('.apk')) {
                $inspect = @("$PSScriptRoot/admob/inspect_apk.py",$file,$bt,$variant,$qa)
                if ($EnableLicenseCheckout) { $inspect += '--license-checkout' }
                Invoke-ProjectPython $inspect
            }
            if ($file.EndsWith('.aab')) { Invoke-ProjectPython @("$PSScriptRoot/billing/canonical_bundle.py",$file) }
            Write-Output $file
        }
    }
} finally {
    if ($tempKey -and (Test-Path -LiteralPath $tempKey)) { Remove-Item -LiteralPath $tempKey }
    foreach ($name in $signNames) { [Environment]::SetEnvironmentVariable($name,$previous[$name],'Process') }
}
