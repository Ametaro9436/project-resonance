import 'package:flutter/material.dart';
import 'lyrics_database.dart';
import 'local_lyrics.dart';

class LyricsCandidate {
  const LyricsCandidate(this.title, this.artist, this.album, this.raw);
  final String title, artist, album, raw;
  bool get synced => LocalLyrics.parse(raw).lines.isNotEmpty;
}

abstract class LyricsSearchProvider {
  String get name;
  Future<List<LyricsCandidate>> search(String title, String artist, String album);
}

class DemoLyricsProvider implements LyricsSearchProvider {
  @override
  String get name => 'テストデータ（外部通信なし）';
  @override
  Future<List<LyricsCandidate>> search(String title, String artist, String album) async {
    if (title.trim().isEmpty) return [];
    return [
      LyricsCandidate(title, artist, album, '[00:00.000] テスト開始\n[00:05.000] 光が差し込む\n[00:10.000] 新しい一日'),
      LyricsCandidate(title, artist, album, '非同期テスト開始\n光が差し込む\n新しい一日'),
    ];
  }
}

class LyricsSearchPage extends StatefulWidget {
  const LyricsSearchPage({super.key, required this.path, required this.title, required this.artist, required this.album, this.provider});
  final String path, title, artist, album;
  final LyricsSearchProvider? provider;
  @override
  State<LyricsSearchPage> createState() => _LyricsSearchPageState();
}

class _LyricsSearchPageState extends State<LyricsSearchPage> {
  late final _title = TextEditingController(text: widget.title);
  late final _artist = TextEditingController(text: widget.artist);
  late final _album = TextEditingController(text: widget.album);
  late final LyricsSearchProvider _provider = widget.provider ?? DemoLyricsProvider();
  List<LyricsCandidate> _results = [];
  bool _busy = false, _searched = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _album.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; _results = []; _searched = false; });
    try {
      final results = await _provider.search(_title.text.trim(), _artist.text.trim(), _album.text.trim()).timeout(const Duration(seconds: 15));
      if (mounted) setState(() { _results = results; _searched = true; });
    } catch (_) {
      if (mounted) setState(() => _error = '検索できませんでした。再試行してください。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview(LyricsCandidate candidate) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(candidate.synced ? '同期歌詞のプレビュー' : '非同期歌詞のプレビュー'),
      content: SingleChildScrollView(child: Text('提供元: ${_provider.name}\n\n${candidate.raw}\n\n現在の保存歌詞を上書きします。音楽ファイルは変更しません。')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('キャンセル')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('この歌詞を保存')),
      ],
    ));
    if (!mounted || confirmed != true || _busy) return;
    setState(() => _busy = true);
    try {
      await LyricsDatabase.instance.save(widget.path, candidate.raw, source: _provider.name);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() { _busy = false; _error = '保存できませんでした。'; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('歌詞検索')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Text(_provider.name, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      TextField(controller: _title, enabled: !_busy, decoration: const InputDecoration(labelText: '曲名')),
      TextField(controller: _artist, enabled: !_busy, decoration: const InputDecoration(labelText: 'アーティスト')),
      TextField(controller: _album, enabled: !_busy, decoration: const InputDecoration(labelText: 'アルバム')),
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: _busy ? null : _search, icon: const Icon(Icons.search), label: const Text('検索')),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
      if (_searched) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('${_results.length} 件の候補')),
      for (final candidate in _results) Card(child: ListTile(
        enabled: !_busy,
        title: Text(candidate.title),
        subtitle: Text('${candidate.artist} / ${candidate.album}\n${candidate.synced ? "同期歌詞" : "非同期歌詞"}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _busy ? null : () => _preview(candidate),
      )),
    ])),
  );
}
