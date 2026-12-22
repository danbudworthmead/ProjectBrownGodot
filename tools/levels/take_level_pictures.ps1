<#
.SYNOPSIS
Takes the pictures of the levels for the town in the menus, without opening a window on screen.

.DESCRIPTION
Runs tools/levels/take_level_pictures.gd on a hidden Windows desktop (see
tools/hidden_desktop.ps1), because it needs the GPU. Run it again when a level's look or
layout changes, then run a headless import.

.EXAMPLE
./tools/levels/take_level_pictures.ps1                          # every level
./tools/levels/take_level_pictures.ps1 1_diner 3_night_shift    # some of them
#>
param(
	[Parameter(Position = 0, ValueFromRemainingArguments)]
	[string[]]$Levels = @(),
	[int]$TimeoutSeconds = 300,
	[string]$Godot = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
)

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$godotArgs = @("--audio-driver", "Dummy", "--path", $projectRoot, "--windowed", "--resolution", "640x400",
	"-s", "res://tools/levels/take_level_pictures.gd", "--") + $Levels

. (Join-Path $PSScriptRoot "..\hidden_desktop.ps1")
$output = Invoke-HiddenDesktop -FilePath $Godot -ArgumentList $godotArgs -WorkingDirectory $projectRoot -TimeoutSeconds $TimeoutSeconds
$code = $LASTEXITCODE
$output | Where-Object { $_ -match "^res://assets|SCRIPT ERROR|Parse Error" }
exit $code
