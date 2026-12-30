$dest = "D:\projects\autism_communication_app\assets\symbols"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$b = @"
PLACEHOLDER_SKIP
"@
[IO.File]::WriteAllBytes((Join-Path $dest "chicken.jpg"), [Convert]::FromBase64String(($b -replace "\s","")))
Write-Output "saved chicken.jpg"
