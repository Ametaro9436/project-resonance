import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

import 'artwork_image_cache.dart';
import 'player_visual_style.dart';

class PlaybackQueuePanel extends StatelessWidget {
  const PlaybackQueuePanel({
    super.key,
    required this.items,
    required this.current,
    required this.showSavedPlaylists,
    required this.loadingTrack,
    required this.playlists,
    required this.onShowPlaylists,
    required this.onEdit,
    required this.songForId,
    required this.coverPlaceholder,
    required this.onPlay,
  });
  final List<MediaItem> items;
  final int current;
  final bool showSavedPlaylists, loadingTrack;
  final Widget playlists;
  final ValueChanged<bool> onShowPlaylists;
  final void Function(List<MediaItem>, int, int?) onEdit;
  final SongModel? Function(String) songForId;
  final Widget Function() coverPlaceholder;
  final void Function(int, MediaItem, bool) onPlay;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('再生キュー'),
                  selected: !showSavedPlaylists,
                  onSelected: (_) => onShowPlaylists(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('プレイリスト'),
                  selected: showSavedPlaylists,
                  onSelected: (_) => onShowPlaylists(true),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: showSavedPlaylists
              ? playlists
              : items.isEmpty
              ? const Center(child: Text('再生キューはまだありません'))
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  onReorder: (from, to) {
                    if (to > from) to--;
                    if (from != to) onEdit(items, from, to);
                  },
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final song = songForId(item.id);
                    final selected = index == current;
                    return Column(
                      key: ValueKey('queue-${item.id}-$index'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (index == 0 || selected || index == current + 1)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
                            child: Text(
                              selected
                                  ? 'NOW PLAYING'
                                  : index < current
                                  ? 'PLAYED'
                                  : 'UP NEXT',
                              style: libraryHeadingStyle.copyWith(fontSize: 12),
                            ),
                          ),
                        ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: playerArtworkRadius,
                          ),
                          selected: selected,
                          selectedTileColor: playerAccent.withValues(alpha: 0.20),
                          selectedColor: playerAccent,
                          leading: SizedBox(
                            width: 44,
                            height: 44,
                            child: song == null
                                ? coverPlaceholder()
                                : CachedArtworkWidget(
                                    id: song.albumId ?? song.id,
                                    type: song.albumId == null
                                        ? ArtworkType.AUDIO
                                        : ArtworkType.ALBUM,
                                    artworkBorder: playerArtworkRadius,
                                    nullArtworkWidget: coverPlaceholder(),
                                  ),
                          ),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            item.artist ?? 'アーティスト不明',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: selected
                              ? const Icon(Icons.equalizer)
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ReorderableDragStartListener(
                                      index: index,
                                      enabled: !loadingTrack,
                                      child: const Padding(
                                        padding: EdgeInsets.all(10),
                                        child: Icon(Icons.drag_handle),
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      enabled: !loadingTrack,
                                      onSelected: (_) =>
                                          onEdit(items, index, null),
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'remove',
                                          child: Text('キューから除外'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                          onTap: loadingTrack
                              ? null
                              : () => onPlay(index, item, selected),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class SavedPlaylistsPanel extends StatelessWidget {
  const SavedPlaylistsPanel({
    super.key,
    required this.playlists,
    required this.songs,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
    required this.onRemove,
    required this.onPlay,
    required this.coverPlaceholder,
  });
  final Map<String, List<int>> playlists;
  final List<SongModel> songs;
  final VoidCallback onCreate;
  final ValueChanged<String> onRename, onDelete;
  final void Function(String, SongModel) onRemove;
  final void Function(SongModel, List<SongModel>) onPlay;
  final Widget Function() coverPlaceholder;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text('マイプレイリスト', style: libraryHeadingStyle),
              ),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add),
                label: const Text('作成'),
                style: FilledButton.styleFrom(
                  backgroundColor: playerAccent,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: playlists.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.queue_music,
                        size: 48,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(height: 12),
                      const Text('プレイリストはまだありません'),
                      const SizedBox(height: 6),
                      Text(
                        '「作成」からプレイリストを作れます。',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                )
              : ListView(
                  children: playlists.entries.map((entry) {
                    final songsById = {for (final song in songs) song.id: song};
                    final playlistSongs = entry.value
                        .map((id) => songsById[id])
                        .whereType<SongModel>()
                        .toList();
                    return ExpansionTile(
                      leading: const Icon(
                        Icons.queue_music_rounded,
                        color: playerAccent,
                      ),
                      title: Text(entry.key),
                      subtitle: Text('${playlistSongs.length} 曲'),
                      trailing: PopupMenuButton<String>(
                        tooltip: 'プレイリストの操作',
                        onSelected: (action) {
                          if (action == 'rename') onRename(entry.key);
                          if (action == 'delete') onDelete(entry.key);
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'rename', child: Text('名前を変更')),
                          PopupMenuItem(value: 'delete', child: Text('削除')),
                        ],
                      ),
                      children: playlistSongs.isEmpty
                          ? const [
                              ListTile(
                                title: Text('曲はまだ追加されていません'),
                                dense: true,
                              ),
                            ]
                          : playlistSongs.map((song) {
                              return ListTile(
                                leading: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: CachedArtworkWidget(
                                    id: song.albumId ?? song.id,
                                    type: song.albumId == null
                                        ? ArtworkType.AUDIO
                                        : ArtworkType.ALBUM,
                                    artworkBorder: playerArtworkRadius,
                                    nullArtworkWidget: coverPlaceholder(),
                                  ),
                                ),
                                title: Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(song.artist ?? 'アーティスト不明'),
                                trailing: IconButton(
                                  tooltip: 'プレイリストから削除',
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () => onRemove(entry.key, song),
                                ),
                                onTap: () => onPlay(song, playlistSongs),
                              );
                            }).toList(),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
