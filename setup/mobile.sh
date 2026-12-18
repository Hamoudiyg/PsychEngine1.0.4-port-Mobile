#!/bin/sh
set -e
# Mobile (Android) setup for Psych Engine 1.0.4 - Haxe 4.3.7 + 64-bit hxcpp

cd ..
mkdir -p "$HOME/haxelib"
haxelib setup "$HOME/haxelib"

# 1. Core libraries
for lib in \
  "flixel 5.6.1" \
  "flixel-addons 3.2.2" \
  "flixel-tools 1.5.1" \
  "hscript-iris 1.1.3" \
  "tjson 1.4.0" \
  "lime 8.1.2" \
  "openfl 9.3.3" \
  "hxvlc 2.0.1"
do
  haxelib install $lib --skip-dependencies
done

haxelib set lime 8.1.2
haxelib set openfl 9.3.3
haxelib set flixel 5.6.1
haxelib set flixel-addons 3.2.2
haxelib set flixel-tools 1.5.1
haxelib set tjson 1.4.0
haxelib set hxvlc 2.0.1

# 2. Git libraries
haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate 768740a56b26aa0c072720e0d1236b94afe68e3e
haxelib git linc_luajit https://github.com/superpowers04/linc_luajit 1906c4a96f6bb6df66562b3f24c62f4c5bba14a7
haxelib git funkin.vis https://github.com/FunkinCrew/funkVis 22b1ce089dd924f15cdc4632397ef3504d464e90
haxelib git grig.audio https://gitlab.com/haxe-grig/grig.audio.git cbf91e2180fd2e374924fe74844086aab7891666

# 3. hxcpp (git) + build CLI tool to skip CI prompt
haxelib git hxcpp https://github.com/HaxeFoundation/hxcpp.git
HXCPP_DIR="$(haxelib path hxcpp | grep -E 'hxcpp' | head -n 1 | tr -d '\r')"
[ -d "$HXCPP_DIR/tools/hxcpp" ] && (cd "$HXCPP_DIR/tools/hxcpp" && haxe compile.hxml)

# 4. Generate manifest for APK -> Android/media/<package> (all formats)
mkdir -p assets
find assets mods -type f ! -path 'assets/manifest_media.txt' 2>/dev/null | LC_ALL=C sort > assets/manifest_media.txt

echo "Mobile setup complete."