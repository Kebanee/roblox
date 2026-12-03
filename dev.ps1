# Starts a test session: builds game.rbxl from src/, opens it in Studio,
# then runs Rojo for live sync while you edit.
#
# The place file is rebuilt from scratch every time, so anything you change
# in Studio itself and save into game.rbxl is lost. Put it in src/ instead.

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

rojo build -o game.rbxl
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Studio lives in a folder that changes name on every update; use the newest.
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Recurse -Filter RobloxStudioBeta.exe -ErrorAction SilentlyContinue |
	Sort-Object LastWriteTime -Descending |
	Select-Object -First 1
if ($studio) {
	Start-Process $studio.FullName -ArgumentList "`"$PSScriptRoot\game.rbxl`""
} else {
	Write-Warning "Hittade inte Roblox Studio. Öppna game.rbxl själv."
}

Write-Host "Rojo startar. Klicka Connect i Rojo-pluginet för att synka ändringar medan du kodar."
rojo serve
