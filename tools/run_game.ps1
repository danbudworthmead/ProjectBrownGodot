<#
.SYNOPSIS
Runs the game (or one scene) for a number of frames and prints its output, to check
for runtime errors and prints without opening a window on screen.

.DESCRIPTION
Runs on a hidden Windows desktop (see tools/hidden_desktop.ps1) unless -Visible is
given. Unlike --headless, the game really renders, so shaders and the GPU are
exercised. Engine shutdown noise is filtered out; -Raw shows everything.

.EXAMPLE
./tools/run_game.ps1                                                   # main menu, 600 frames
./tools/run_game.ps1 -Scene res://scenes/worlds/gardens/garden_guard_ai.tscn -Frames 1200
./tools/run_game.ps1 -Extra "--verbose"                                # pass more Godot arguments
#>
param(
	[string]$Scene = "",
	[int]$Frames = 600,
	[string]$Size = "1280x720",
	[string[]]$Extra = @(),
	# Show the game window instead of running it on the hidden desktop.
	[switch]$Visible,
	# Print every output line, including engine noise.
	[switch]$Raw,
	[int]$TimeoutSeconds = 300,
	[string]$Godot = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
)

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

$godotArgs = @("--path", $projectRoot, "--windowed", "--resolution", $Size, "--quit-after", $Frames) + $Extra
if ($Scene) { $godotArgs += $Scene }

# Out of sight, out of earshot: a run on the hidden desktop would still be heard.
if (-not $Visible) { $godotArgs = @("--audio-driver", "Dummy") + $godotArgs }

if ($Visible) {
	$output = & $Godot @godotArgs 2>&1 | ForEach-Object { "$_" }
} else {
	. (Join-Path $PSScriptRoot "hidden_desktop.ps1")
	$output = Invoke-HiddenDesktop -FilePath $Godot -ArgumentList $godotArgs -WorkingDirectory $projectRoot -TimeoutSeconds $TimeoutSeconds
}
$code = $LASTEXITCODE

if ($Raw) {
	$output
} else {
	# Drop known noise together with the indented "at:"/backtrace lines that follow it.
	$noise = "leaked at exit|ObjectDB instances leaked|RIDs? of type|No active debugger|Capture not registered: 'beehave'|invalid UID"
	$skipping = $false
	foreach ($line in $output) {
		if ($line -match '^\s') { if (-not $skipping) { $line }; continue }
		$skipping = $line -match $noise
		if (-not $skipping) { $line }
	}
}
exit $code
