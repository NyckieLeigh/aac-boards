$dest = "D:\projects\autism_communication_app\assets\symbols"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$b = @"
PLACEHOLDER_CHEEKS
"@
[IO.File]::WriteAllBytes((Join-Path $dest "bp_cheeks.jpg"), [Convert]::FromBase64String(($b -replace "\s","")))
Write-Output "saved bp_cheeks.jpg"
