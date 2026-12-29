Add-Type -AssemblyName System.Drawing
$dir = "D:\projects\autism_communication_app\assets\symbols"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$S = 256
$ink = [System.Drawing.Color]::FromArgb(44,62,80)
$skin = [System.Drawing.Color]::FromArgb(255,205,160)
$hair = [System.Drawing.Color]::FromArgb(90,56,36)
$shirt = [System.Drawing.Color]::FromArgb(66,165,245)
$pants = [System.Drawing.Color]::FromArgb(255,183,77)
$red = [System.Drawing.Color]::FromArgb(229,57,53)
$white = [System.Drawing.Color]::White

function New-BoardImage {
  $bmp = New-Object System.Drawing.Bitmap $S, $S
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = "AntiAlias"
  $g.Clear($white)
  return @{ bmp = $bmp; g = $g }
}
function Brush([System.Drawing.Color]$c) { New-Object System.Drawing.SolidBrush $c }
function Pen([System.Drawing.Color]$c, [int]$w) { New-Object System.Drawing.Pen -ArgumentList $c, $w }
function X([double]$v) { return [int]($v / 100.0 * $S) }
function Box([double]$x,[double]$y,[double]$w,[double]$h) {
  New-Object System.Drawing.Rectangle (X $x),(X $y),(X $w),(X $h)
}
function Fill-El($g,$x,$y,$w,$h,$c) {
  $b = Brush $c; $p = Pen $ink 6
  $g.FillEllipse($b,(Box $x $y $w $h)); $g.DrawEllipse($p,(Box $x $y $w $h))
  $b.Dispose(); $p.Dispose()
}
function Fill-Rr($g,$x,$y,$w,$h,$c) {
  $b = Brush $c; $p = Pen $ink 6
  $r = Box $x $y $w $h
  $g.FillRectangle($b,$r); $g.DrawRectangle($p,$r)
  $b.Dispose(); $p.Dispose()
}
function Save-Img($pack, $name) {
  $path = Join-Path $dir ($name + ".jpg")
  $pack.bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Jpeg)
  $pack.g.Dispose(); $pack.bmp.Dispose()
}
function Color-Part($part, $name, $base) { if ($part -eq $name) { $red } else { $base } }

