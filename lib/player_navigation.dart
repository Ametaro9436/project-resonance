import 'package:flutter/material.dart';

import 'player_glass_surface.dart';
import 'player_navigation_layout.dart';

class PlayerNavigation extends StatelessWidget {
  const PlayerNavigation({
    super.key,
    required this.selectedIndex,
    required this.glass,
    required this.onSelected,
    this.layout = const PlayerNavigationLayout(),
  });

  static const settingsIndex = 2;
  static const _icons = {
    PlayerNavigationItem.library: Icons.library_music_rounded,
    PlayerNavigationItem.search: Icons.search_rounded,
    PlayerNavigationItem.settings: Icons.settings_outlined,
    PlayerNavigationItem.queue: Icons.queue_music_rounded,
  };

  final PlayerNavigationLayout layout;
  final int? selectedIndex;
  final bool glass;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final item in layout.visibleItems)
          Flexible(
            child: SizedBox(
              width: 64,
              child: PlayerGlassSurface(
                enabled: glass && selectedIndex == item.logicalIndex,
                tint: accent.withValues(alpha: 0.16),
                child: IconButton(
                  tooltip: item.label,
                  isSelected: selectedIndex == item.logicalIndex,
                  onPressed: () => onSelected(item.logicalIndex),
                  icon: Icon(_icons[item], size: 34),
                  style: IconButton.styleFrom(
                    foregroundColor: selectedIndex == item.logicalIndex
                        ? accent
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
}
