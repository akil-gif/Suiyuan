$ErrorActionPreference = 'Stop'
$RootPath = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$Editor = Join-Path $PSScriptRoot 'Godot_v4.8-stable_win64_console.exe'
$Release = Join-Path $RootPath 'play'
$GamePath = Join-Path $RootPath 'game'
$TestPath = Join-Path $RootPath 'tests'
$PackFile = Join-Path $Release 'Suiyuan.next.pck'
$Next = Join-Path $Release 'Suiyuan.pck'
New-Item -ItemType Directory -Force -Path $Release,$TestPath | Out-Null
& $Editor --headless --path $GamePath --script (Join-Path $PSScriptRoot 'pack.gd')
if ($LASTEXITCODE -ne 0) {throw 'Failed to pack'}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'export/windows_release_x86_64.exe') -Destination (Join-Path $Release 'Suiyuan.exe') -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'export/windows_release_x86_64_console.exe') -Destination (Join-Path $Release 'Suiyuan.console.exe') -Force
$Staging = Join-Path $TestPath 'release'
New-Item -Path $Staging -ItemType Directory -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $Release 'Suiyuan.exe'),(Join-Path $Release 'Suiyuan.console.exe') -Destination $Staging -Force
Move-Item -LiteralPath $PackFile -Destination (Join-Path $Staging 'Suiyuan.pck') -Force
$PackFile = Join-Path $Staging 'Suiyuan.pck'
$Console = Join-Path $Staging 'Suiyuan.console.exe'
$Log = Join-Path $TestPath 'pack-check.log'
$ErrorActionPreference = 'Continue'
$Review = & $Console --headless --audio-driver Dummy --quit-after 12 -- --verify 2>&1
$Code = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
$Review | Out-File -FilePath $Log -Encoding utf8
$Review | Select-Object -Last 16
if ($Code -ne 0 -or ($Review -match "ERROR|FAILED|SCRIPT ERROR") -or !(($Review -join " ") -match 'Verified Suiyuan')) {throw "Failed release check. See $Log"}
Move-Item -LiteralPath $PackFile -Destination $Next -Force
foreach ($Relative in @('licenses/Godot-COPYRIGHT.txt','licenses/Godot-LICENSE.txt','licenses/notosanssc-OFL.txt','licenses/mashanzheng-OFL.txt','CREDITS.md','README.md')){
    $FilePath = Join-Path $RootPath $Relative
    if (Test-Path -LiteralPath $FilePath) { Copy-Item -LiteralPath $FilePath -Destination $Release -Force }
}
Get-ChildItem -LiteralPath $Release | Select-Object Name,Length