function Draw-Person([string]$part, [bool]$back) {
  $pack = New-BoardImage
  $g = $pack.g
  Fill-Rr $g 34 69 14 23 (Color-Part $part "leg" $pants)
  Fill-Rr $g 52 69 14 23 (Color-Part $part "leg" $pants)
  Fill-El $g 29 84 20 11 (Color-Part $part "foot" $skin)
  Fill-El $g 51 84 20 11 (Color-Part $part "foot" $skin)
  $torso = Color-Part $part "chest" $shirt
  if ($back -and $part -eq "back") { $torso = $red }
  Fill-Rr $g 30 40 40 32 $torso
  if ($part -eq "tummy" -and -not $back) { Fill-El $g 39 55 22 14 $red }
  if ($back -and $part -eq "booty") { Fill-El $g 35 61 14 12 $red; Fill-El $g 51 61 14 12 $red }
  Fill-Rr $g 44 34 12 8 (Color-Part $part "neck" $skin)
  Fill-Rr $g 9 44 24 14 (Color-Part $part "arm" $skin)
  Fill-Rr $g 67 44 24 14 (Color-Part $part "arm" $skin)
  Fill-El $g 4 42 14 18 (Color-Part $part "hand" $skin)
  Fill-El $g 82 42 14 18 (Color-Part $part "hand" $skin)
  if ($part -eq "shoulders") { Fill-El $g 27 39 12 12 $red; Fill-El $g 61 39 12 12 $red }
  if ($part -eq "elbow") { Fill-El $g 24 44 10 12 $red; Fill-El $g 66 44 10 12 $red }
  if ($part -eq "wrist") { Fill-El $g 22 46 8 10 $red; Fill-El $g 70 46 8 10 $red }
  if ($part -eq "fingers") { foreach ($x in 6,10,14,84,88,92) { Fill-Rr $g $x 36 4 10 $red } }
  if ($part -eq "knee") { Fill-El $g 35 74 10 10 $red; Fill-El $g 54 74 10 10 $red }
  if ($part -eq "ankle") { Fill-El $g 35 82 10 8 $red; Fill-El $g 54 82 10 8 $red }
  if ($part -eq "toes") { foreach ($x in 31,36,41,53,58,63) { Fill-El $g $x 81 4 5 $red } }
  Fill-El $g 34 9 32 34 (Color-Part $part "head" $skin)
  Fill-El $g 28 22 9 12 (Color-Part $part "ears" $skin)
  Fill-El $g 63 22 9 12 (Color-Part $part "ears" $skin)
  $hb = Brush (Color-Part $part "hair" $hair)
  $g.FillPie($hb, (X 34), (X 6), (X 32), (X 26), 200, 140)
  $hb.Dispose()
  if ($part -eq "forehead") { Fill-Rr $g 40 15 20 8 $red }
  if ($part -eq "face" -and -not $back) { Fill-El $g 38 18 24 20 $red }
  if ($back) {
    Fill-El $g 36 12 28 26 (Color-Part $part "hair" $hair)
  } else {
    $eye = if ($part -eq "eyes") { $red } else { $white }
    Fill-El $g 41 23 8 8 $eye
    Fill-El $g 51 23 8 8 $eye
    $pb = Brush $ink
    $g.FillEllipse($pb, (Box 43 25 3 3))
    $g.FillEllipse($pb, (Box 53 25 3 3))
    $pb.Dispose()
    if ($part -eq "eyebrows") {
      $pn = Pen $red 5
      $g.DrawArc($pn, (Box 40 19 9 6), 200, 140)
      $g.DrawArc($pn, (Box 51 19 9 6), 200, 140)
      $pn.Dispose()
    }
    $mouth = if ($part -eq "mouth") { $red } else { [System.Drawing.Color]::FromArgb(214,69,80) }
    $pn = Pen $mouth 5
    $g.DrawArc($pn, (Box 41 31 18 10), 15, 150)
    $pn.Dispose()
    $pn = Pen $(if ($part -eq "nose") { $red } else { $ink }) 4
    $g.DrawArc($pn, (Box 46 28 8 7), 10, 160)
    $pn.Dispose()
    if ($part -eq "teeth") { Fill-Rr $g 44 35 12 4 $white }
    if ($part -eq "tongue") { Fill-El $g 46 35 8 6 ([System.Drawing.Color]::FromArgb(239,83,80)) }
    if ($part -eq "chin") { $pn = Pen $red 5; $g.DrawArc($pn, (Box 42 34 16 10), 20, 140); $pn.Dispose() }
    if ($part -eq "cheeks") { Fill-El $g 37 30 7 6 $red; Fill-El $g 56 30 7 6 $red }
  }
  return $pack
}

$front = @("head","hair","face","forehead","eyes","eyebrows","ears","nose","cheeks","mouth","teeth","tongue","chin","neck","shoulders","chest","tummy","arm","elbow","wrist","hand","fingers","leg","knee","ankle","foot","toes")
foreach ($p in $front) { Save-Img (Draw-Person $p $false) ("bp_" + $p) }
foreach ($p in @("back","booty")) { Save-Img (Draw-Person $p $true) ("bp_" + $p) }

function Draw-Shapes([string]$name, [object[]]$shapes) {
  $pack = New-BoardImage
  $g = $pack.g
  foreach ($s in $shapes) {
    $c = [System.Drawing.Color]::FromArgb($s[5], $s[6], $s[7])
    if ($s[0] -eq "e") { Fill-El $g $s[1] $s[2] $s[3] $s[4] $c }
    else { Fill-Rr $g $s[1] $s[2] $s[3] $s[4] $c }
  }
  Save-Img $pack $name
}

