#!/bin/bash
set -eu
script=$0
if [[ -L "$script" ]]; then script=$(readlink "$script"); fi
cd "$(dirname "$script")"
app=TheBardsTaleTrilogy.app
data="$app/Contents/Resources/Data"
link=TheBardsTaleTrilogy_Steam_Data
export BEPINEX_GAME_ASSEMBLY_PATH="$PWD/$app/Contents/Frameworks/GameAssembly.dylib"
if [[ ! -f "$BEPINEX_GAME_ASSEMBLY_PATH" || ! -f "$data/il2cpp_data/Metadata/global-metadata.dat" ]]; then
    echo "請把中文化套件放在 TheBardsTaleTrilogy.app 旁。"
    exit 1
fi
ensure_link() {
local link="$1" data="$2"
if [[ ! -e "$link" && ! -L "$link" ]]; then
    ln -s "$data" "$link"
elif [[ ! "$link" -ef "$data" ]]; then
    echo "$link 已存在且指向其他位置，已停止啟動。"
    exit 1
fi
}
ensure_link "$link" "$data"
ensure_link GameAssembly.dylib "$app/Contents/Frameworks/GameAssembly.dylib"
# Rosetta AOT skips Unity callbacks needed by the IL2CPP chainloader.
export ROSETTA_DISABLE_AOT=1
export SteamAppId=843260 SteamGameId=843260
exec /bin/sh ./run_bepinex.sh "./$app" "$@"
