#!/bin/sh
# LOCAL ANDROID SETUP FOR LINUX SYSTEMS (PSYCH ENGINE 1.0.4)
# Requires Haxe (4.3.x / 4.3.7) installed beforehand: https://haxe.org/download

cd ..
echo "Setting up local haxelib repository at ~/haxelib..."
mkdir -p ~/haxelib && haxelib setup ~/haxelib

echo "Installing core haxelib dependencies..."
haxelib install hxcpp --skip-dependencies
haxelib install flixel 5.6.1 --skip-dependencies
haxelib install flixel-addons 3.2.2 --skip-dependencies
haxelib install flixel-tools 1.5.1 --skip-dependencies
haxelib install hscript-iris 1.1.3 --skip-dependencies
haxelib install tjson 1.4.0 --skip-dependencies
haxelib install hxdiscord_rpc 1.2.4 --skip-dependencies
haxelib install hxvlc 2.0.1 --skip-dependencies
haxelib install lime 8.1.2 --skip-dependencies
haxelib install openfl 9.3.3 --skip-dependencies

echo "Installing git haxelib dependencies..."
haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate 768740a56b26aa0c072720e0d1236b94afe68e3e
haxelib git linc_luajit https://github.com/superpowers04/linc_luajit 1906c4a96f6bb6df66562b3f24c62f4c5bba14a7
haxelib git funkin.vis https://github.com/FunkinCrew/funkVis 22b1ce089dd924f15cdc4632397ef3504d464e90
haxelib git grig.audio https://gitlab.com/haxe-grig/grig.audio.git cbf91e2180fd2e374924fe74844086aab7891666

echo "Running interactive Lime Android setup..."
echo "Make sure Android SDK, Android NDK, and JDK 17 paths are ready."
haxelib run lime setup android

echo "Done! You can test building with: haxelib run lime build Project.xml android -arm64 -debug"