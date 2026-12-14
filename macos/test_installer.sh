#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
shasum -a 256 -c Bard-ZH-macOS.zip.sha256
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
steam="$HOME/Library/Application Support/Steam/steamapps"
lib="$tmp/外接 SSD"
game="$lib/steamapps/common/Bard Game"
contents="$game/TheBardsTaleTrilogy.app/Contents"
mkdir -p "$HOME/Desktop" "$steam" "$contents/Frameworks" "$contents/Resources/Data/il2cpp_data/Metadata"
touch "$contents/Frameworks/GameAssembly.dylib" "$contents/Resources/Data/il2cpp_data/Metadata/global-metadata.dat"
printf '"path" "%s"\n' "$lib" > "$steam/libraryfolders.vdf"
echo '"installdir" "Bard Game"' > "$lib/steamapps/appmanifest_843260.acf"
ditto -x -k Bard-ZH-macOS.zip "$tmp"
cd "$tmp/Bard-ZH-macOS"
[[ -x mod/繁體中文.command && -f mod/.doorstop_version ]]
echo 'touch launched' > mod/run_bepinex.sh
ln -s "$tmp" "$game/BepInEx"
if ./安裝繁體中文.command <<< '' > /dev/null; then exit 1; fi
unlink "$game/BepInEx"
mkdir -p "$game/BepInEx/plugins"
echo original > "$game/BepInEx/plugins/ZHLocalizer.dll"
touch "$game/BepInEx/plugins/Other.dll"
if ./安裝繁體中文.command <<< cancel > /dev/null; then exit 1; fi
[[ ! -d "$game/.bard-zh-install" ]]
printf '\nn\n' | ./安裝繁體中文.command > /dev/null
cmp mod/BepInEx/plugins/ZHLocalizer.dll "$game/BepInEx/plugins/ZHLocalizer.dll"
shortcut="$HOME/Desktop/冰城傳奇三部曲.command"
"$shortcut"
[[ -f "$game/launched" && -L "$game/GameAssembly.dylib" ]]
if ./安裝繁體中文.command <<< '' > /dev/null; then exit 1; fi
./移除繁體中文.command <<< '' > /dev/null
[[ ! -L "$shortcut" && ! -L "$game/GameAssembly.dylib" && ! -L "$game/TheBardsTaleTrilogy_Steam_Data" ]]
[[ -f "$game/BepInEx/plugins/Other.dll" && ! -f "$game/繁體中文.command" ]]
grep -qx original "$game/BepInEx/plugins/ZHLocalizer.dll"
touch "$shortcut"
printf "\nn\n" | ./安裝繁體中文.command "$game" > /dev/null
./移除繁體中文.command "$game" <<< "" > /dev/null
[[ -f "$shortcut" && ! -L "$shortcut" ]]
grep -qx original "$game/BepInEx/plugins/ZHLocalizer.dll"
echo PASS
