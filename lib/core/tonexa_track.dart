/// A source-scoped identifier. Provider IDs must be stable and unique per
/// configured source instance, not merely per provider type.
class TrackIdentity {
  const TrackIdentity({required this.sourceId, required this.itemId});
  final String sourceId;
  final String itemId;

  @override
  bool operator ==(Object other) =>
      other is TrackIdentity &&
      other.sourceId == sourceId &&
      other.itemId == itemId;

  @override
  int get hashCode => Object.hash(sourceId, itemId);
}

/// Source-independent metadata. Playback locations and credentials are
/// deliberately resolved separately by the source implementation.
class TonexaTrack {
  const TonexaTrack({
    required this.identity,
    required this.title,
    this.artist,
    this.album,
    this.duration,
    this.trackNumber,
    this.albumId,
    this.artistId,
  });

  final TrackIdentity identity;
  final String title;
  final String? artist;
  final String? album;
  final Duration? duration;
  final int? trackNumber;
  // These identifiers are scoped to identity.sourceId.
  final String? albumId;
  final String? artistId;
}
