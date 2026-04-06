# Tasks: Add Media Asset Storage

## Phase 1 — Schema + Tauri Plugins (Foundation)
These must land first. Everything else depends on them.

- [ ] **T1: Add SQLite migration for `media` table** (`src-tauri/src/lib.rs`)
  - Add migration v2 with the media table schema
  - Verify: app starts, table exists, `SELECT * FROM media` returns empty
  - _Parallelizable with T2_

- [ ] **T2: Add `tauri-plugin-fs` + `tauri-plugin-dialog`** (`Cargo.toml`, `package.json`, `lib.rs`)
  - Add Rust crates and NPM packages
  - Register plugins in Tauri builder
  - Add fs + dialog permissions to capabilities
  - Verify: `import { open } from '@tauri-apps/plugin-dialog'` works at runtime

## Phase 2 — Media Module (Core Logic)
_Depends on Phase 1_

- [ ] **T3: Create `src/media.js`** — core media operations
  - `pickMedia()` — opens file picker, copies file to app data dir, returns metadata
  - `saveMedia(bytes, filename)` — writes file by hash, returns `{hash, path}`
  - `getMediaUrl(media)` — resolves local path via `convertFileSrc()` or remote_url
  - `getMediaForMove(moveId)` — SELECT from media table
  - `addMediaToMove(moveId)` — pick + save + insert DB + trackChange
  - `deleteMedia(id)` — remove row, clean orphan files
  - SHA-256 hashing via Web Crypto API (`crypto.subtle.digest`)
  - Verify: can pick a file, see it saved to app data dir, query it back from DB

## Phase 3 — UI Integration (Display)
_Depends on Phase 2_

- [ ] **T4: Arsenal — add media picker to Add Move form** (`src/screens/Arsenal.svelte`)
  - Add "Add Photo/Video" button to the add form
  - Show thumbnail preview of selected media before submit
  - Call `addMediaToMove()` after move creation
  - Verify: add move with photo → photo visible on move card

- [ ] **T5: Arsenal — media thumbnails on move cards** (`src/screens/Arsenal.svelte`)
  - Query media for each move (batch query)
  - Show first thumbnail on card, "+N" badge for extras
  - Preserve existing `video_url` link as fallback
  - Verify: moves with media show thumbnails, moves with only video_url show link
  - _Parallelizable with T6_

- [ ] **T6: Drill — show media on revealed flashcards** (`src/screens/Drill.svelte`)
  - Load media for current card alongside existing video_url logic
  - Photos: full-width `<img>` with `convertFileSrc()` URL
  - Videos: `<video>` with local path, controls, playsinline
  - Local media takes priority over `video_url`
  - Verify: reveal card with photo → photo shows; reveal card with video → video plays
  - _Parallelizable with T5_

## Phase 4 — Server + Sync (Cloud)
_Depends on Phase 2 for schema, independent of Phase 3 UI_

- [ ] **T7: Phoenix — media upload/download controller** (`server/`)
  - New `MediaController` with `upload` and `download` actions
  - Store files in configurable upload dir (default `priv/static/uploads/`)
  - Routes: `POST /api/media/upload`, `GET /api/media/:hash`
  - Verify: curl upload a file, curl download it back, verify hash matches

- [ ] **T8: Phoenix — media Ecto schema + migration** (`server/`)
  - New Postgres migration adding `media` table (mirrors SQLite schema)
  - Ecto schema `Breakdex.Media`
  - Context functions: `create_media`, `get_media_by_hash`, `list_media_for_move`
  - Verify: ExUnit tests for CRUD

- [ ] **T9: Extend sync.js with media binary sync** (`src/sync.js`)
  - After data push: upload unsynced binaries (`POST /api/media/upload`)
  - After data pull: download missing binaries (`GET /api/media/:hash`)
  - Update `media.remote_url` / `media.local_path` after transfers
  - Handle `applyServerChange` for media table
  - Verify: create media on device A, sync, verify file appears on server

- [ ] **T10: Phoenix LiveView — media upload in Arsenal** (`server/lib/breakdex_web/live/arsenal_live.ex`)
  - Add LiveView upload support to add-move form
  - Save uploaded files to uploads dir
  - Create media row in Postgres
  - Display media thumbnails on move cards
  - Verify: upload video via web, see it on the move card

## Phase 5 — Polish
_After core features work_

- [ ] **T11: Add Postgres migration for media table to sync_log handling** (`server/lib/breakdex/sync.ex`)
  - Server sync apply_changes handles "media" entity_table
  - Verify: push media metadata from Tauri → appears in Postgres media table

- [ ] **T12: Visual polish + loading states**
  - Upload progress indicator during sync
  - Thumbnail loading skeleton
  - Error states for failed uploads/downloads
  - Verify: visually inspect all states in Tauri + web
