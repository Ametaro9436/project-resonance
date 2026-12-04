import 'package:flutter/material.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'lyrics_management_page.dart';
import 'lyrics_preferences.dart';
import 'lyrics_transfer.dart';

class PlayerSettingsPage extends StatefulWidget {
  const PlayerSettingsPage({super.key, required this.artworkBackground,
    required this.songs, required this.onPlay, required this.onBackgroundChanged});
  final bool artworkBackground;
  final List<SongModel> songs;
  final Future<void> Function(SongModel) onPlay;
  final Future<void> Function(bool) onBackgroundChanged;

  @override
  State<PlayerSettingsPage> createState() => _PlayerSettingsPageState();
}

class _PlayerSettingsPageState extends State<PlayerSettingsPage> {
  late bool _background = widget.artworkBackground;
  bool _busy = false;

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _transfer(bool restore) async {
    setState(() => _busy = true);
    try {
      if (restore) {
        final count = await LyricsTransfer.restore(context, widget.songs.map((s) => s.data).toSet());
        if (count != null) _message('$count 曲の歌詞を復元しました');
      } else {
        if (await LyricsTransfer.backup()) _message('バックアップを保存しました');
      }
    } catch (_) {
      _message(restore ? '復元できませんでした' : 'バックアップを保存できませんでした');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('設定')),
    body: SafeArea(child: ListView(children: [
      if (_busy) const LinearProgressIndicator(),
      const ListTile(title: Text('外観')),
      SwitchListTile(title: const Text('アルバムアート背景'), value: _background,
        onChanged: _busy ? null : (value) async {
          setState(() { _background = value; _busy = true; });
          try { await widget.onBackgroundChanged(value); }
          catch (_) { _message('設定を保存できませんでした'); }
          finally { if (mounted) setState(() => _busy = false); }
        }),
      const Divider(),
      const ListTile(title: Text('歌詞')),
      ListTile(leading: const Icon(Icons.library_music), title: const Text('歌詞管理'),
        subtitle: const Text('曲ごとの歌詞を確認・編集'),
        trailing: const Icon(Icons.chevron_right), enabled: !_busy,
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
          LyricsManagementPage(songs: widget.songs, onPlay: widget.onPlay)))),
      ListTile(leading: const Icon(Icons.search), title: const Text('自動検索設定'),
        enabled: !_busy, trailing: const Icon(Icons.chevron_right),
        onTap: () => LyricsPreferences.showSettings(context)),
      const Divider(),
      const ListTile(title: Text('バックアップ・復元')),
      ListTile(leading: const Icon(Icons.save_alt), title: const Text('歌詞をバックアップ'),
        subtitle: const Text('歌詞本文と音源のパスを含む JSON を選択した場所に保存'),
        enabled: !_busy, onTap: () => _transfer(false)),
      ListTile(leading: const Icon(Icons.restore), title: const Text('歌詞を復元'),
        subtitle: const Text('バックアップファイルを選択'),
        enabled: !_busy, onTap: () => _transfer(true)),
      const Divider(),
      const ListTile(title: Text('カスタマイズ・拡張機能')),
      ListTile(
        leading: const Icon(Icons.extension),
        title: const Text('プラグイン'),
        subtitle: const Text('自分だけの機能を追加する'),
        trailing: const Text('開発予定'),
        onTap: () => _message('現在開発中です。今後のアップデートで対応予定です。'),
      ),
      ListTile(
        leading: const Icon(Icons.palette),
        title: const Text('UIカスタマイズ'),
        subtitle: const Text('あなた好みの音楽プレーヤーへ'),
        trailing: const Text('開発予定'),
        onTap: () => _message('現在開発中です。今後のアップデートで対応予定です。'),
      ),
      const Divider(),
      const ListTile(title: Text('Tonexaについて')),
      ListTile(leading: const Icon(Icons.description_outlined),
        title: const Text('オープンソースライセンス'),
        trailing: const Icon(Icons.chevron_right), enabled: !_busy,
        onTap: () => showLicensePage(context: context, applicationName: 'Tonexa')),
    ])),
  );
}
