# Fix Cloud Sync + Add Video + Maestro Tests

## OpenSpec Change: fix-cloud-and-video

- [x] Fix cloud sync — wire `trackChange` into `db.js` CRUD ops
  - `createMove` -> trackChange("moves", "create")
  - `deleteMove` -> trackChange("moves", "delete")
  - `updateCard` -> trackChange("fsrs_cards", "update")
  - `recordReview` -> trackChange("reviews", "create")
- [x] Add video URL display to Arsenal move cards
  - Clickable link with play icon on move cards
- [x] Add video playback to Drill flashcards
  - YouTube/Vimeo embed detection
  - HTML5 `<video>` for direct URLs
  - Fallback clickable link for other URLs
- [x] Create Maestro E2E test flows
  - `.maestro/add_move.yaml`
  - `.maestro/drill_session.yaml`
  - `.maestro/sync_settings.yaml`
  - `.maestro/video_display.yaml`
- [x] Build and verify macOS desktop via `npx tauri dev`
- [ ] Fix iOS simulator build (pre-existing Swift linker error)
- [ ] Run Maestro tests on iOS simulator

## Review

Vite build: PASS (no errors, clean output)
macOS desktop build: PASS (Rust compiled, app launched)
Browser UI verification: PASS (all 4 screens render correctly at 420x800)
iOS simulator build: BLOCKED (pre-existing `swiftCompatibility56` linker error — Tauri 2 + Xcode 26 toolchain mismatch)

---

# Media Asset Storage

## OpenSpec Change: add-media-assets

### Phase 1: Foundation
- [ ] T1: Add SQLite migration v2 for `media` table (`src-tauri/src/lib.rs`)
- [ ] T2: Add tauri-plugin-fs + tauri-plugin-dialog + asset protocol config
- [ ] **CHECKPOINT: App starts, media table exists, plugins load**

### Phase 2: Local Capture + Display
- [ ] T3: Create `src/media.js` — pickMedia, saveMedia, getMediaUrl, CRUD
- [ ] T4: Arsenal add form — "Add Photo/Video" button + thumbnail preview
- [ ] T5: Arsenal move cards — media thumbnails + "+N" badge
- [ ] T6: Drill flashcards — show local media on reveal
- [ ] **CHECKPOINT: Full offline loop — pick → save → display in Arsenal + Drill**

### Phase 3: Server + Sync
- [ ] T7: Phoenix MediaController — POST /api/media/upload + GET /api/media/:hash
- [ ] T8: Ecto Media schema + Postgres migration
- [ ] T11: Add "media" to sync_log_entry.ex entity_table validation (line 34)
- [ ] T9: Extend sync.js — binary upload/download + applyServerChange for "media"
- [ ] T10: LiveView upload support in Arsenal web page
- [ ] **CHECKPOINT: Tauri ↔ Server ↔ Web sync works, media online at /uploads/{hash}**

### Phase 4: Polish
- [ ] T12: Loading states, sync progress indicator, error handling, visual cleanup
