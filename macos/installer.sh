#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd -P)"
steam="$HOME/Library/Application Support/Steam"
app=TheBardsTaleTrilogy.app
launcher=繁體中文.command
shortcut="$HOME/Desktop/冰城傳奇三部曲.command"
state=.bard-zh-install
action=$1

fail() { echo "錯誤：$*" >&2; exit 1; }
exists() { [[ -e "$1" || -L "$1" ]]; }
valid_game() {
    [[ -f "$1/$app/Contents/Frameworks/GameAssembly.dylib" &&
       -f "$1/$app/Contents/Resources/Data/il2cpp_data/Metadata/global-metadata.dat" ]]
}
detect() {
    local lib manifest folder
    while IFS= read -r lib; do
        manifest="$lib/steamapps/appmanifest_843260.acf"
        [[ -f "$manifest" ]] || continue
        folder=$(awk -F'"' '$2=="installdir" {print $4; exit}' "$manifest")
        if [[ -n "$folder" ]] && valid_game "$lib/steamapps/common/$folder"; then
            game="$lib/steamapps/common/$folder"
            return
        fi
    done < <(echo "$steam"
        if [[ -f "$steam/steamapps/libraryfolders.vdf" ]]; then
            awk -F'"' '$2=="path" {print $4}' "$steam/steamapps/libraryfolders.vdf"
        fi)
}

echo '冰城傳奇三部曲 Steam 繁體中文化'
game=${2:-}
if [[ -z "$game" ]]; then detect; fi
if [[ -z "$game" ]]; then
    echo "找不到 Steam 遊戲，請選擇 $app 所在的資料夾。"
    game=$(osascript -e 'POSIX path of (choose folder with prompt "選擇冰城傳奇三部曲遊戲資料夾")')
fi
valid_game "$game" || fail "找不到遊戲必要檔案：$game"
cd -P "$game"
echo "遊戲位置：$PWD"
[[ -w . ]] || fail '無法寫入遊戲目錄。'
[[ ! -L "$state" ]] || fail '備份目錄不可為符號連結。'
if [[ "$action" == install ]]; then
    if [[ $(sysctl -n hw.optional.arm64 2>/dev/null || true) == 1 ]]; then
        arch -x86_64 /usr/bin/true || fail '請先安裝 Rosetta。'
    fi
    [[ -f "$root/mod/$launcher" && -f "$root/mod/BepInEx/plugins/ZHLocalizer.dll" ]] ||
        fail '請完整解壓縮 ZIP。'
    [[ -z $(find "$root/mod" -type l -print) ]] || fail '套件含非預期的符號連結。'
    if exists "$state"; then fail '已安裝或有未完成的安裝，請先執行移除再更新。'; fi
    echo '將安裝以下檔案，* 表示會先備份同名檔案。'
elif [[ "$action" == remove && -f "$state/files" && ! -L "$state/files" ]]; then
    echo '將移除以下套件檔案並還原備份，修改過的檔案會另外保留。'
else
    fail '找不到自動安裝紀錄。'
fi

# Never follow a symlink into another directory when copying or restoring.
check_path() {
    local part="$1"
    case "/$part/" in *//*|*/../*|*/./*|*/.bard-zh-install/*) fail "異常路徑：$part";; esac
    while :; do
        [[ ! -L "$part" ]] || fail "路徑含符號連結：$part"
        [[ "$part" == */* ]] || break
        part=${part%/*}
        if exists "$part" && [[ ! -d "$part" ]]; then fail "無法建立目錄：$part"; fi
    done
    [[ ! -d "$1" ]] || fail "同名目錄：$1"
}
list_files() {
    if [[ "$action" == install ]]; then
        (cd "$root/mod" && find . -type f ! -name .DS_Store | sed 's|^./||')
    else
        cat "$state/files"
    fi
}
files=$(list_files)
while IFS= read -r file; do
    [[ -n "$file" ]] || continue
    check_path "$file"
    if [[ "$action" == remove ]]; then
        (cd "$state" && check_path "original/$file")
    fi
    if [[ "$action" == install && -f "$file" ]]; then echo "* $file"; else echo "  $file"; fi
done <<< "$files"
echo '請先關閉遊戲。按 Enter 確認，Ctrl+C 取消。'
read -r answer
[[ -z "$answer" ]] || exit 1

if [[ "$action" == install ]]; then
    mkdir "$state"
    : > "$state/files"
    trap 'echo "安裝中斷，請執行移除以還原。"' ERR
    while IFS= read -r file; do
        parent=${file%/*}
        if [[ "$parent" != "$file" ]]; then mkdir -p "$parent"; fi
        if [[ -f "$file" ]]; then
            mkdir -p "$(dirname "$state/original/$file")"
            mv "$file" "$state/original/$file"
        fi
        printf '%s\n' "$file" >> "$state/files"
        cp -p "$root/mod/$file" "$file"
    done <<< "$files"
    chmod +x "$launcher" run_bepinex.sh
    # Remember which links existed before the first launch.
    for link in GameAssembly.dylib TheBardsTaleTrilogy_Steam_Data; do
        if ! exists "$link"; then touch "$state/$link"; fi
    done
    trap - ERR
    if [[ -d "$HOME/Desktop" ]] && ! exists "$shortcut" && ln -s "$PWD/$launcher" "$shortcut"; then
        touch "$state/desktop"
        echo "已建立桌面捷徑：$shortcut"
    fi
    echo "已安裝。請登入 Steam，遊戲語言選 English。首次啟動需連網，可能需要數分鐘。"
    read -r -p '立即啟動？[y/N] ' answer || exit 0
    if [[ "$answer" == [yY] ]]; then exec "./$launcher"; fi
    exit 0
fi

archive=$(mktemp -d "$PWD/Bard-ZH-removed.XXXXXX")
while IFS= read -r file; do
    [[ -n "$file" ]] || continue
    if [[ -f "$file" ]]; then
        mkdir -p "$(dirname "$archive/$file")"
        mv "$file" "$archive/$file"
    fi
    if [[ -f "$state/original/$file" ]]; then
        mv "$state/original/$file" "$file"
    fi
done <<< "$files"
remove_link() {
    if [[ -f "$state/$1" && -L "$2" && $(readlink "$2") == "$3" ]]; then unlink "$2"; fi
}
remove_link desktop "$shortcut" "$PWD/$launcher"
remove_link GameAssembly.dylib GameAssembly.dylib "$app/Contents/Frameworks/GameAssembly.dylib"
remove_link TheBardsTaleTrilogy_Steam_Data TheBardsTaleTrilogy_Steam_Data "$app/Contents/Resources/Data"
mv "$state" "$archive/record"
echo "已移除並還原原檔。移出的檔案保留在 ${archive}，確認後可自行刪除。"
