# Design: Media Asset Storage

## Architecture

```
┌────────────────────────────────────────────────────────┐
│ Tauri Client (Desktop/Mobile)                          │
│                                                        │
│  ┌──────────┐    ┌──────────┐    ┌──────────────────┐  │
│  │ Arsenal  │───→│ media.js │───→│ $APPDATA/breakdex│  │
│  │ Drill    │    │          │    │ /media/{hash}.ext │  │
│  └──────────┘    │ pick()   │    └──────────────────┘  │
│                  │ save()   │             │             │
│                  │ getUrl() │        sync │             │
│                  └──────────┘             ▼             │
│                                   ┌─────────────┐      │
│                                   │ POST /api/   │      │
│                                   │ media/upload │      │
│                                   └──────┬──────┘      │
└──────────────────────────────────────────┼─────────────┘
                                           │
┌──────────────────────────────────────────▼─────────────┐
│ Phoenix Server                                         │
│                                                        │
│  ┌──────────────┐    ┌─────────────────────────────┐   │
│  │ MediaController│──→│ priv/static/uploads/{hash} │   │
│  │ upload/download│   └─────────────────────────────┘   │
│  └──────────────┘                                      │
│                                                        │
│  ┌──────────────┐    ┌─────────────────────────────┐   │
│  │ LiveView Web │───→│ Display from /uploads/{hash}│   │
│  │ (upload form)│    └─────────────────────────────┘   │
│  └──────────────┘                                      │
└────────────────────────────────────────────────────────┘
```

## File Storage Strategy

### Content-Addressed Storage
Files are stored by SHA-256 hash of their content. This gives us:
- **Deduplication**: Same video attached to multiple moves = one file on disk
- **Integrity**: Hash verifies file wasn't corrupted in transfer
- **Sync simplicity**: "Do you have hash X?" is the only check needed

### Local Path (Tauri)
```
$APPDATA/breakdex/media/
├── a1b2c3d4...ef.mp4
├── f5e6d7c8...ab.jpg
└── ...
```

### Server Path (Phoenix)
```
priv/static/uploads/
├── a1b2c3d4...ef.mp4
├── f5e6d7c8...ab.jpg
└── ...
```

## New Module: `src/media.js`

Single module for all media operations:

```js
// Core API
pickMedia()        → opens file picker, copies to app data dir, returns {id, hash, path, mime}
saveMedia(bytes)   → saves raw bytes, returns {hash, path}
getMediaUrl(media) → returns displayable URL (local path for Tauri, remote_url for web)
getMediaForMove(moveId) → returns media[] from SQLite
addMediaToMove(moveId, file) → pick + save + insert DB row
deleteMedia(id)    → remove from DB + filesystem
```

## Media Sync Flow

```
Push:
1. Data sync runs normally (sync_changes includes media table rows)
2. After data push succeeds, iterate media rows where remote_url IS NULL
3. For each: POST /api/media/upload with binary + hash
4. On success: UPDATE media SET remote_url = response.url

Pull:
1. Data sync pulls media rows from server
2. For each pulled media row where local_path IS NULL:
3. GET /api/media/{hash} → save to local media dir
4. UPDATE media SET local_path = saved_path
```

## Tauri Plugin Requirements

| Plugin | NPM Package | Cargo Crate | Purpose |
|--------|-------------|-------------|---------|
| fs | @tauri-apps/plugin-fs | tauri-plugin-fs | Read/write/copy files in app data dir |
| dialog | @tauri-apps/plugin-dialog | tauri-plugin-dialog | Native file picker |

## Migration Path

Existing `video_url` field stays. When displaying media:
1. Check `media` table for move → show local/synced files
2. Fall back to `video_url` → show embedded/linked video (legacy behavior)

No data migration needed — both paths coexist.

## Web Version (Phoenix LiveView)

- `Phoenix.LiveView.upload_file/3` for file upload in LiveView forms
- Store in same `priv/static/uploads/` directory
- Display via `<img>` / `<video>` tags with `/uploads/{hash}.ext` URLs
- Same `media` table in Postgres, same schema
