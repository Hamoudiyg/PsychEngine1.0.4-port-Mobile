@echo off
color 0a
cd ..
@echo on

REM Mobile (Android) setup for Psych Engine 1.0.4 - Haxe 4.3.x + 64-bit hxcpp

if not exist "%USERPROFILE%\haxelib" mkdir "%USERPROFILE%\haxelib"
call haxelib setup "%USERPROFILE%\haxelib"

REM 1. Core libraries
for %%L in (
    "flixel 5.6.1"
    "flixel-addons 3.2.2"
    "flixel-tools 1.5.1"
    "hscript-iris 1.1.3"
    "tjson 1.4.0"
    "lime 8.1.2"
    "openfl 9.3.3"
    "hxvlc 2.0.1"
) do (
    call haxelib install %%~L --skip-dependencies
)

call haxelib set lime 8.1.2
call haxelib set openfl 9.3.3
call haxelib set flixel 5.6.1
call haxelib set flixel-addons 3.2.2
call haxelib set flixel-tools 1.5.1
call haxelib set tjson 1.4.0
call haxelib set hxvlc 2.0.1

REM 2. Git libraries
call haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate 768740a56b26aa0c072720e0d1236b94afe68e3e
call haxelib git linc_luajit https://github.com/superpowers04/linc_luajit 1906c4a96f6bb6df66562b3f24c62f4c5bba14a7
call haxelib git funkin.vis https://github.com/FunkinCrew/funkVis 22b1ce089dd924f15cdc4632397ef3504d464e90
call haxelib git grig.audio https://gitlab.com/haxe-grig/grig.audio.git cbf91e2180fd2e374924fe74844086aab7891666

REM 3. hxcpp (git) + build CLI tool to skip CI prompt
call haxelib git hxcpp https://github.com/HaxeFoundation/hxcpp.git
for /f "delims=" %%P in ('haxelib path hxcpp ^| findstr /i "hxcpp"') do (
    if exist "%%P\tools\hxcpp\compile.hxml" (
        pushd "%%P\tools\hxcpp"
        call haxe compile.hxml
        popd
        goto :hxcpp_done
    )
)
:hxcpp_done

REM 4. Generate manifest for APK -> Android/media/<package> (all formats)
if not exist "assets" mkdir "assets"
powershell -NoProfile -Command "$roots=@('assets','mods')|Where-Object{Test-Path $_}; $files=foreach($r in $roots){Get-ChildItem -Path $r -Recurse -File|ForEach-Object{$_.FullName.Substring((Get-Location).Path.Length+1) -replace '\\','/'}}; $files=$files|Where-Object{$_ -ne 'assets/manifest_media.txt'}|Sort-Object -Unique; [System.IO.File]::WriteAllLines('assets/manifest_media.txt',$files,[System.Text.UTF8Encoding]::new($false))"

echo Mobile setup complete.
pause