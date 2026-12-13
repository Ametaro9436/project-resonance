import 'package:flutter/material.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'lyrics_preferences.dart';
import 'lyrics_transfer.dart';
import 'player_appearance.dart';
import 'operation_message.dart';
import 'player_navigation.dart';
import 'player_navigation_layout.dart';
import 'player_utility_layout.dart';
import 'player_ui_mode.dart';

enum _SettingsCategory {
  easy('かんたん設定', 'UIモード', Icons.tune),
  appearance('表示・外観', 'カラー、Liquid Glass、背景', Icons.palette_outlined),
  controls('操作・配置', '再生画面のボタン、下部ナビ、操作メッセージ', Icons.dashboard_customize_outlined),
  lyrics('歌詞・データ', '自動検索、バックアップ・復元', Icons.lyrics_outlined);

  const _SettingsCategory(this.title, this.description, this.icon);

  final String title;
  final String description;
  final IconData icon;
}

class PlayerSettingsPage extends StatefulWidget {
  const PlayerSettingsPage({
    super.key,
    required this.appearance,
    required this.utilityLayout,
    required this.onUtilityLayoutChanged,
    required this.onUiLayoutsChanged,
    required this.navigationLayout,
    required this.messageDuration,
    required this.onMessageDurationChanged,
    required this.onNavigationLayoutChanged,
    this.returnsToPlayer = false,
    this.appearanceOnly = false,
    required this.songs,
    required this.onPlay,
    required this.onAppearanceChanged,
  });
  final PlayerAppearance appearance;
  final PlayerUtilityLayout utilityLayout;
  final PlayerNavigationLayout navigationLayout;
  final OperationMessageDuration messageDuration;
  final Future<void> Function(OperationMessageDuration) onMessageDurationChanged;
  final Future<void> Function(PlayerNavigationLayout) onNavigationLayoutChanged;
  final Future<void> Function(PlayerUtilityLayout) onUtilityLayoutChanged;
  final Future<void> Function(PlayerUtilityLayout, PlayerNavigationLayout)
      onUiLayoutsChanged;
  final bool returnsToPlayer;
  final bool appearanceOnly;
  final List<SongModel> songs;
  final Future<void> Function(SongModel) onPlay;
  final Future<void> Function(PlayerAppearance) onAppearanceChanged;

  @override
  State<PlayerSettingsPage> createState() => _PlayerSettingsPageState();
}

class _PlayerSettingsPageState extends State<PlayerSettingsPage> {
  late PlayerAppearance _appearance = widget.appearance;
  late PlayerAppearance _savedAppearance = widget.appearance;
  late PlayerUtilityLayout _utilityLayout = widget.utilityLayout;
  late PlayerNavigationLayout _navigationLayout = widget.navigationLayout;
  late OperationMessageDuration _messageDuration = widget.messageDuration;
  bool _busy = false;

  // A pushed category route shares the settings snapshot with the top page.
  final _settingsRevision = ValueNotifier(0);

  void _updateSettings(VoidCallback update) {
    setState(update);
    _settingsRevision.value++;
  }

  @override
  void dispose() {
    _settingsRevision.dispose();
    super.dispose();
  }


  Future<void> _confirmUiMode(PlayerUiMode mode) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(mode.label),
        content: const Text('現在の配置を置き換えます。よろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('適用'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final utility = mode.utilityLayout;
    final navigation = mode.navigationLayout;
    _updateSettings(() => _busy = true);
    try {
      await widget.onUiLayoutsChanged(utility, navigation);
      if (mounted) {
        _updateSettings(() {
          _utilityLayout = utility;
          _navigationLayout = navigation;
        });
      }
    } catch (_) {
      _message('設定を保存できませんでした');
    } finally {
      if (mounted) _updateSettings(() => _busy = false);
    }
  }

  Widget _uiModeTile() {
    final mode = PlayerUiMode.match(_utilityLayout, _navigationLayout);
    return ListTile(
      title: const Text('UIモード'),
      subtitle: DropdownButton<PlayerUiMode>(
        isExpanded: true,
        value: mode,
        hint: const Text('カスタム'),
        items: [
          for (final preset in PlayerUiMode.values)
            DropdownMenuItem(value: preset, child: Text(preset.label)),
        ],
        onChanged: _busy ? null : (value) {
          if (value != null && value != mode) _confirmUiMode(value);
        },
      ),
    );
  }

