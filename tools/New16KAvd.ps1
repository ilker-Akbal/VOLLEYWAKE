param([int] $Port = 5586, [switch] $Start, [switch] $FourKiB, [switch] $SplitQA)
. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'admob/sdk.ps1')
$sdk = Get-ProjectAndroidSdk
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$env:ANDROID_AVD_HOME = Get-BuildDirectory 'phase-6/avds'
$name = if ($SplitQA) { 'GeriGonder_P6_splits' } elseif ($FourKiB) { 'GeriGonder_P6_4k' } else { 'GeriGonder_P6_16k' }
$avd = Join-Path $env:ANDROID_AVD_HOME ($name + '.avd')
$image = 'system-images/android-36/google_apis_ps16k/x86_64'
if ($FourKiB) {
    $image = 'system-images/android-36/google_apis_playstore/x86_64'
    $from = Join-Path (Join-Path $env:LOCALAPPDATA 'Android/Sdk') $image
    $dest = Join-Path $sdk $image
    if (-not (Test-Path -LiteralPath $dest) -and (Test-Path -LiteralPath $from)) {
        $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest)
        $null = New-Item -ItemType Junction -Path $dest -Target $from
    }
}
if (-not (Test-Path -LiteralPath (Join-Path $sdk ($image + '/system.img')))) { throw "Install $image in $sdk first." }
if (-not (Test-Path -LiteralPath $avd)) {
    $null = New-Item -ItemType Directory -Path $avd
    @('avd.ini.encoding=UTF-8',"path=$avd",'target=android-36') | Set-Content -Encoding ASCII -LiteralPath (Join-Path $env:ANDROID_AVD_HOME ($name+'.ini'))
    @("AvdId=$name","avd.ini.displayname=$name",'abi.type=x86_64','hw.cpu.arch=x86_64','hw.cpu.ncore=4',
      'hw.lcd.width=1080','hw.lcd.height=2400','hw.lcd.density=320','hw.ramSize=3072','hw.gpu.enabled=yes',
      'hw.gpu.mode=host','hw.keyboard=yes','hw.dPad=no','hw.mainKeys=no','disk.dataPartition.size=6G',
      "image.sysdir.1=$image/",'PlayStore.enabled=false','tag.id=google_apis','tag.display=Google APIs') |
        Set-Content -Encoding ASCII -LiteralPath (Join-Path $avd 'config.ini')
}
if ($Start) {
    $adb = Join-Path $sdk 'platform-tools/adb.exe'
    if ((& $adb devices) -match "emulator-$Port\s") { throw "Port $Port already in use." }
    $qa = Get-BuildDirectory 'phase-6/qa'
    $null = Start-Process -FilePath (Join-Path $sdk 'emulator/emulator.exe') -ArgumentList @('-avd',$name,'-port',$Port,'-no-window','-no-snapshot','-no-audio','-no-boot-anim','-gpu','host') -RedirectStandardOutput (Join-Path $qa ($name+'-boot.log')) -RedirectStandardError (Join-Path $qa ($name+'-engine.log')) -WindowStyle Hidden -PassThru
}
Write-Output $avd
