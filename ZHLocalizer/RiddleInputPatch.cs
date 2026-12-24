using System;
using System.Collections.Generic;
using System.IO;
using BepInEx;
using HarmonyLib;

namespace ZHLocalizer
{
    // ==========================================================
    // 謎題答案中英雙答：輸入正規化
    // ----------------------------------------------------------
    // 遊戲地圖腳本以 MatchWord 比對玩家輸入與 SCRIPTSTRING 值。
    // 翻譯檔中答案槽位保留英文標準答案（攻略相容），
    // 本模組精準攔截 BardsTale.PlayerState_Script.OnInput(string)，
    // 在玩家送出腳本謎題／對話輸入時，把已知的中文答案
    // （riddle_answers.csv）正規化為英文標準答案，
    // 使中、英文輸入皆可通過，且完全不影響創角取名、存檔命名
    // 或其他 UI 輸入框。英文輸入不分大小寫且忽略空白
    // （如 SKULLTAVERN / SKULL TAVERN 皆可）。
    //
    // 啟用方式：
    //   1. 將本檔加入 ZHLocalizer 專案（SDK 專案會自動包含 *.cs）
    //   2. Plugin.Load() 中呼叫 RiddleAnswers.EnsureLoaded() 並
    //      Harmony.CreateAndPatchAll(typeof(RiddleHooks))
    //   3. riddle_answers.csv 與 btr_localization_zh.txt 一併
    //      放在 BepInEx/plugins/（與 ZHLocalizer.dll 同目錄）
    // ==========================================================
    public static class RiddleAnswers
    {
        // variant (upper-cased, spaces removed) -> canonical English answer
        private static Dictionary<string, string> _map = null;

        private static string Key(string s)
        {
            return s.Trim().Replace(" ", "").Replace("\t", "").ToUpperInvariant();
        }

        public static void EnsureLoaded()
        {
            if (_map != null) return;
            _map = new Dictionary<string, string>();
            try
            {
                string path = Path.Combine(Paths.PluginPath, "riddle_answers.csv");
                if (!File.Exists(path))
                {
                    Plugin.Logger?.LogWarning("riddle_answers.csv not found; riddle dual-answer disabled.");
                    return;
                }
                foreach (var raw in File.ReadAllLines(path))
                {
                    var line = raw.Trim();
                    if (line.Length == 0 || line.StartsWith("#")) continue;
                    int comma = line.IndexOf(',');
                    if (comma <= 0) continue;
                    string canonical = line.Substring(0, comma).Trim();
                    if (canonical.Length == 0) continue;
                    // English canonical itself (case/space-insensitive)
                    _map[Key(canonical)] = canonical;
                    string rest = line.Substring(comma + 1);
                    foreach (var v in rest.Split('|'))
                    {
                        var variant = v.Trim();
                        if (variant.Length == 0) continue;
                        // First mapping wins: multi-slot questions list
                        // variants under each canonical; any slot passes.
                        string k = Key(variant);
                        if (!_map.ContainsKey(k)) _map[k] = canonical;
                    }
                }
                Plugin.Logger?.LogInfo($"Loaded {_map.Count} riddle answer variants (dual ZH/EN).");
            }
            catch (Exception ex)
            {
                Plugin.Logger?.LogError("Failed to load riddle_answers.csv: " + ex);
            }
        }

        // Returns canonical English answer if input is a known variant,
        // otherwise returns input unchanged.
        public static string Normalize(string input)
        {
            if (string.IsNullOrWhiteSpace(input)) return input;
            EnsureLoaded();
            if (_map == null || _map.Count == 0) return input;
            string k = Key(input);
            return _map.TryGetValue(k, out var canonical) ? canonical : input;
        }
    }

    public class RiddleHooks
    {
        // 精準攔截地圖腳本的文字輸入回呼（PlayerState_Script.OnInput），
        // 只在玩家送出腳本謎題／對話輸入時觸發一次，不影響創角取名或存檔命名。
        [HarmonyPatch(typeof(BardsTale.PlayerState_Script), nameof(BardsTale.PlayerState_Script.OnInput))]
        [HarmonyPrefix]
        public static void PlayerState_Script_OnInput_Prefix(ref string __0)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(__0)) return;
                string normalized = RiddleAnswers.Normalize(__0);
                if (!string.Equals(normalized, __0, StringComparison.Ordinal))
                {
                    Plugin.Logger?.LogInfo($"[Riddle] input '{__0}' normalized to '{normalized}'");
                    __0 = normalized;
                }
            }
            catch (Exception ex)
            {
                Plugin.Logger?.LogWarning("[Riddle] normalize failed: " + ex.Message);
            }
        }
    }
}
