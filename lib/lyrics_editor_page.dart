import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'lyrics_database.dart';
import 'lyrics_transfer.dart';
import 'local_lyrics.dart';

Future<bool?> openLyricsEditor(
  BuildContext context, {
  required String path,
  required String title,
}) => Navigator.of(context).push<bool>(
  MaterialPageRoute(builder: (_) => LyricsEditorPage(path: path, title: title)),
);

Future<bool> showSongLyricsActions(
  BuildContext context, {
  required String path,
  required String title,
}) async {
  final edit = await showModalBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: ListTile(
        leading: const Icon(Icons.edit_outlined),
        title: const Text('歌詞を編集'),
        onTap: () => Navigator.of(sheetContext).pop(true),
      ),
    ),
  );
  if (edit != true || !context.mounted) return false;
  return await openLyricsEditor(context, path: path, title: title) == true;
}

class LyricsEditorPage extends StatefulWidget {
  const LyricsEditorPage({super.key, required this.path, required this.title});
  final String path;
  final String title;

  @override
  State<LyricsEditorPage> createState() => _LyricsEditorPageState();
}

class _LyricsEditorPageState extends State<LyricsEditorPage> {
  final _text = TextEditingController();
  bool _busy = true;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final lyrics = await LyricsDatabase.instance.load(widget.path)
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      _text.text = lyrics == null ? '' : lyrics.lines.isEmpty ? lyrics.text :
          lyrics.lines.map((line) {
            final ms = line.time.inMilliseconds;
            final min = (ms ~/ 60000).toString().padLeft(2, '0');
            final sec = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
            final frac = (ms % 1000).toString().padLeft(3, '0');
            return '[$min:$sec.$frac]${line.text}';
          }).join('\n');
      setState(() => _ready = true);
    } catch (_) {
      _message('歌詞を読み込めませんでした');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final result = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['lrc', 'txt']);
      final file = result.isEmpty ? null : result.single;
      if (file == null || !mounted) return;
      final path = file.path;
      if (path == null) throw const FormatException();
      final raw = await LyricsTransfer.readUtf8File(
        File(path), LocalLyricsLoader.maxBytes,
      );
      if (mounted) setState(() => _text.text = raw.replaceFirst(RegExp(r'^\uFEFF'), ''));
    } catch (_) {
      _message('UTF-8のLRCまたはTXTを読み込めませんでした');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final synced = LocalLyrics.parse(_text.text).lines.isNotEmpty;
      final title = widget.title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();
      final name = title.isEmpty ? 'lyrics' : title;
      final saved = await LyricsTransfer.saveFile('$name.${synced ? "lrc" : "txt"}', _text.text, 'text/plain');
      if (saved) _message('歌詞ファイルを保存しました');
    } catch (_) {
      _message('歌詞をエクスポートできませんでした');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish({bool restore = false}) async {
    final empty = LocalLyrics.parse(_text.text).text.isEmpty;
    if (restore || empty) {
      final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
        title: Text(restore ? '元の歌詞に戻す' : '歌詞を非表示にする'),
        content: Text(restore ? '保存した編集内容を削除します。音楽ファイルは変更しません。' : '元の歌詞を残したまま非表示にします。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('キャンセル')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('実行')),
        ],
      ));
      if (!mounted || confirmed != true) return;
    }
    setState(() => _busy = true);
    try {
      if (restore) {
        await LyricsDatabase.instance.delete(widget.path);
      } else {
        await LyricsDatabase.instance.save(widget.path, empty ? '' : _text.text, source: 'manual');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      _message('歌詞を保存できませんでした');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('歌詞編集'), actions: [
      TextButton(onPressed: _busy || !_ready ? null : () => _finish(), child: const Text('保存')),
    ]),
    body: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
      Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      const Text('編集はアプリ内だけに保存されます。利用権限のある歌詞を使用してください。'),
      if (_busy) const LinearProgressIndicator(),
      Expanded(child: TextField(controller: _text, enabled: !_busy && _ready, expands: true, maxLines: null, minLines: null,
        textAlignVertical: TextAlignVertical.top, onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '[00:05.000] テスト行'))),
      Text(LocalLyrics.parse(_text.text).lines.isNotEmpty ? '同期歌詞' : _text.text.trim().isEmpty ? '歌詞なし' : '非同期歌詞'),
      Wrap(spacing: 8, children: [
        TextButton(onPressed: _busy || !_ready ? null : _import, child: const Text('歌詞ファイルを読み込む')),
        TextButton(onPressed: _busy || !_ready ? null : () => setState(() => _text.text = LocalLyrics.parse(_text.text).text), child: const Text('同期解除')),
        TextButton(onPressed: _busy || !_ready ? null : _export, child: const Text('歌詞ファイルを保存')),
        TextButton(onPressed: _busy || !_ready ? null : () => setState(_text.clear), child: const Text('空にする')),
        TextButton(onPressed: _busy || !_ready ? null : () => _finish(restore: true), child: const Text('元に戻す')),
      ]),
    ]))),
  );
}
