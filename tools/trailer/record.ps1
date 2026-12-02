param([string]$Project, [string[]]$Shots)
# Records each trailer shot with Godot Movie Maker, then writes a contact sheet per shot.
$sp = Split-Path -Parent $MyInvocation.MyCommand.Path
$godot = "godot"
$ff = "ffmpeg"
$project = $Project
New-Item -ItemType Directory -Force "$sp\shots", "$sp\frames", "$sp\logs" | Out-Null
foreach ($s in $Shots) {
    $avi = "$sp\shots\$s.avi"
    & $godot --path $project --write-movie $avi --fixed-fps 30 -s res://tools/trailer_v46.gd -- "--shot=$s" *> "$sp\logs\$s.log"
    & $ff -v error -y -i $avi -vf "fps=1.2,scale=480:-1,tile=4x3" -frames:v 1 "$sp\frames\$s.png"
    $vol = (& $ff -hide_banner -i $avi -af volumedetect -vn -f null NUL 2>&1 | Select-String "max_volume").Line
    "$s done $vol" | Tee-Object -Append "$sp\logs\summary.txt"
}
