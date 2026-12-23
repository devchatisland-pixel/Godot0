# Renders the whole city as large PNG blocks, day and night, for the main page of the Chat City web app.
#   & .\tools\render_tiles.ps1 -Out F:\city-render [-Ppu 48]
# Then, in chat-city-app: node scripts/build-city-tiles.mjs <Out> <new version>
param([Parameter(Mandatory)][string]$Out, [int]$Ppu = 48, [string]$Lights = 'day,night')
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
. "$repo\tools\setup-local-godot.ps1"
& $GodotExe --path $repo --resolution 320x180 --script res://tools/render_tiles.gd -- "--out=$Out" "--ppu=$Ppu" "--lights=$Lights"
if ($LASTEXITCODE -ne 0) { throw 'render failed' }
