<#
.SYNOPSIS
Runs a scene, saves screenshots of the game view, then quits.

.DESCRIPTION
By default the game runs on a hidden Windows desktop (see tools/hidden_desktop.ps1),
so no window appears on screen, in the taskbar or takes focus. Pass -Visible to
show the window instead.

.EXAMPLE
./tools/screenshot/screenshot.ps1
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/gardens/garden_guard_ai.tscn -Delay 3
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/levels/1_diner_world.tscn -Hold walk_up=1.5,walk_right=0.5 -Shots 3 -Interval 0.5
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/levels/1_diner_world.tscn -PlayerAt "6,0,-9" -Name restroom   # start the player somewhere else
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/gardens/garden_player_concepts.tscn -Camera CloseUpCamera   # shoot through another camera
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/levels/1_diner_world.tscn -Cheat AUTOPILOT -Shots 6 -Interval 2   # watch the autopilot play
#>
param(
	[string]$Scene = "",
	[double]$Delay = 2,
	[int]$Shots = 1,
	[double]$Interval = 1,
	[string[]]$Hold = @(),
	[string]$PlayerAt = "",
	[string]$Camera = "",
	# Cheats to switch on, by their names in Cheats, such as AUTOPILOT.
	[string[]]$Cheat = @(),
	[string]$Size = "1280x720",
	[string]$Out = "res://screenshots",
	[string]$Name = "shot",
	[int]$MaxWidth = 1280,
	# Show the game window instead of running it on the hidden desktop.
	[switch]$Visible,
	# Kill the game if it hasn't quit after this long (hidden runs only).
	[int]$TimeoutSeconds = 120,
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
foreach ($c in $Cheat) { $userArgs += @("--cheat", $c) }
foreach ($h in $Hold) { $userArgs += @("--hold", $h) }
if ($PlayerAt) { $userArgs += @("--player-at", $PlayerAt) }
if ($Camera) { $userArgs += @("--camera", $Camera) }

$godotArgs = @(
	"--path", $projectRoot,
	"--windowed", "--resolution", $Size,
	"-s", "res://tools/screenshot/screenshot.gd",
	"--"
) + $userArgs

# Out of sight, out of earshot: a run on the hidden desktop would still be heard.
if (-not $Visible) { $godotArgs = @("--audio-driver", "Dummy") + $godotArgs }

if ($Visible) {
	$output = & $Godot @godotArgs 2>&1 | ForEach-Object { "$_" }
} else {
	. (Join-Path $PSScriptRoot "..\hidden_desktop.ps1")
	$output = Invoke-HiddenDesktop -FilePath $Godot -ArgumentList $godotArgs -WorkingDirectory $projectRoot -TimeoutSeconds $TimeoutSeconds
}
$output |
	Where-Object { $_ -match "screenshot:|hidden_desktop:|ERROR|SCRIPT ERROR" -and $_ -notmatch "leaked at exit|No active debugger|Capture not registered: 'beehave'" }
exit $LASTEXITCODE
