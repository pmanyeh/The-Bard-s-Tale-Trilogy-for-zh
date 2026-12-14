# 冰城傳奇三部曲 Steam macOS 繁體中文化

適用於 Steam 843260 的 Intel x64 Unity 2018.4.36f1 版。Apple Silicon 需要 Rosetta。先開啟 Steam 並登入，再把 Bard-ZH-macOS.zip 解壓到 TheBardsTaleTrilogy.app 所在的資料夾。若已安裝其他 BepInEx 模組，請先備份並合併設定。

雙擊「繁體中文.command」啟動。初次需連網取得 Unity 程式庫並建立 interop，可能需要數分鐘。直接透過 Steam 原本的「開始遊戲」仍可執行原版。兩種啟動方式共用遊戲設定和存檔。

啟動腳本會建立 GameAssembly.dylib 和 TheBardsTaleTrilogy_Steam_Data 兩個符號連結，並只對這次啟動設定 ROSETTA_DISABLE_AOT=1。可在 BepInEx/LogOutput.log 確認翻譯和字型載入。遊戲語言請選 English，中文化使用英文欄位。

## 重新打包

安裝 .NET 8 SDK，先用 BepInEx 793 執行遊戲產生 interop，再執行 `./macos/build.sh`。非預設安裝位置可傳入遊戲資料夾作為第一個參數。腳本使用遊戲旁的 dotnet、BepInEx/core 和 BepInEx/interop 編譯，從 v1.0.1 取用字型和翻譯，修正多行格式，並用本機編譯的 DLL 取代發行版 DLL。輸出不包含遊戲、interop 或快取。
