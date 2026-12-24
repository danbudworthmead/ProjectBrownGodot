<#
.SYNOPSIS
Films the trailer's shots and edits them together.

.DESCRIPTION
Each shot is a function in shots.gd. They are recorded on the hidden desktop, a few at a time,
with Godot's movie writer, into screenshots/trailer. soundtrack.py scores the cut in cut.py
and edit.py puts it together (both run with Blender) as screenshots/caught_short_trailer.mp4.

.EXAMPLE
./tools/trailer/trailer.ps1                              # film everything, then edit
./tools/trailer/trailer.ps1 -Shot doors_burst            # film one shot again, then edit
./tools/trailer/trailer.ps1 -Shot doors_burst -Sheet 0.25   # a quick contact sheet of one shot, no film
./tools/trailer/trailer.ps1 -EditOnly
#>
param(
	[string[]]$Shot = @(),
	# Save a contact sheet with a picture every this many seconds instead of filming.
	[double]$Sheet = 0,
	[switch]$EditOnly,
	[switch]$NoEdit,
	[string]$Size = "1920x1080",
	# How many shots to film at the same time.
	[int]$AtOnce = 4,
	[int]$TimeoutSeconds = 400,
	[string]$Godot = "C:\Godot\Godot_v4.8-stable_win64_console.exe",
	[string]$Blender = "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
)

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$out = Join-Path $projectRoot "screenshots\trailer"
New-Item -ItemType Directory -Force $out | Out-Null

if (-not $EditOnly) {
	if (-not $Shot) {
		# Every shot in the cut.
		$Shot = Select-String -Path (Join-Path $PSScriptRoot "cut.py") -Pattern '^\s+\("(\w+)",' |
			ForEach-Object { $_.Matches[0].Groups[1].Value } | Select-Object -Unique
	}
	$film = {
		param($name, $root, $out, $Sheet, $Size, $Timeout, $Godot)
		. (Join-Path $root "tools\hidden_desktop.ps1")
		$godotArgs = @("--audio-driver", "Dummy", "--path", $root, "--windowed", "--resolution", $Size, "--fixed-fps", "60")
		if (-not $Sheet) { $godotArgs += @("--write-movie", (Join-Path $out "$name.avi")) }
		$godotArgs += @("-s", "res://tools/trailer/trailer.gd", "--", "--shot", $name)
		if ($Sheet) { $godotArgs += @("--sheet", $Sheet.ToString([Globalization.CultureInfo]::InvariantCulture)) }
		$output = Invoke-HiddenDesktop -FilePath $Godot -ArgumentList $godotArgs -WorkingDirectory $root -TimeoutSeconds $Timeout -DesktopName "Trailer_$name"
		$output | Where-Object { $_ -match "trailer:|hidden_desktop:|SCRIPT ERROR|ERROR|at: " -and $_ -notmatch "leaked at exit|still in use at exit|No active debugger|Capture not registered|core/|servers/|drivers/|scene/" } |
			Select-Object -First 30 | ForEach-Object { "$name  $_" }
		if (-not $Sheet) {
			$frames = @{}
			foreach ($line in $output) {
				if ($line -match "trailer: (begin|end) (\d+)") { $frames[$Matches[1]] = [int]$Matches[2] }
			}
			ConvertTo-Json $frames | Out-File -Encoding ascii (Join-Path $out "$name.json")
		}
	}
	# The game is set to open full screen, and the movie writer takes its size from the project's
	# settings, so both are overridden while we film.
	$override = Join-Path $projectRoot "override.cfg"
	if (Test-Path $override) { throw "There's already an override.cfg in the project. Move it out of the way first." }
	$width, $height = $Size -split "x"
	@"
[display]
window/size/viewport_width=$width
window/size/viewport_height=$height
window/size/mode=0
window/size/borderless=true

[editor]
movie_writer/video_quality=0.95
movie_writer/mjpeg_quality=0.95
"@ | Out-File -Encoding ascii $override
	try {
	# A few at a time: each is a game of its own.
	$jobs = @()
	foreach ($name in $Shot) {
		while (@($jobs | Where-Object { $_.State -eq "Running" }).Count -ge $AtOnce) { Start-Sleep -Milliseconds 200 }
		$jobs += Start-Job -ScriptBlock $film -ArgumentList $name, $projectRoot, $out, $Sheet, $Size, $TimeoutSeconds, $Godot
	}
	$jobs | Wait-Job | Receive-Job
	$jobs | Remove-Job
	} finally {
		Remove-Item $override
	}
}

if (-not $Sheet -and -not $NoEdit) {
	foreach ($script in "soundtrack.py", "edit.py") {
		& $Blender -b --factory-startup --python (Join-Path $PSScriptRoot $script) |
			Where-Object { $_ -match "edit:|Error|error|Traceback|line \d+" }
	}
}
