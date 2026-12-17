<#
.SYNOPSIS
Runs the GUT test suite headless.

.EXAMPLE
./tools/run_tests.ps1                                    # everything under res://test
./tools/run_tests.ps1 -Test test/unit/test_guard.gd      # one script
./tools/run_tests.ps1 -Test test/unit/test_guard.gd -Name follow_path   # tests whose name contains "follow_path"
#>
param(
	# Test script to run: a path or just its file name, e.g. test_guard.
	[string]$Test = "",
	# Only run tests whose function name contains this text.
	[string]$Name = "",
	# Skip the editor scan that refreshes the class_name cache (faster when no new classes were added).
	[switch]$SkipImport,
	[string]$Godot = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
)

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

if (-not $SkipImport) {
	# Refresh the global class cache so new class_name scripts (e.g. test helpers) resolve.
	& $Godot --headless --path $projectRoot --editor --quit *> $null
}

$gutArgs = @()
if ($Test) {
	# -gselect matches script file names under the configured test dirs.
	$gutArgs += "-gselect=" + [IO.Path]::GetFileNameWithoutExtension($Test)
}
if ($Name) { $gutArgs += "-gunit_test_name=$Name" }

& $Godot --headless --path $projectRoot -s res://addons/gut/gut_cmdln.gd @gutArgs 2>&1 |
	ForEach-Object { "$_" } |
	Where-Object { $_ -notmatch "No active debugger|Capture not registered: 'beehave'|leaked at exit|ObjectDB instances leaked|RIDs? of type|unregister_message_capture|is now available!" }
exit $LASTEXITCODE
