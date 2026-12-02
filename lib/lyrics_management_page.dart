import 'package:flutter/material.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

import 'lyrics_database.dart';
import 'artwork_image_cache.dart';

enum _Status { unknown, synced, plain, missing, error }

class LyricsManagementPage extends StatefulWidget {
  const LyricsManagementPage({super.key, required this.songs, required this.onPlay});
  final Future<void> Function(SongModel) onPlay;
  final List<SongModel> songs;

  @override
  State<LyricsManagementPage> createState() => _LyricsManagementPageState();
}

class _LyricsManagementPageState extends State<LyricsManagementPage> {
  final _status = <String, _Status>{};
  final _search = TextEditingController();
  bool _scanning = false;
  bool _cancel = false;
  int _processed = 0;
  int _total = 0;
  int _category = 0;
  String? _group;
  _Status? _filter;

  bool _restoring = true;
  bool _openingSong = false;
  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    if (mounted) setState(() => _restoring = true);
    try {
      final results = await LyricsDatabase.instance.scanResults();
      if (!mounted) return;
      setState(() {
        _status.clear();
        for (final entry in results.entries) {
          _status[entry.key] = _Status.values.firstWhere(
            (value) => value.name == entry.value, orElse: () => _Status.unknown);
        }
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存済みスキャン結果を読み込めませんでした')));
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  void dispose() {
    _cancel = true;
    _search.dispose();
    super.dispose();
  }

  _Status _of(SongModel song) => _status[song.data] ?? _Status.unknown;

  String _label(_Status status) => switch (status) {
    _Status.unknown => '未確認',
    _Status.synced => '同期歌詞',
    _Status.plain => '非同期歌詞',
    _Status.missing => '歌詞なし',
    _Status.error => '確認失敗',
  };

  Color _color(_Status status) => switch (status) {
    _Status.synced => const Color(0xFFCBB8FF),
    _Status.missing => const Color(0xFFE9B65C),
    _Status.error => Colors.redAccent,
    _ => Colors.white70,
  };

  Future<void> _scan(List<SongModel> songs) async {
    if (_restoring || _scanning || songs.isEmpty) return;
    setState(() {
      _scanning = true;
      _cancel = false;
      _processed = 0;
      _total = songs.length;
    });
    for (final song in songs) {
      if (!mounted || _cancel) break;
      _Status result;
      try {
        final lyrics = await LyricsDatabase.instance.load(song.data)
            .timeout(const Duration(seconds: 12));
        result = lyrics == null || lyrics.text.isEmpty
            ? _Status.missing
            : lyrics.lines.isEmpty ? _Status.plain : _Status.synced;
      } catch (_) {
        result = _Status.error;
      }
      if (!mounted || _cancel) break;
      setState(() {
        _status[song.data] = result;
        _processed++;
      });
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    if (mounted) setState(() => _scanning = false);
  }

  String _groupKey(SongModel song) => _category == 1
      ? '${song.albumId ?? song.album ?? ''}|${song.album ?? ''}'
      : song.artist ?? 'アーティスト不明';

  Widget _count(_Status status) {
    final count = widget.songs.where((song) => _of(song) == status).length;
    return Expanded(child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() { _filter = _filter == status ? null : status; _group = null; }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
        decoration: BoxDecoration(
          color: _filter == status ? const Color(0xFF594773) : Colors.white.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Text('$count', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _color(status))),
          Text(_label(status), style: const TextStyle(fontSize: 11)),
        ]),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visible = widget.songs.where((song) {
      if (_filter != null && _of(song) != _filter) return false;
      if (_group != null && _groupKey(song) != _group) return false;
      return '${song.title} ${song.album ?? ''} ${song.artist ?? ''}'.toLowerCase().contains(query);
    }).toList();
    final groups = <String, List<SongModel>>{};
    if (_category != 0 && _group == null) {
      for (final song in visible) {
        groups.putIfAbsent(_groupKey(song), () => []).add(song);
      }
    }
    final entries = groups.entries.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('歌詞管理'), backgroundColor: const Color(0xFF30243E)),
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF30243E), Color(0xFF222030), Color(0xFF171C29)],
        )),
        child: SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.all(12), child: Row(children: [
            _count(_Status.synced), const SizedBox(width: 6),
            _count(_Status.plain), const SizedBox(width: 6),
            _count(_Status.missing),
          ])),
          Text('未確認: ${widget.songs.where((s) => _of(s) == _Status.unknown).length} 曲  /  確認失敗: ${widget.songs.where((s) => _of(s) == _Status.error).length} 曲'),
          Padding(padding: const EdgeInsets.all(12), child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '曲名・アルバム・アーティスト', border: OutlineInputBorder()),
          )),
          Wrap(spacing: 8, children: List.generate(3, (i) => ChoiceChip(
            label: Text(['楽曲', 'アルバム', 'アーティスト'][i]),
            selected: _category == i,
            onSelected: (_) => setState(() { _category = i; _group = null; }),
          ))),
          if (_filter != null) TextButton(onPressed: () => setState(() => _filter = null), child: Text('${_label(_filter!)} の絞り込みを解除')),
          if (_group != null) ListTile(leading: const Icon(Icons.arrow_back), title: const Text('一覧へ戻る'), onTap: () => setState(() => _group = null)),
          Expanded(child: visible.isEmpty ? const Center(child: Text('該当する楽曲がありません')) : ListView.builder(
            itemCount: _category != 0 && _group == null ? entries.length : visible.length,
            itemBuilder: (context, i) {
              if (_category != 0 && _group == null) {
                final entry = entries[i];
                final first = entry.value.first;
                return ListTile(
                  leading: Icon(_category == 1 ? Icons.album : Icons.person),
                  title: Text(_category == 1 ? first.album ?? 'アルバム不明' : entry.key),
                  subtitle: Text('${entry.value.length} 曲'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => setState(() => _group = entry.key),
                );
              }
              final song = visible[i];
              final status = _of(song);
              return ListTile(
                leading: SizedBox(width: 44, height: 44, child: CachedArtworkWidget(
                  id: song.albumId ?? song.id,
                  type: song.albumId == null ? ArtworkType.AUDIO : ArtworkType.ALBUM,
                  nullArtworkWidget: const Icon(Icons.music_note),
                )),
                onTap: _openingSong || _scanning || _restoring ? null : () async {
                  setState(() => _openingSong = true);
                  try { await widget.onPlay(song); } finally {
                    if (mounted) { await _restore(); if (mounted) setState(() => _openingSong = false); }
                  }
                },
                title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${song.artist ?? ''} ・ ${_label(status)}', style: TextStyle(color: _color(status))),
                trailing: IconButton(icon: const Icon(Icons.refresh), tooltip: 'この曲を再確認', onPressed: _scanning || _restoring ? null : () => _scan([song])),
              );
            },
          )),
          if (_restoring) const LinearProgressIndicator(),
          if (_scanning) ...[
            LinearProgressIndicator(value: _total == 0 ? null : _processed / _total),
            Text('$_processed / $_total 曲'),
          ],
          Padding(padding: const EdgeInsets.all(12), child: FilledButton.icon(
            onPressed: _restoring ? null : _scanning ? () => setState(() => _cancel = true) : () => _scan(widget.songs),
            icon: Icon(_scanning ? Icons.stop : Icons.manage_search),
            label: Text(_scanning ? 'スキャンを停止' : 'ライブラリの歌詞をスキャン'),
          )),
        ])),
      ),
    );
  }
}
