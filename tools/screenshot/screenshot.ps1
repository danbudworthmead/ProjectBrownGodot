<#
.SYNOPSIS
Runs a scene in a small window, saves screenshots of the game view, then quits.

.EXAMPLE
./tools/screenshot/screenshot.ps1
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/gardens/garden_guard_ai.tscn -Delay 3
./tools/screenshot/screenshot.ps1 -Hold walk_up=1.5,walk_right=0.5 -Shots 3 -Interval 0.5
#>
param(
	[string]$Scene = "",
	[double]$Delay = 2,
	[int]$Shots = 1,
	[double]$Interval = 1,
	[string[]]$Hold = @(),
	[string]$Size = "1280x720",
	[string]$Out = "res://screenshots",
	[string]$Name = "shot",
	[int]$MaxWidth = 1280,
	[string]$Godot = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
)

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$inv = [Globalization.CultureInfo]::InvariantCulture

$userArgs = @(
	"--delay", $Delay.ToString($inv),
	"--shots", $Shots,
	"--interval", $Interval.ToString($inv),
	"--out", $Out,
	"--name", $Name,
	"--max-width", $MaxWidth
)
if ($Scene) { $userArgs += @("--scene", $Scene) }
foreach ($h in $Hold) { $userArgs += @("--hold", $h) }

$godotArgs = @(
	"--path", $projectRoot,
	"--windowed", "--resolution", $Size,
	"-s", "res://tools/screenshot/screenshot.gd",
	"--"
) + $userArgs

& $Godot @godotArgs 2>&1 | ForEach-Object { "$_" } |
	Where-Object { $_ -match "screenshot:|ERROR|SCRIPT ERROR" -and $_ -notmatch "leaked at exit|No active debugger|Capture not registered: 'beehave'" }
exit $LASTEXITCODE
