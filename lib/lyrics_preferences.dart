import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LyricsPreferences {
  static const autoKey = 'lyrics_auto_search_enabled';
  static String offsetKey(String path) => 'lyrics_offset_v1:$path';
  static Future<int> offset(String path) async =>
      (await SharedPreferences.getInstance()).getInt(offsetKey(path)) ?? 0;

  static Future<bool> adjust(BuildContext context, String path) async {
    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return false;
    var value = (prefs.getInt(offsetKey(path)) ?? 0).clamp(-5000, 5000).toInt();
    final selected = await showDialog<int>(context: context, builder: (context) =>
      StatefulBuilder(builder: (context, update) => AlertDialog(
        title: const Text('歌詞の同期タイミング'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${value > 0 ? "+" : ""}${(value / 1000).toStringAsFixed(1)} 秒'),
          const Text('プラスで早く、マイナスで遅く表示'),
          Slider(value: value.toDouble(), min: -5000, max: 5000, divisions: 100,
            onChanged: (v) => update(() => value = v.round())),
          TextButton(onPressed: () => update(() => value = 0), child: const Text('リセット')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('キャンセル')),
          FilledButton(onPressed: () => Navigator.pop(context, value), child: const Text('保存')),
        ],
      )));
    if (selected == null) return false;
    return prefs.setInt(offsetKey(path), selected);
  }

  static Future<void> showSettings(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    var enabled = prefs.getBool(autoKey) ?? false;
    final selected = await showDialog<bool>(context: context, builder: (context) =>
      StatefulBuilder(builder: (context, update) => AlertDialog(
        title: const Text('歌詞の自動検索'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          SwitchListTile(title: const Text('自動検索を希望する'), value: enabled,
            onChanged: (v) => update(() => enabled = v)),
          const Text('外部提供元は未接続です。ONでも通信や自動保存は行いません。'),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('キャンセル')),
          FilledButton(onPressed: () => Navigator.pop(context, enabled), child: const Text('保存')),
        ],
      )));
    if (selected != null) await prefs.setBool(autoKey, selected);
  }
}

/// Future provider integration: only an explicitly approved provider may be supplied.
/// This gate does not perform network requests or write lyrics.
class LyricsAutoSearchGate {
  final Set<String> _inFlight = {};
  final Map<String, DateTime> _retryAfter = {};
  Future<void> run(String path, {required bool providerApproved,
    required Future<bool> Function() attempt}) async {
    if (!providerApproved || _inFlight.contains(path)) return;
    if ((_retryAfter[path]?.isAfter(DateTime.now()) ?? false)) return;
    _inFlight.add(path);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(LyricsPreferences.autoKey) ?? false)) return;
      final found = await attempt();
      if (!found) _retryAfter[path] = DateTime.now().add(const Duration(hours: 24));
    } catch (_) {
      _retryAfter[path] = DateTime.now().add(const Duration(minutes: 15));
    } finally {
      _inFlight.remove(path);
    }
  }
}
