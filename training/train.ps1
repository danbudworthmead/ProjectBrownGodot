<#
.SYNOPSIS
Trains the autopilot, and starts it again from its last checkpoint if it falls over.

.EXAMPLE
./training/train.ps1 -Name overnight -Hours 7 -Deliver
#>
param(
	[Parameter(Mandatory)][string]$Name,
	[double]$Hours = 7,
	# Copies of the game to play at once. Leave a few cores for everything else.
	[int]$Games = 12,
	# Put the best network in scenes/ai when it's done.
	[switch]$Deliver,
	[int]$Tries = 10
)

$python = Join-Path $PSScriptRoot ".venv\Scripts\python.exe"
$trainArgs = @((Join-Path $PSScriptRoot "train.py"), $Name, "--hours", $Hours, "--games", $Games, "--resume")
if ($Deliver) { $trainArgs += "--deliver" }
for ($try = 1; $try -le $Tries; $try++) {
	& $python @trainArgs
	if ($LASTEXITCODE -eq 0) { exit 0 }
	Write-Output "Stopped with code $LASTEXITCODE (try $try of $Tries)"
	Start-Sleep -Seconds 10
}
exit 1
