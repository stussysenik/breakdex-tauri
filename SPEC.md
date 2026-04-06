# Breakdex — Full-Stack Spec

## Objective

Build a cross-platform breakdance move trainer with local-first data ownership.
Users capture moves, practice with FSRS spaced repetition, and own all their data
(exportable, syncable, never locked in).

**Target users:** Active breakers who want systematic practice with scientific scheduling.

**Platforms:** macOS desktop (Tauri), iOS (Tauri mobile), Web (Phoenix LiveView), Android (future).

## Architecture

```
┌─────────────────────────────────────────────────┐
│                    Clients                       │
│  ┌──────────┐  ┌──────────┐  ┌───────────────┐  │
│  │  Tauri    │  │  Tauri   │  │  Phoenix      │  │
│  │  Desktop  │  │  iOS     │  │  LiveView     │  │
│  │  (Svelte) │  │  (Svelte)│  │  (Web Client) │  │
│  └────┬─────┘  └────┬─────┘  └───────┬───────┘  │
│       │              │                │          │
│       │   SQLite     │   SQLite       │ Direct   │
│       │   (local)    │   (local)      │ Postgres │
│       └──────┬───────┴────────┬───────┘          │
│              │   Sync API     │                  │
│              ▼                ▼                  │
│  ┌─────────────────────────────────────────┐    │
│  │         Phoenix API (Elixir)            │    │
│  │  - REST sync endpoints                  │    │
│  │  - LiveView web client                  │    │
│  │  - Video upload/download (S3/R2/local)  │    │
│  │  - Data export (JSON/CSV)               │    │
│  └────────────────┬────────────────────────┘    │
│                   │                              │
│  ┌────────────────▼────────────────────┐        │
│  │  PostgreSQL                          │        │
│  │  (canonical cloud database)          │        │
│  └─────────────────────────────────────┘        │
└─────────────────────────────────────────────────┘
```

## Tech Stack

| Layer | Technology | Rationale |
|-------|-----------|-----------|
| Desktop/Mobile | Tauri 2 + Svelte 5 + JS/JSDoc | Minimal bundle, native performance |
| Web | Phoenix LiveView | Real-time, server-rendered, same Elixir backend |
| API | Phoenix (Elixir) | Concurrent, fault-tolerant, great for sync |
| Database (cloud) | PostgreSQL | Robust, Ecto-friendly |
| Database (local) | SQLite via tauri-plugin-sql | Offline-first |
| Video storage | Local filesystem + optional S3/R2 | User owns files |
| FSRS | ts-fsrs (client) / custom Elixir (server) | Spaced repetition |

## Core Features

### P0 — Must Have (MVP)

1. **Move CRUD** — Add, view, delete moves with name, category, video URL
2. **FSRS Drill** — Spaced repetition flashcard review (Again/Hard/Good/Easy)
3. **Progress Stats** — Card counts by state, category mastery, review history
4. **Data Export** — Export all data as JSON (moves, cards, reviews)
5. **Elixir API** — Phoenix REST API for sync + web access
6. **Web Client** — Phoenix LiveView that reads/writes the same data
7. **Sync Engine** — Local SQLite <-> Postgres bidirectional sync

### P1 — Should Have

8. **Video Upload** — Upload move videos to server, download on other devices
9. **Combo Builder** — Sequence atomic moves into combos
10. **Flow Graph** — Visualize move-to-move transitions
11. **Deck System** — Smart/manual study sets

### P2 — Nice to Have

12. **Battle Mode** — Timed challenge scoring
13. **Labs** — Project/set management
14. **ML Pose Detection** — On-device skeleton overlay

## Project Structure

