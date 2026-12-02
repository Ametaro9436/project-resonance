# Music source contract (experimental)

MusicSource exposes sourceId, loadTracks and resolvePlayback. Metadata and
playback access are separate. A source instance owns its track identities.
PlaybackLocation contains an ephemeral URI and optional immutable headers.
Never log or persist these values; a remote provider may return signed URLs
or authorization headers. Remote transport, redirect policy, credential
storage, cancellation and pagination are not implemented by this contract.

LocalMusicSource wraps the existing Music-folder library and resolves only
tracks from its latest successful scan. A new scan invalidates the previous
lookup; overlapping scans reject superseded results. File existence is
checked at resolution, not guaranteed for the lifetime of playback.

The app now loads its legacy library snapshot through LocalMusicSource.
One scan also populates Core metadata and the source path lookup. Playback
and persistence still use legacy representations; Core playback resolution
is not yet used by the player. No external provider or runtime
plugin loading is included. This is an internal experimental API, subject
to change before a public plugin SDK.
