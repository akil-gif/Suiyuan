@echo off
setlocal
cd /d "%~dp0"
"%~dp0tools\blender\blender-4.5.17-windows-x64\blender.exe" --disable-autoexec "%~dp0studio\library\Foundry.blend"
