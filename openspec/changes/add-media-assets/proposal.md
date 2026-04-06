# Add Media Asset Storage (Photos + Videos)

## Summary

Enable users to attach photos and videos directly to moves — stored locally on-device first, synced to the Phoenix server for cross-device access. Replaces the current URL-only `video_url` field with a proper media system supporting local files, camera capture, and cloud sync.

## Motivation

Breakers film themselves constantly. Right now the app only stores a text URL, requiring users to manually host their videos elsewhere and paste links. The app should capture or pick photos/videos directly, store them on-device (local-first), and sync binary assets through the existing Phoenix server — so the web version and other devices see the same media.

## Current State

| What exists | Where |
|-------------|-------|
| `video_url TEXT` on moves table | `src-tauri/src/lib.rs:13`, `src/db.js:32`, `server/lib/breakdex/move.ex` |
| URL detection (YouTube/Vimeo/direct) | `src/screens/Drill.svelte:21-33` |
| Video link display in Arsenal | `src/screens/Arsenal.svelte:93-98` |
| Sync engine (data only, no files) | `src/sync.js` |
| Phoenix server (no upload routes) | `server/lib/breakdex_web/router.ex` |

## Design Decision: Local Filesystem + Server Relay

**Why not Google Drive / iCloud?**
- iCloud requires native Swift (can't use from Tauri webview reliably)
- Google Drive adds OAuth complexity + third-party dependency
- Both break the "user owns data" principle — files live in someone else's cloud
- Both add latency for the common case (viewing your own media on the same device)

**Chosen approach:**
1. **Tauri (desktop/mobile):** Save media to app data dir (`$APPDATA/breakdex/media/`), files named by content hash (SHA-256). Use `tauri-plugin-fs` for file I/O and `tauri-plugin-dialog` for file picker.
2. **Phoenix server:** Store uploads in `priv/static/uploads/` (configurable, later S3/R2). Serve via standard static file serving.
3. **Web (LiveView):** Upload via multipart POST, display from server URL.
4. **Sync:** Media files sync separately from data. On push, upload binary to `POST /api/media/upload`. On pull, download missing files via `GET /api/media/:hash`.

**One move → many media assets.** A move can have multiple photos and videos (e.g., front angle, slow-mo, reference clip). The existing `video_url` field is preserved for backward compatibility but new media goes through the `media` table.

## Schema Change

```sql
-- New table: media assets
CREATE TABLE media (
  id TEXT PRIMARY KEY,                    -- UUID
  move_id TEXT NOT NULL,                  -- FK → moves.id
  hash TEXT NOT NULL,                     -- SHA-256 of file content (dedup key)
  filename TEXT NOT NULL,                 -- Original filename
  mime_type TEXT NOT NULL,                -- e.g., "video/mp4", "image/jpeg"
  size_bytes INTEGER NOT NULL,            -- File size
  local_path TEXT,                        -- Device-local path (Tauri only)
  remote_url TEXT,                        -- Server URL (after sync)
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (move_id) REFERENCES moves(id) ON DELETE CASCADE
);
```

**Sync addition:** `media` entries flow through `sync_changes` like moves/cards/reviews. Binary files sync via dedicated upload/download endpoints.

## API Endpoints (New)

| Method | Path | Description |
|--------|------|-------------|
| POST | /api/media/upload | Upload binary file (multipart), returns `{hash, url}` |
| GET | /api/media/:hash | Download file by content hash |
| GET | /api/media/:hash/meta | Get metadata without downloading binary |

## Capabilities

1. **Media Capture** — Pick photos/videos from device, store locally
2. **Media Display** — Show photos/videos inline in Arsenal + Drill
3. **Media Sync** — Upload/download binary assets through Phoenix server

## Non-goals
- Video recording in-app (use device camera app, then pick file)
- Video transcoding or compression
- Thumbnail generation (stretch goal, not required)
- iCloud/Google Drive integration
- Breaking offline functionality

## Risks
- Large video files (100MB+) may slow sync — mitigate with progress indicators and chunked upload later
- `tauri-plugin-fs` + `tauri-plugin-dialog` need to be added as new Tauri dependencies
- Migration from `video_url` to `media` table needs to preserve existing URL-based moves