```
tauri-breakdex/
├── src/                        # Svelte frontend (Tauri + web)
│   ├── main.js                 # Entry point
│   ├── App.svelte              # Root component with tab navigation
│   ├── db.js                   # SQLite database layer (JSDoc typed)
│   ├── fsrs.js                 # FSRS scheduling wrapper (JSDoc typed)
│   ├── sync.js                 # Sync engine (local <-> API)
│   ├── export.js               # Data export utilities
│   ├── index.css               # Lightning design system
│   └── screens/
│       ├── Arsenal.svelte      # Move list + add/delete
│       ├── Drill.svelte        # FSRS flashcard review
│       └── Stats.svelte        # Progress dashboard
├── src-tauri/                  # Tauri Rust backend
│   ├── src/lib.rs              # Tauri setup + SQLite migrations
│   ├── Cargo.toml
│   └── tauri.conf.json
├── server/                     # Elixir Phoenix backend
│   ├── mix.exs
│   ├── config/
│   ├── lib/
│   │   ├── breakdex/           # Domain logic (contexts)
│   │   │   ├── moves.ex        # Move context
│   │   │   ├── review.ex       # FSRS + review context
│   │   │   ├── sync.ex         # Sync logic
│   │   │   └── export.ex       # Data export
│   │   ├── breakdex_web/       # Web layer
│   │   │   ├── router.ex
│   │   │   ├── controllers/
│   │   │   │   ├── sync_controller.ex
│   │   │   │   └── export_controller.ex
│   │   │   └── live/
│   │   │       ├── arsenal_live.ex
│   │   │       ├── drill_live.ex
│   │   │       └── stats_live.ex
│   │   └── breakdex/
│   │       └── repo.ex
│   ├── priv/
│   │   └── repo/migrations/
│   └── test/
├── openspec/                   # Specs and change proposals
├── SPEC.md                     # This file
└── package.json
```

## Database Schema (Postgres — mirrors SQLite)

```sql
-- Moves
CREATE TABLE moves (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'other',
  video_url TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ  -- soft delete
);

-- FSRS Cards
CREATE TABLE fsrs_cards (
  entity_id UUID PRIMARY KEY REFERENCES moves(id) ON DELETE CASCADE,
  due TIMESTAMPTZ NOT NULL DEFAULT now(),
  stability FLOAT NOT NULL DEFAULT 0,
  difficulty FLOAT NOT NULL DEFAULT 0,
  elapsed_days INT NOT NULL DEFAULT 0,
  scheduled_days INT NOT NULL DEFAULT 0,
  reps INT NOT NULL DEFAULT 0,
  lapses INT NOT NULL DEFAULT 0,
  state INT NOT NULL DEFAULT 0,
  last_review TIMESTAMPTZ
);

-- Reviews
CREATE TABLE reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  move_id UUID NOT NULL REFERENCES moves(id) ON DELETE CASCADE,
  rating INT NOT NULL,
  reviewed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Sync tracking
CREATE TABLE sync_log (
  id BIGSERIAL PRIMARY KEY,
  entity_id UUID NOT NULL,
  entity_table TEXT NOT NULL,
  action TEXT NOT NULL,  -- 'create', 'update', 'delete'
  payload JSONB,
  client_id TEXT NOT NULL,
  server_seq BIGINT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

## Sync Protocol

**Strategy:** Timestamp-based last-write-wins with conflict detection.

1. Each client tracks `last_sync_at` timestamp
2. On sync: client sends changes since `last_sync_at` to `POST /api/sync/push`
3. Server applies changes, returns server changes since client's `last_sync_at` via `GET /api/sync/pull?since=<timestamp>`
4. Client applies server changes to local SQLite
5. Videos sync separately via `POST /api/videos/upload` and `GET /api/videos/:hash`

**API Endpoints:**

| Method | Path | Description |
|--------|------|-------------|
| POST | /api/sync/push | Push local changes to server |
| GET | /api/sync/pull | Pull server changes since timestamp |
| POST | /api/videos/upload | Upload video file |
| GET | /api/videos/:id | Download video file |
| GET | /api/export/json | Export all data as JSON |
| GET | /api/export/csv | Export reviews as CSV |

## Code Style

- **JavaScript** with JSDoc type annotations everywhere (no TypeScript)
- **Svelte 5** runes (`$state`, `$derived`, `$effect`) — no legacy reactive syntax
- **Elixir** standard formatting (`mix format`), contexts pattern, Ecto changesets
- **CSS** vanilla with custom properties (Lightning design system)
- **Naming:** snake_case for Elixir/SQL, camelCase for JS, kebab-case for CSS

## Testing Strategy

- **Frontend:** Manual visual testing via Tauri desktop + browser
- **Elixir:** ExUnit for contexts + controllers, integration tests for sync
- **Database:** Ecto sandbox for test isolation
- **E2E:** Future — Maestro for mobile, Playwright for web

## Boundaries

### Always Do
- Local-first: app works fully offline, sync is additive
- Data ownership: user can export everything at any time
- Minimal code: fewest lines that work correctly
- JSDoc all public functions

### Ask First
- Adding new database tables
- Changing sync protocol
- Adding new Elixir dependencies
- Deploying to external services

### Never Do
- Lock data behind authentication (auth is optional, for multi-device only)
- Store videos in the database (filesystem/object storage only)
- Break offline functionality
- Add TypeScript (JS + JSDoc only)
