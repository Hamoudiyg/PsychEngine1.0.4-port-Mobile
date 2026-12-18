#!/bin/sh
set -e
# SETUP FOR MAC AND LINUX SYSTEMS (INCLUDING GITHUB ACTIONS / TERMUX UBUNTU)
# REMINDER THAT YOU NEED HAXE INSTALLED PRIOR TO USING THIS
# https://haxe.org/download

cd ..
echo "Making the main haxelib and setting up folder..."
mkdir -p "$HOME/haxelib"
haxelib setup "$HOME/haxelib"

echo "Installing dependencies for Psych Engine 1.0.4 (Android + Desktop)..."
echo "This might take a few moments depending on your internet speed."

haxelib install flixel 5.6.1 --skip-dependencies
haxelib install flixel-addons 3.2.2 --skip-dependencies
haxelib install flixel-tools 1.5.1 --skip-dependencies
haxelib install hscript-iris 1.1.3 --skip-dependencies
haxelib install tjson 1.4.0 --skip-dependencies
haxelib install hxdiscord_rpc 1.2.4 --skip-dependencies
haxelib install hxcpp-debug-server 1.2.4 --skip-dependencies
haxelib install hxvlc 2.0.1 --skip-dependencies
haxelib install lime 8.1.2 --skip-dependencies
haxelib install openfl 9.3.3 --skip-dependencies

haxelib set lime 8.1.2
haxelib set openfl 9.3.3
haxelib set flixel 5.6.1
haxelib set flixel-addons 3.2.2
haxelib set flixel-tools 1.5.1
haxelib set tjson 1.4.0

haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate 768740a56b26aa0c072720e0d1236b94afe68e3e
haxelib git linc_luajit https://github.com/superpowers04/linc_luajit 1906c4a96f6bb6df66562b3f24c62f4c5bba14a7
haxelib git funkin.vis https://github.com/FunkinCrew/funkVis 22b1ce089dd924f15cdc4632397ef3504d464e90
haxelib git grig.audio https://gitlab.com/haxe-grig/grig.audio.git cbf91e2180fd2e374924fe74844086aab7891666

# Update hxcpp to git to avoid Haxe 4.3.x / NDK r30 LTS compatibility issues
haxelib git hxcpp https://github.com/HaxeFoundation/hxcpp.git

echo "Finished!"