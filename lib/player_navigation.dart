import 'package:flutter/material.dart';

import 'player_glass_surface.dart';
import 'player_visual_style.dart';

class PlayerNavigation extends StatelessWidget {
  const PlayerNavigation({
    super.key,
    required this.selectedIndex,
    required this.glass,
    required this.onSelected,
  });

  static const settingsIndex = 2;
  static const _items = [
    (Icons.library_music_rounded, 'ライブラリ'),
    (Icons.search_rounded, '検索'),
    (Icons.settings_outlined, '設定'),
    (Icons.queue_music_rounded, '再生キュー'),
  ];

  final int? selectedIndex;
  final bool glass;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      for (final (index, (icon, label)) in _items.indexed)
        Flexible(
          child: SizedBox(
            width: 64,
            child: PlayerGlassSurface(
              enabled: glass && selectedIndex == index,
              tint: playerAccent.withValues(alpha: 0.16),
              child: IconButton(
                tooltip: label,
                isSelected: selectedIndex == index,
                onPressed: () => onSelected(index),
                icon: Icon(icon, size: 34),
                style: IconButton.styleFrom(
                  foregroundColor: selectedIndex == index
                      ? playerAccent
                      : const Color(0xFFD2CBDC),
                  minimumSize: const Size(0, 48),
                  padding: EdgeInsets.zero,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