  Future<void> _saveMessageDuration(OperationMessageDuration duration) async {
    _updateSettings(() => _busy = true);
    try {
      await widget.onMessageDurationChanged(duration);
      if (mounted) _updateSettings(() => _messageDuration = duration);
    } catch (_) {
      _message('設定を保存できませんでした');
    } finally {
      if (mounted) _updateSettings(() => _busy = false);
    }
  }

  Future<void> _saveNavigationLayout(PlayerNavigationLayout layout) async {
    final previous = _navigationLayout;
    _updateSettings(() {
      _navigationLayout = layout;
      _busy = true;
    });
    try {
      await widget.onNavigationLayoutChanged(layout);
    } catch (_) {
      if (mounted) _updateSettings(() => _navigationLayout = previous);
      _message('設定を保存できませんでした');
    } finally {
      if (mounted) _updateSettings(() => _busy = false);
    }
  }

  Future<void> _saveUtilityLayout(PlayerUtilityLayout value) async {
    final previous = _utilityLayout;
    _updateSettings(() {
      _utilityLayout = value;
      _busy = true;
    });
    try {
      await widget.onUtilityLayoutChanged(value);
    } catch (_) {
      if (mounted) _updateSettings(() => _utilityLayout = previous);
      _message('設定を保存できませんでした');
    } finally {
      if (mounted) _updateSettings(() => _busy = false);
    }
  }

