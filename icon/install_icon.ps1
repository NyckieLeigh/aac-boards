$ErrorActionPreference = "Stop"
$base = "https://raw.githubusercontent.com/NyckieLeigh/aac-boards/main/icon"
$res = "D:\projects\autism_communication_app\android\app\src\main\res"
$utf8 = New-Object System.Text.UTF8Encoding $false

function Get-Icon([string]$name, [string]$dest) {
  $dir = Split-Path $dest
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  Invoke-WebRequest "$base/$name" -OutFile $dest
  Unblock-File $dest
  Write-Output "saved $dest"
}

$legacy = @{
  "mipmap-mdpi" = 48
  "mipmap-hdpi" = 72
  "mipmap-xhdpi" = 96
  "mipmap-xxhdpi" = 144
  "mipmap-xxxhdpi" = 192
}
foreach ($folder in $legacy.Keys) {
  $dest = Join-Path $res "$folder\ic_launcher.png"
  Get-Icon "legacy_$($legacy[$folder]).png" $dest
  Copy-Item $dest (Join-Path $res "$folder\ic_launcher_round.png") -Force
}

$foreground = @{
  "drawable-mdpi" = 108
  "drawable-hdpi" = 162
  "drawable-xhdpi" = 216
  "drawable-xxhdpi" = 324
  "drawable-xxxhdpi" = 432
}
foreach ($folder in $foreground.Keys) {
  Get-Icon "fg_$($foreground[$folder]).png" (Join-Path $res "$folder\ny_icon_foreground.png")
}

Get-Icon "bg.png" (Join-Path $res "drawable-nodpi\ny_icon_background.png")

$xml = @"
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ny_icon_background"/>
    <foreground android:drawable="@drawable/ny_icon_foreground"/>
</adaptive-icon>
"@
$anydpi = Join-Path $res "mipmap-anydpi-v26"
New-Item -ItemType Directory -Force -Path $anydpi | Out-Null
[System.IO.File]::WriteAllText((Join-Path $anydpi "ic_launcher.xml"), $xml.Trim(), $utf8)
[System.IO.File]::WriteAllText((Join-Path $anydpi "ic_launcher_round.xml"), $xml.Trim(), $utf8)

$vector = Join-Path $res "drawable\ic_launcher_foreground.xml"
if (Test-Path $vector) {
  Remove-Item $vector -Force
  Write-Output "removed old Flutter icon"
}

Write-Output "DONE. The new icon is installed in the project."
