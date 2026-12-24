using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using BepInEx;
using HarmonyLib;
using TMPro;

namespace ZHLocalizer
{
    // ==========================================================
    // 謎題答案中英雙答：輸入正規化
    // ----------------------------------------------------------
    // 遊戲地圖腳本以 MatchWord 比對玩家輸入與 SCRIPTSTRING 值。
    // 翻譯檔中答案槽位保留英文標準答案（攻略相容），
    // 本模組在遊戲讀取輸入框文字時，把已知的中文答案
    // （riddle_answers.csv）正規化為英文標準答案，
    // 使中、英文輸入皆可通過。英文輸入不分大小寫，
    // 且忽略空白（如 SKULLTAVERN / SKULL TAVERN 皆可）。
    //
    // 啟用方式：
    //   1. 將本檔加入 ZHLocalizer 專案（SDK 專案會自動包含 *.cs）
    //   2. Plugin.Load() 中 Harmony.CreateAndPatchAll(typeof(Hooks));
    //      之後加一行： Harmony.CreateAndPatchAll(typeof(RiddleHooks));
    //   3. riddle_answers.csv 與 btr_localization_zh.txt 一併
    //      放在 BepInEx/plugins/（與 Plugin.dll 同目錄）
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

        // Diagnostic only: log game methods that look like the riddle
        // word matcher, so a future version can patch it precisely.
        public static void LogMatchWordCandidates()
        {
            try
            {
                foreach (var asm in AppDomain.CurrentDomain.GetAssemblies())
                {
                    Type[] types;
                    try { types = asm.GetTypes(); }
                    catch { continue; }
                    foreach (var t in types)
                    {
                        foreach (var m in t.GetMethods(
                            BindingFlags.Public | BindingFlags.NonPublic |
                            BindingFlags.Instance | BindingFlags.Static |
                            BindingFlags.DeclaredOnly))
                        {
                            if (m.Name.IndexOf("MatchWord", StringComparison.OrdinalIgnoreCase) >= 0)
                                Plugin.Logger?.LogInfo($"[Riddle] MatchWord candidate: {t.FullName}.{m.Name}");
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                Plugin.Logger?.LogWarning("[Riddle] MatchWord scan failed: " + ex.Message);
            }
        }
    }

    public class RiddleHooks
    {
        // 遊戲讀取輸入框文字進行 MatchWord 比對時，正規化答案。
        // 僅當輸入恰為已知謎題答案變體時才替換，其餘輸入原樣通過。
        [HarmonyPatch(typeof(TMP_InputField), "text", MethodType.Getter)]
        [HarmonyPostfix]
        public static void TMP_InputField_get_text_Postfix(ref string __result)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(__result)) return;
                string normalized = RiddleAnswers.Normalize(__result);
                if (!string.Equals(normalized, __result, StringComparison.Ordinal))
                {
                    Plugin.Logger?.LogInfo($"[Riddle] input '{__result}' normalized to '{normalized}'");
                    __result = normalized;
                }
            }
            catch (Exception ex)
            {
                Plugin.Logger?.LogWarning("[Riddle] normalize failed: " + ex.Message);
            }
        }
    }
}
