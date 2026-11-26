function Get-ProjectAndroidSdk {
    $sdk = Get-BuildDirectory 'phase-6/android-sdk'
    $localSdk = Join-Path $env:LOCALAPPDATA 'Android/Sdk'
    $known = Join-Path $ProjectRoot 'build/phase-3/android-sdk'
    foreach ($item in @('build-tools/36.0.0','platform-tools','platforms/android-36','ndk/28.2.13676358')) {
        $source = Join-Path $known $item
        if (-not (Test-Path -LiteralPath $source)) { $source = Join-Path $localSdk $item }
        $dst = Join-Path $sdk $item
        $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst)
        if (-not (Test-Path -LiteralPath $dst)) {
            if (-not (Test-Path -LiteralPath $source -PathType Container)) { throw "Missing $item. Install the package into a project SDK or supply -AndroidSdkRoot. See docs/ADMOB_SETUP.md." }
            $null = New-Item -ItemType Junction -Path $dst -Target $source
        }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $sdk 'licenses'))) {
        $licenses = Join-Path $known 'licenses'
        if (-not (Test-Path -LiteralPath $licenses)) { $licenses = Join-Path $localSdk 'licenses' }
        if (Test-Path -LiteralPath $licenses) { Copy-Item -LiteralPath $licenses -Destination (Join-Path $sdk 'licenses') -Recurse }
    }
    return $sdk
}
