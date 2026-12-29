param([string]$MatlabRoot="C:\Program Files\MATLAB\R2024a")
$ErrorActionPreference='Stop'
$bin=Join-Path $MatlabRoot 'toolbox\sldrt\clang\win64'
$libs=Join-Path $MatlabRoot 'extern\lib\win64\microsoft'
$root=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$dir=Join-Path $root '+studio'
$dest=New-Item -Type Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()))
& "$bin\clang.exe" -target x86_64-pc-windows-msvc -ffreestanding -O3 -mfma -c "$dir\rfDot.c" -o "$dest\rf.obj"
if($LASTEXITCODE){throw 'Compilation failed'}
& "$bin\lld.exe" -flavor link /dll /noentry /nodefaultlib "/out:$dest\rfDot.mexw64" "/implib:$dest\rf.lib" "$dest\rf.obj" "$libs\libmex.lib" "$libs\libmx.lib"
if($LASTEXITCODE){throw 'Link failed'}
Get-FileHash "$dest\rfDot.mexw64" | Format-List