  Widget _utilityLayoutTile(int index, PlayerUtility button) => ListTile(
    title: Text(button.label),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_left),
          tooltip: '${button.label}を左へ移動',
          onPressed: _busy || index == 0 ? null : () =>
              _saveUtilityLayout(_utilityLayout.move(index, index - 1)),
        ),
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_right),
          tooltip: '${button.label}を右へ移動',
          onPressed: _busy || index == _utilityLayout.order.length - 1 ? null : () =>
              _saveUtilityLayout(_utilityLayout.move(index, index + 1)),
        ),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: '${button.label}を削除',
          onPressed: _busy ? null : () =>
              _saveUtilityLayout(_utilityLayout.remove(button)),
        ),
      ],
    ),
  );

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _saveAppearance(PlayerAppearance value) async {
    _updateSettings(() {
      _appearance = value;
      _busy = true;
    });
    try {
      await widget.onAppearanceChanged(value);
      _savedAppearance = value;
    } catch (_) {
      if (mounted) _updateSettings(() => _appearance = _savedAppearance);
      _message('設定を保存できませんでした');
    } finally {
      if (mounted) _updateSettings(() => _busy = false);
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
          _updateSettings(() => _appearance = update(value));
        },
        onChangeEnd: _busy ? null : (value) => _saveAppearance(update(value)),
      ),
    ),
  );

  Widget _accentSwatch(PlayerAccentColor accent) {
    final selected = _appearance.accent == accent;
    final markColor = ThemeData.estimateBrightnessForColor(accent.color) ==
            Brightness.dark
        ? Colors.white
        : Colors.black;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !_busy,
      child: Tooltip(
        message: accent.label,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _busy || selected
              ? null
              : () => _saveAppearance(_appearance.copyWith(accent: accent)),
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: Ink(
                width: 32,
                height: 32,
                decoration: ShapeDecoration(
                  color: accent.color,
                  shape: CircleBorder(
                    side: selected
                        ? BorderSide(color: markColor, width: 2)
                        : BorderSide.none,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check, color: markColor, size: 20)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _transfer(bool restore) async {
    _updateSettings(() => _busy = true);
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
      if (mounted) _updateSettings(() => _busy = false);
    }
  }

  List<Widget> _appearanceControls() => [
      ListTile(
        title: const Text('アクセントカラー'),
        subtitle: Wrap(
          children: [
            for (final accent in PlayerAccentColor.values)
              _accentSwatch(accent),
          ],
        ),
      ),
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
  ];

  @override
  Widget build(BuildContext context) {
    if (widget.appearanceOnly) {
      return AlertDialog(
        title: const Text('外観設定'),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_busy) const LinearProgressIndicator(),
              ..._appearanceControls(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      );
    }
    return _buildSettingsPage(context);
  }

  Widget _categoryHeading(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 6),
        child: Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Future<void> _openCategory(_SettingsCategory category) async {
    final destination = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (routeContext) => ValueListenableBuilder<int>(
          valueListenable: _settingsRevision,
          builder: (context, _, _) => Scaffold(
            appBar: AppBar(
              title: Semantics(header: true, child: Text(category.title)),
            ),
            bottomNavigationBar: _settingsNavigation(context),
            body: SafeArea(
              bottom: false,
              child: ListView(
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  ...switch (category) {
                    _SettingsCategory.easy => [_uiModeTile()],
                    _SettingsCategory.appearance => _appearanceControls(),
                    _SettingsCategory.controls => _controlSettings(),
                    _SettingsCategory.lyrics => _lyricsSettings(context),
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (destination != null && mounted) Navigator.pop(context, destination);
  }

  Widget _settingsNavigation(BuildContext context) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: PlayerNavigation(
          layout: _navigationLayout,
          selectedIndex: PlayerNavigation.settingsIndex,
          glass: _appearance.glass,
          onSelected: (index) {
            if (index != PlayerNavigation.settingsIndex) {
              Navigator.pop(context, index);
            }
          },
        ),
      ),
    );

  List<Widget> _controlSettings() => [
      const ListTile(title: Text('再生画面のボタン')),
      for (final (index, button) in _utilityLayout.order.indexed)
        _utilityLayoutTile(index, button),
      ListTile(
        title: const Text('ボタンを追加'),
        subtitle: Text('${_utilityLayout.order.length} / ${PlayerUtilityLayout.maxTools}'),
        trailing: PopupMenuButton<PlayerUtility>(
          tooltip: 'ボタンを追加',
          icon: const Icon(Icons.add),
          enabled: !_busy && _utilityLayout.canAdd,
          onSelected: (tool) => _saveUtilityLayout(_utilityLayout.add(tool)),
          itemBuilder: (_) => [
            for (final tool in PlayerUtility.values)
              if (!_utilityLayout.order.contains(tool))
                PopupMenuItem(value: tool, child: Text(tool.label)),
          ],
        ),
      ),
      ListTile(
        title: const Text('初期配置に戻す'),
        leading: const Icon(Icons.restart_alt),
        enabled: !_busy,
        onTap: () => _saveUtilityLayout(const PlayerUtilityLayout()),
      ),
      const Divider(),
      const ListTile(title: Text('下部ナビの並び替え')),
      for (final (index, item) in _navigationLayout.order.indexed)
        ListTile(
          title: Text(item.label),
          subtitle: item == PlayerNavigationItem.settings
              ? const Text('常時表示')
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item != PlayerNavigationItem.settings)
                Tooltip(
                  message: '${item.label}を表示',
                  child: Switch(
                    value: _navigationLayout.isVisible(item),
                    onChanged: _busy ? null : (visible) => _saveNavigationLayout(
                      _navigationLayout.withVisibility(item, visible),
                    ),
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_left),
                tooltip: '${item.label}を左へ移動',
                onPressed: _busy || index == 0
                    ? null
                    : () => _saveNavigationLayout(_navigationLayout.move(index, index - 1)),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_right),
                tooltip: '${item.label}を右へ移動',
                onPressed: _busy || index == _navigationLayout.order.length - 1
                    ? null
                    : () => _saveNavigationLayout(_navigationLayout.move(index, index + 1)),
              ),
            ],
          ),
        ),
      ListTile(
        leading: const Icon(Icons.restart_alt),
        title: const Text('下部ナビを初期配置に戻す'),
        enabled: !_busy,
        onTap: () => _saveNavigationLayout(const PlayerNavigationLayout()),
      ),
      const Divider(),
      ListTile(
        title: const Text('操作メッセージの表示時間'),
        subtitle: DropdownButton<OperationMessageDuration>(
          isExpanded: true,
          value: _messageDuration,
          items: [
            for (final duration in OperationMessageDuration.values)
              DropdownMenuItem(
                value: duration,
                child: Text('${duration.label}（${duration.seconds}秒）'),
              ),
          ],
          onChanged: _busy ? null : (duration) {
            if (duration != null) _saveMessageDuration(duration);
          },
        ),
      ),
  ];

  List<Widget> _lyricsSettings(BuildContext context) => [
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
  ];

  Widget _buildSettingsPage(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('設定'),
      leading: widget.returnsToPlayer ? IconButton(
        tooltip: '再生画面に戻る',
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        onPressed: () => Navigator.maybePop(context),
      ) : null,
    ),
    bottomNavigationBar: _settingsNavigation(context),
    body: SafeArea(bottom: false, child: ListView(children: [
      if (_busy) const LinearProgressIndicator(),
      for (final category in _SettingsCategory.values)
        ListTile(
          leading: Icon(category.icon),
          title: Text(category.title),
          subtitle: Text(category.description),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openCategory(category),
        ),
      const Divider(),
      _categoryHeading(context, 'その他・アプリ情報'),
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
