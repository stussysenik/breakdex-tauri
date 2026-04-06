# Add Elixir Phoenix Backend

## Summary
Add a Phoenix LiveView backend that serves as the sync layer and web client for breakdex.
Enables cross-device sync, data export, and video hosting while maintaining local-first architecture.

## Motivation
Currently breakdex is Tauri-only with local SQLite. Users want:
- Access from web browsers (no install)
- Sync between desktop and mobile
- Export their data (JSON/CSV)
- Own their videos (upload/download)

## Changes
1. New `server/` directory with Phoenix project
2. Postgres database mirroring SQLite schema
3. REST sync API (`/api/sync/push`, `/api/sync/pull`)
4. LiveView web client (Arsenal, Drill, Stats screens)
5. Data export endpoints (JSON, CSV)
6. Video upload/download endpoints
7. Client-side sync engine in `src/sync.js`

## Non-goals
- Authentication (future)
- Real-time collaboration
- Video transcoding

## Risks
- Sync conflicts with concurrent edits (mitigated: last-write-wins)
- Video storage costs (mitigated: optional, local-first)
