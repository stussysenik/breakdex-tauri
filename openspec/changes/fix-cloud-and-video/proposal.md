# Fix Cloud Sync + Add Video Playback + Maestro Tests

## Summary

Fix broken cloud sync (trackChange never called), add video URL display/playback
to Arsenal and Drill screens, and create Maestro E2E test flows covering both features.

## Motivation

Cloud sync is fundamentally broken — `trackChange()` in `sync.js` is exported but
never called from `db.js` CRUD operations, meaning push always sends 0 changes.
Video URLs can be saved but are never displayed or playable. No E2E tests exist.

## Changes

### 1. Fix Cloud Sync — Wire trackChange into CRUD (src/db.js)
- Import `trackChange` from `sync.js` in `db.js`
- Call `trackChange()` after every mutation: `createMove`, `deleteMove`, `updateCard`, `recordReview`
- Each call passes entity_id, table name, action type, and full payload

### 2. Video URL Display — Arsenal move cards (src/screens/Arsenal.svelte)
- Show video URL as clickable link on move cards when present
- Visual indicator (icon/badge) that a move has a video reference

### 3. Video Playback — Drill flashcards (src/screens/Drill.svelte)
- When a card is revealed and has `video_url`, show embedded video player
- Support YouTube/Vimeo URLs via iframe embed, direct URLs via `<video>` tag
- Fallback: clickable link for unsupported URL formats

### 4. Maestro E2E Tests (.maestro/)
- `add_move.yaml` — Add a move with video URL, verify it appears in Arsenal
- `drill_session.yaml` — Start drill, reveal card, rate it
- `sync_settings.yaml` — Navigate to Settings, verify sync UI elements
- `video_display.yaml` — Add move with video URL, verify video indicator shows

## Non-goals
- Video file upload/hosting (stays URL-only, per local-first philosophy)
- Video transcoding
- Authentication

## Risks
- Maestro requires the app running in a simulator — needs `flowdeck` for iOS build
- Video embed iframes may need CSP adjustments in Tauri config

## Success Criteria
- [ ] Creating a move triggers `trackChange("moves", "create", ...)`
- [ ] Deleting a move triggers `trackChange("moves", "delete", ...)`
- [ ] Reviewing a card triggers trackChange for both `fsrs_cards` and `reviews`
- [ ] Move cards in Arsenal show video link when `video_url` is set
- [ ] Drill flashcard shows video player/embed when revealed and `video_url` exists
- [ ] Maestro flows pass on iOS simulator
- [ ] App still works fully offline (no regressions)
