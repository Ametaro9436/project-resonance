import 'package:flutter/material.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'lyrics_preferences.dart';
import 'lyrics_transfer.dart';
import 'player_appearance.dart';
import 'player_navigation.dart';

class PlayerSettingsPage extends StatefulWidget {
  const PlayerSettingsPage({super.key, required this.appearance, this.returnsToPlayer = false,
    required this.songs, required this.onPlay, required this.onAppearanceChanged});
  final PlayerAppearance appearance;
  final bool returnsToPlayer;
  final List<SongModel> songs;
  final Future<void> Function(SongModel) onPlay;
  final Future<void> Function(PlayerAppearance) onAppearanceChanged;

  @override
  State<PlayerSettingsPage> createState() => _PlayerSettingsPageState();
}

class _PlayerSettingsPageState extends State<PlayerSettingsPage> {
  late PlayerAppearance _appearance = widget.appearance;
  late PlayerAppearance _savedAppearance = widget.appearance;
  bool _busy = false;

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _saveAppearance(PlayerAppearance value) async {
    setState(() {
      _appearance = value;
      _busy = true;
    });
    try {
      await widget.onAppearanceChanged(value);
      _savedAppearance = value;
    } catch (_) {
      if (mounted) setState(() => _appearance = _savedAppearance);
      _message('設定を保存できませんでした');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _appearanceSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String valueLabel,
    required PlayerAppearance Function(double) update,
  }) => ListTile(
    title: Text('$label  $valueLabel'),
    subtitle: Semantics(
      label: label,
      child: Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: valueLabel,
        onChanged: _busy ? null : (value) {
          setState(() => _appearance = update(value));
        },
        onChangeEnd: _busy ? null : (value) => _saveAppearance(update(value)),
      ),
    ),
  );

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
    appBar: AppBar(
      title: const Text('設定'),
      leading: widget.returnsToPlayer ? IconButton(
        tooltip: '再生画面に戻る',
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        onPressed: () => Navigator.maybePop(context),
      ) : null,
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: PlayerNavigation(
          selectedIndex: PlayerNavigation.settingsIndex,
          glass: _appearance.glass,
          onSelected: (index) {
            if (index != PlayerNavigation.settingsIndex) {
              Navigator.pop(context, index);
            }
          },
        ),
      ),
    ),
    body: SafeArea(bottom: false, child: ListView(children: [
      if (_busy) const LinearProgressIndicator(),
      const ListTile(title: Text('外観')),
      SwitchListTile(
        title: const Text('Liquid Glass'),
        value: _appearance.glass,
        onChanged: _busy ? null : (value) =>
            _saveAppearance(_appearance.copyWith(glass: value)),
      ),
      ListTile(
        title: const Text('再生画面の背景'),
        subtitle: DropdownButton<PlayerBackground>(
          isExpanded: true,
          value: _appearance.background,
          items: [
            for (final background in PlayerBackground.values)
              DropdownMenuItem(value: background, child: Text(background.label)),
          ],
          onChanged: _busy ? null : (value) {
            if (value != null) {
              _saveAppearance(_appearance.copyWith(background: value));
            }
          },
        ),
      ),
      if (_appearance.background == PlayerBackground.artwork) ...[
        _appearanceSlider(
          label: 'ぼかしの強さ',
          value: _appearance.blur,
          min: 0,
          max: PlayerAppearance.maxBlur,
          divisions: 24,
          valueLabel: _appearance.blur.round().toString(),
          update: (value) => _appearance.copyWith(blur: value),
        ),
        _appearanceSlider(
          label: '明るさ',
          value: _appearance.brightness,
          min: PlayerAppearance.minBrightness,
          max: PlayerAppearance.maxBrightness,
          divisions: 20,
          valueLabel: '${(_appearance.brightness * 100).round()}%',
          update: (value) => _appearance.copyWith(brightness: value),
        ),
      ],
      const Divider(),
      const ListTile(title: Text('歌詞')),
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