# x y w h r g b   e=ellipse r=rect
$icons = @{
  an_dog = @(
    @("e",12,47,60,34,184,122,72), @("e",53,22,36,40,184,122,72),
    @("e",55,17,18,26,141,90,49), @("e",69,33,10,10,255,255,255),
    @("e",78,44,14,12,214,90,80),
    @("r",18,72,10,22,141,90,49), @("r",34,72,10,22,141,90,49),
    @("r",53,70,10,22,141,90,49), @("r",66,68,10,22,141,90,49)
  )
  an_cat = @(
    @("e",22,38,56,48,255,167,38), @("e",47,12,38,42,255,167,38),
    @("e",58,28,8,8,255,255,255), @("e",72,28,8,8,255,255,255)
  )
  an_bird = @(@("e",25,34,46,40,255,213,79), @("e",47,22,25,25,255,213,79), @("e",58,30,8,8,255,255,255))
  an_fish = @(@("e",16,38,60,32,41,182,246), @("r",62,42,22,22,3,155,229), @("e",28,46,10,10,255,255,255))
  an_horse = @(@("e",18,40,56,32,141,110,70), @("e",53,12,34,40,141,110,70), @("r",22,56,12,34,141,110,70), @("r",56,56,12,34,141,110,70))
  an_cow = @(@("e",16,40,68,44,255,255,255), @("e",47,16,32,36,255,255,255), @("e",12,47,16,16,44,62,80), @("e",72,47,16,16,44,62,80))
  an_pig = @(@("e",12,38,60,50,244,143,177), @("e",47,22,44,44,244,143,177), @("e",66,41,18,16,255,183,197))
  an_sheep = @(@("e",20,34,28,28,255,255,255), @("e",40,28,28,28,255,255,255), @("e",28,50,30,30,255,255,255), @("e",50,48,24,28,255,205,160))
  an_chicken = @(@("e",25,44,50,46,255,255,255), @("e",47,18,32,34,255,213,79), @("r",34,84,10,12,255,152,0), @("r",52,84,10,12,255,152,0))
  an_duck = @(@("e",18,47,54,40,255,235,59), @("e",50,22,32,34,255,235,59))
  an_rabbit = @(@("e",25,44,50,50,255,255,255), @("r",34,8,12,42,255,255,255), @("r",54,8,12,42,255,255,255))
  an_frog = @(@("e",18,44,64,46,129,199,132), @("e",22,22,26,28,129,199,132), @("e",52,22,26,28,129,199,132), @("e",28,30,12,12,255,255,255), @("e",58,30,12,12,255,255,255))
  an_lion = @(@("e",12,12,76,76,255,179,0), @("e",28,28,44,44,255,213,128), @("e",36,44,10,10,255,255,255), @("e",54,44,10,10,255,255,255))
  an_elephant = @(@("e",8,40,54,50,176,190,197), @("e",46,16,40,46,176,190,197), @("e",12,22,28,40,176,190,197), @("r",62,47,14,44,176,190,197))
  an_bear = @(@("e",16,25,68,66,141,110,70), @("e",16,12,22,24,141,110,70), @("e",62,12,22,24,141,110,70), @("e",34,44,10,10,255,255,255), @("e",56,44,10,10,255,255,255))
  an_butterfly = @(@("e",8,18,40,36,171,71,188), @("e",52,18,40,36,171,71,188), @("e",10,52,36,32,255,138,128), @("e",54,52,36,32,255,138,128), @("r",45,22,10,60,44,62,80))
  cl_shirt = @(@("r",28,16,44,18,66,165,245), @("r",22,28,56,58,66,165,245), @("r",10,28,18,16,66,165,245), @("r",72,28,18,16,66,165,245))
  cl_pants = @(@("r",30,12,40,22,33,150,243), @("r",30,30,16,56,33,150,243), @("r",54,30,16,56,33,150,243))
  cl_dress = @(@("r",38,10,24,16,255,205,160), @("r",34,24,32,16,236,64,122), @("r",22,38,56,48,236,64,122))
  cl_shoes = @(@("e",8,48,42,22,66,66,66), @("e",38,40,48,24,66,66,66))
  cl_socks = @(@("r",22,12,18,62,255,255,255), @("e",16,58,28,22,255,255,255), @("r",54,12,18,62,239,83,80), @("e",48,58,28,22,239,83,80))
  cl_hat = @(@("e",28,18,44,40,33,150,243), @("e",12,48,76,18,33,150,243))
  cl_coat = @(@("r",24,12,52,74,141,110,99), @("r",10,28,18,28,141,110,99), @("r",72,28,18,28,141,110,99))
  cl_jacket = @(@("r",22,18,56,68,46,125,50), @("r",48,18,4,68,255,255,255))
  cl_shorts = @(@("r",28,22,44,20,255,152,0), @("r",28,38,18,36,255,152,0), @("r",54,38,18,36,255,152,0))
  cl_skirt = @(@("r",30,22,40,62,171,71,188))
  cl_boots = @(@("r",16,16,22,58,109,76,65), @("e",10,58,36,18,109,76,65), @("r",54,16,22,58,109,76,65), @("e",48,58,36,18,109,76,65))
  cl_gloves = @(@("e",12,40,32,40,255,112,67), @("r",16,16,8,30,255,112,67), @("r",26,12,8,32,255,112,67), @("e",56,40,32,40,255,112,67), @("r",60,16,8,30,255,112,67), @("r",70,12,8,32,255,112,67))
  cl_pajamas = @(@("r",22,12,56,36,92,107,192), @("r",24,42,22,44,92,107,192), @("r",52,42,22,44,92,107,192))
  cl_underwear = @(@("r",22,28,56,18,100,181,246), @("r",22,42,16,28,100,181,246), @("r",62,42,16,28,100,181,246))
  cl_glasses = @(@("e",8,36,36,28,255,255,255), @("e",52,36,36,28,255,255,255), @("r",42,46,12,4,44,62,80))
  cl_scarf = @(@("r",18,28,64,22,229,57,53), @("r",48,44,20,40,229,57,53))
  hm_kitchen = @(@("r",10,10,80,80,255,224,178), @("r",16,22,30,28,224,224,224), @("r",52,24,28,22,66,165,245), @("e",20,58,24,22,189,189,189))
  hm_bedroom = @(@("r",8,46,84,28,255,213,79), @("r",12,24,28,28,144,202,249), @("r",48,28,32,26,144,202,249))
  hm_bathroom = @(@("r",22,10,56,24,144,202,249), @("e",22,40,56,46,255,255,255))
  hm_living = @(@("r",8,44,84,34,255,138,101), @("r",12,22,24,26,255,213,79), @("r",46,14,40,32,44,62,80))
  hm_door = @(@("r",28,8,44,84,141,110,70), @("e",58,48,8,8,255,213,79))
  hm_window = @(@("r",14,12,72,76,144,202,249), @("r",46,12,6,76,44,62,80), @("r",14,46,72,6,44,62,80))
  hm_bed = @(@("r",8,44,84,36,92,107,192), @("r",12,22,30,28,255,255,255))
  hm_chair = @(@("r",28,12,22,40,255,112,67), @("r",18,48,64,16,255,112,67), @("r",22,62,8,26,44,62,80), @("r",70,62,8,26,44,62,80))
  hm_table = @(@("r",8,36,84,16,141,110,70), @("r",16,50,8,36,44,62,80), @("r",74,50,8,36,44,62,80))
  hm_couch = @(@("r",6,40,88,36,66,165,245), @("r",6,24,16,36,66,165,245), @("r",78,24,16,36,66,165,245))
  hm_lamp = @(@("r",28,12,44,28,255,235,59), @("r",46,38,8,40,44,62,80), @("e",32,74,36,12,44,62,80))
  hm_tv = @(@("r",8,16,84,54,44,62,80), @("r",16,24,68,38,100,181,246), @("r",42,70,16,16,44,62,80))
  hm_toilet = @(@("r",32,10,36,36,255,255,255), @("e",20,42,60,46,255,255,255))
  hm_bath = @(@("e",8,36,84,48,144,202,249), @("e",16,44,68,32,66,165,245))
  hm_sink = @(@("e",14,36,72,46,224,224,224), @("r",44,10,12,32,44,62,80))
  hm_fridge = @(@("r",22,6,56,88,236,239,241), @("r",22,46,56,4,44,62,80), @("e",64,24,8,10,44,62,80))
  hm_stairs = @(@("r",12,70,76,16,189,189,189), @("r",24,56,64,16,189,189,189), @("r",36,42,52,16,189,189,189), @("r",48,28,40,16,189,189,189), @("r",60,14,28,16,189,189,189))
  hm_closet = @(@("r",16,8,68,84,255,204,128), @("r",48,8,4,84,44,62,80))
  hd_birthday = @(@("e",8,46,36,38,66,165,245), @("e",30,28,40,42,236,64,122), @("e",52,10,38,40,255,235,59))
  hd_cake = @(@("r",16,44,68,40,255,183,77), @("r",16,44,68,14,244,143,177), @("r",28,22,4,24,255,112,67), @("r",44,18,4,28,255,112,67), @("r",60,22,4,24,255,112,67))
  hd_present = @(@("r",16,34,68,52,229,57,53), @("r",44,34,12,52,255,235,59), @("r",16,34,68,10,255,235,59))
  hd_balloon = @(@("e",22,8,56,56,236,64,122), @("r",48,62,4,28,44,62,80))
  hd_christmas = @(@("r",44,18,12,28,46,125,50), @("r",28,36,44,28,46,125,50), @("r",16,56,68,28,46,125,50), @("r",44,78,12,14,141,110,70))
  hd_santa = @(@("e",24,36,52,50,255,205,160), @("e",20,48,60,22,255,255,255), @("r",24,16,52,28,229,57,53), @("e",40,6,16,16,255,255,255))
  hd_halloween = @(@("e",14,12,72,76,255,152,0), @("e",28,34,14,16,44,62,80), @("e",56,34,14,16,44,62,80))
  hd_pumpkin = @(@("e",12,24,76,64,255,152,0), @("r",44,8,12,20,46,125,50))
  hd_easter = @(@("e",28,14,44,70,255,183,197), @("r",20,46,60,14,144,202,249))
  hd_bunny = @(@("e",28,40,44,46,255,255,255), @("r",34,8,12,40,255,255,255), @("r",54,8,12,40,255,255,255))
  hd_thanksgiving = @(@("e",20,44,60,40,255,183,77), @("e",32,20,36,36,255,112,67), @("r",44,8,12,18,141,110,70))
  hd_turkey = @(@("e",10,24,80,48,255,112,67), @("e",32,44,36,42,141,110,70), @("e",46,12,28,32,255,205,160))
  hd_valentine = @(@("e",8,24,40,46,229,57,53), @("e",40,24,46,50,244,143,177))
  hd_heart = @(@("e",12,18,40,40,229,57,53), @("e",44,18,40,40,229,57,53), @("r",28,40,44,36,229,57,53))
  hd_fireworks = @(@("e",40,36,20,20,255,235,59), @("r",48,8,4,28,255,152,0), @("r",48,58,4,28,236,64,122), @("r",12,44,28,4,255,152,0), @("r",60,44,28,4,236,64,122))
  hd_party = @(@("r",36,8,28,20,255,235,59), @("r",22,28,56,56,171,71,188))
}
foreach ($key in $icons.Keys) { Draw-Shapes $key $icons[$key] }
Write-Output "Pictures saved"
