import 'package:flutter/material.dart';
import 'local_lyrics.dart';
import 'lyrics_database.dart';
import 'lyrics_preferences.dart';

class LyricsPanel extends StatefulWidget {
  const LyricsPanel({super.key, required this.path, required this.positions, required this.onClose, this.onDiagnostic, this.fullScreen = false, this.currentPosition, this.reloadToken = 0, this.onSearch, this.onGoogleSearch});
  final VoidCallback? onSearch;
  final VoidCallback? onGoogleSearch;
  final int reloadToken;
  final bool fullScreen;
  final String path;
  final Stream<Duration> positions;
  final Duration Function()? currentPosition;
  final VoidCallback onClose;
  final void Function(Map<String, Object?>)? onDiagnostic;

  @override
  State<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends State<LyricsPanel> {
  late Future<LocalLyrics?> _lyrics;
  final ScrollController _scroll = ScrollController();
  int _lastIndex = -2;
  int _generation = 0;
  double _lastWidth = -1;
  List<double> _offsets = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<LocalLyrics?> _loadWithOffset(String path, void Function(Map<String, Object?>) diagnostic) async {
    final lyrics = await LyricsDatabase.instance.load(path, onDiagnostic: diagnostic);
    if (lyrics == null || lyrics.lines.isEmpty) return lyrics;
    int offset = 0;
    try { offset = await LyricsPreferences.offset(path); } catch (_) {}
    if (offset == 0) return lyrics;
    return LocalLyrics(lyrics.text, List.unmodifiable(lyrics.lines.map((line) => LyricLine(line.time - Duration(milliseconds: offset), line.text))));
  }

  void _load() {
    final generation = ++_generation;
    _lastIndex = -2;
    _lastWidth = -1;
    _offsets = const [];
    _lyrics = _loadWithOffset(widget.path, (fields) {
      if (mounted && generation == _generation) widget.onDiagnostic?.call(fields);
    }).timeout(const Duration(seconds: 12), onTimeout: () => null);
  }

  @override
  void didUpdateWidget(covariant LyricsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path || oldWidget.reloadToken != widget.reloadToken) _load();
    if (oldWidget.fullScreen != widget.fullScreen) _lastWidth = -1;
  }

  @override
  void dispose() {
    _generation++;
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.fullScreen ? null : widget.onClose,
      child: FutureBuilder<LocalLyrics?>(
        future: _lyrics,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final lyrics = snapshot.data;
          if (lyrics == null || lyrics.text.isEmpty) {
            if (widget.onGoogleSearch == null && widget.onSearch == null) {
              return const Center(child: Text('歌詞が見つかりません'));
            }
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('歌詞が見つかりません'),
                    if (widget.onGoogleSearch != null)
                      FilledButton.icon(
                        onPressed: widget.onGoogleSearch,
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Googleで歌詞を検索'),
                      ),
                    if (widget.onSearch != null)
                      FilledButton.icon(
                        onPressed: widget.onSearch,
                        icon: const Icon(Icons.search),
                        label: const Text('アプリ内歌詞検索（テスト）'),
                      ),
                    TextButton.icon(
                      onPressed: () => setState(_load),
                      icon: const Icon(Icons.refresh),
                      label: const Text('端末内の歌詞を再確認'),
                    ),
                    Text(
                      'お好みの方法で歌詞を探せます。',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          }
          if (lyrics.lines.isEmpty) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Text(lyrics.text, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, height: 1.6)),
            );
          }
          return LayoutBuilder(builder: (context, constraints) {
            final fontSize = widget.fullScreen ? 24.0 : 17.0;
            final style = TextStyle(fontSize: fontSize, height: 1.45);
            final scaler = MediaQuery.textScalerOf(context);
            final direction = Directionality.of(context);
            final width = (constraints.maxWidth - 24).clamp(1.0, double.infinity).toDouble();
            if (_lastWidth != width || _offsets.length != lyrics.lines.length + 1) {
              _lastWidth = width;
              _lastIndex = -2;
              final offsets = <double>[0];
              for (final line in lyrics.lines) {
                final painter = TextPainter(
                  text: TextSpan(text: line.text, style: style.copyWith(fontWeight: FontWeight.bold)),
                  textDirection: direction, textScaler: scaler,
                )..layout(maxWidth: width);
                final height = (painter.height + 24).clamp(widget.fullScreen ? 96.0 : 64.0, double.infinity).toDouble();
                painter.dispose();
                offsets.add(offsets.last + height);
              }
              _offsets = offsets;
            }
            return StreamBuilder<Duration>(
              stream: widget.positions,
              initialData: widget.currentPosition?.call(),
              builder: (context, position) {
                final active = lyrics.activeIndex(position.data ?? Duration.zero);
                if (active != _lastIndex) {
                  _lastIndex = active;
                  final generation = _generation;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || generation != _generation || !_scroll.hasClients || _lastIndex != active) return;
                    final target = active < 0 ? 0.0 : ((_offsets[active] + _offsets[active + 1]) / 2 - _scroll.position.viewportDimension / 2)
                        .clamp(0.0, _scroll.position.maxScrollExtent).toDouble();
                    _scroll.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                  });
                }
                return ListView.builder(
                  controller: _scroll,
                  itemExtentBuilder: (index, _) => _offsets[index + 1] - _offsets[index],
                  itemCount: lyrics.lines.length,
                  itemBuilder: (context, index) => Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(lyrics.lines[index].text, textAlign: TextAlign.center,
                        style: style.copyWith(fontWeight: index == active ? FontWeight.bold : FontWeight.normal,
                          color: index == active ? (widget.fullScreen ? Colors.white : const Color(0xFFCBB8FF)) : (widget.fullScreen ? Colors.white54 : Colors.grey.shade400))),
                    ),
                  ),
                );
              },
            );
          });
        },
      ),
    );
  }
}
