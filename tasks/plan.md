# Media Asset Storage — Implementation Plan

## How Storage Works

### Device (Tauri — offline-first)
```
User picks file → SHA-256 hash → Save to $APPDATA/breakdex/media/{hash}.ext → SQLite media row
Display: convertFileSrc(localPath) → asset:// protocol → <img>/<video>
```

### Server (Phoenix — online access)
```
Upload: POST /api/media/upload (multipart) → priv/static/uploads/{hash}.ext
Download: GET /api/media/:hash → stream binary
Web access: https://server/uploads/{hash}.ext → <img>/<video>
Prod: UPLOAD_DIR env var → persistent volume (Fly.io/VPS)
```

### Sync (bridges device ↔ server)
```
Push: sync_changes (metadata) → /api/sync/push → then upload binaries → /api/media/upload
Pull: /api/sync/pull (metadata) → then download binaries → GET /api/media/:hash
Failures: binary fails don't rollback data sync — retry next sync
```

### Web Client (Phoenix LiveView)
```
Upload: LiveView allow_upload → chunked upload → same upload dir
Display: <img src="/uploads/{hash}.ext"> — no local_path, remote_url only
```

## Dependency Graph

```
T1 (SQLite migration) ──┐
                         ├──→ T3 (media.js) ──┬──→ T4 (Arsenal form)──→ T5 (thumbnails)─┐
T2 (Tauri plugins)   ───┘                     └──→ T6 (Drill display)                    │
                                                                                          ├→ T12 (polish)
T7 (Phoenix controller) ─┬──→ T11 (sync_log) ──→ T9 (sync.js media)──────────────────────┘
T8 (Ecto schema)       ──┤
                          └──→ T10 (LiveView upload)
```

## Phases

### Phase 1: Foundation (T1 ∥ T2)
- T1: SQLite migration v2 — media table
- T2: Install tauri-plugin-fs + tauri-plugin-dialog + asset protocol
- **Checkpoint:** app starts, media table exists, plugins load

### Phase 2: Local Capture + Display (T3 → T4 → T5 ∥ T6)
- T3: `src/media.js` — pick, hash, save, display, CRUD
- T4: Arsenal add form — media picker + preview
- T5: Arsenal cards — thumbnails + "+N" badge
- T6: Drill flashcards — show media on reveal
- **Checkpoint:** full offline loop works — pick → save → display

### Phase 3: Server + Sync (T7 ∥ T8 → T11 → T9 ∥ T10)
- T7: Phoenix MediaController — upload/download endpoints
- T8: Ecto Media schema + Postgres migration
- T11: Add "media" to sync_log entity_table validation
- T9: sync.js — binary upload/download in sync flow
- T10: LiveView upload in Arsenal web
- **Checkpoint:** cross-device sync works, web access works

### Phase 4: Polish (T12)
- T12: Loading states, sync progress, error handling, visual cleanup
