# Tonexa Core: initial track model

Status: experimental, not a stable plugin API.

A track identity consists of a source-instance ID and a provider item ID.
Android MediaStore IDs are retained in the local adapter; they are not
guaranteed to survive device migration or media database rebuilds.
Album and artist IDs are source-scoped too.

Metadata is separate from playback resolution. Do not persist access tokens,
signed URLs, or credentials in track metadata. Future source implementations
will resolve playback access when needed.

This phase adds a parallel model and adapter only. Existing playback queues,
resume state, lyrics paths, playlists, and UI continue using their current
representations. No cloud networking or plugin loading is implemented.

Next: define source discovery and playback resolution contracts, then migrate
consumers incrementally with compatibility tests.
