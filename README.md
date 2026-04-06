# Breakdex Tauri — Experiment Complete

## Status: Experiment / Archived

This repo was an exploration of building Breakdex (a breakdance move trainer with FSRS spaced repetition) using **Tauri 2 + Svelte 5 + Phoenix/Elixir**.

The experiment is complete. We've validated the architecture decisions and the northstar is clear.

## What We Proved

- Tauri 2 + Svelte 5 works for cross-platform desktop/web/mobile from one JS codebase
- Phoenix LiveView delivers a proper web experience (real DOM, fast, accessible)
- The sync protocol (SQLite <-> Postgres, last-write-wins) works bidirectionally
- FSRS spaced repetition runs client-side via ts-fsrs with server validation

## The Decision: Flutter + Phoenix

After evaluating Tauri, Flutter, native Swift, and native Kotlin — the winning architecture is:

```
Flutter (one codebase)              Phoenix LiveView (web)
├── iOS          ← native           ├── Web client (real DOM, fast load)
├── Android      ← native           └── Shares same Postgres backend
├── macOS        ← desktop
└── Windows      ← desktop
    │                                    │
    └──────── Both talk to ──────────────┘
                    │
          Phoenix API on Railway ($5-20/mo)
                    │
          Google Drive (user's own storage, free)
```

### Why Flutter Wins for Native

- All native APIs (camera, video editing, ML pose detection, filesystem)
- One codebase for iOS + Android + macOS + Windows
- The Flutter version (`breakdex-flutter`) is already production-grade: 40+ screens, 19 database tables, native iOS plugins for AVFoundation video editing, Apple Vision 3D pose detection, pluggable cloud storage providers (Google Drive, iCloud, S3)
- No need for separate native Swift or Kotlin — Flutter bridges to native when needed

### Why Phoenix LiveView Wins for Web

- Flutter web loads a 2-5MB WASM blob, renders to canvas, no real DOM
- Phoenix LiveView is server-rendered HTML — fast, accessible, SEO-friendly, feels like a real website
- Already built in this repo (`server/lib/breakdex_web/live/`)
- Users checking drill schedules on a work laptop get a proper web experience

### Why Not Tauri

- Tauri desktop works but Flutter macOS covers the same need with one fewer codebase
- Tauri mobile is limited compared to Flutter's mature iOS/Android support
- Maintaining Tauri + Flutter = two codebases doing the same thing
- For an indie dev, shipping one codebase fast beats maintaining two

## Media Storage: Google Drive

We evaluated five options for video/photo storage:

| Option | Cost at 1K users | Who pays | Verdict |
|--------|-----------------|----------|---------|
| **Google Drive API** | **$0** | User (their 15GB) | **Winner** |
| Supabase Storage | ~$150-300/mo | You | Good all-in-one, expensive at scale |
| Firebase Storage | ~$200-500/mo | You | Best SDKs, worst lock-in + egress costs |
| Cloudflare R2 | ~$43/mo | You | Cheapest self-hosted, no egress |
| Railway volumes | ~$400+/mo | You | Not designed for media |

Google Drive wins because:
- **$0 cost** regardless of user count — users store on their own Drive
- **`drive.file` scope** — app can only see files it created, privacy-safe
- **REST API is identical** across Flutter (Dart), Swift, Kotlin, and web (JS)
- **Already integrated** in `breakdex-flutter` via `googleapis` + `google_sign_in`
- **Users own their data** — if you shut down, their videos are still in their Drive

## Northstar Roadmap

1. **Ship Flutter on iOS** — it's 90% there (`~/Desktop/breakdex-flutter`)
2. **Flutter Android** — same codebase, enable the target
3. **Phoenix LiveView web** — already built here, add media display
4. **Flutter macOS desktop** — same codebase, enable the target
5. **Implement Google Drive** for media sync across all platforms

## Architecture

```
┌─────────────────────────────────────────────────────┐
│            Google Sign-In (auth everywhere)          │
└────────────────────────┬────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────┐
│          Phoenix API on Railway ($5-20/mo)           │
│  Postgres: moves, fsrs_cards, reviews, media meta   │
│  NO video files — just metadata + drive_file_id     │
└────────────────────────┬────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────┐
│        Google Drive (user's account, free 15GB)      │
│        Breakdex/media/{sha256}.ext                   │
│        Same REST API from every client               │
└───────┬────────────┬────────────┬───────────────────┘
        │            │            │
  ┌─────▼─────┐ ┌────▼─────┐ ┌───▼──────────┐
  │  Flutter   │ │  Phoenix │ │  Future      │
  │  iOS/Droid │ │  LiveView│ │  Native      │
  │  Mac/Win   │ │  (Web)   │ │  Swift/KT    │
  └────────────┘ └──────────┘ └──────────────┘
```

## What's in This Repo

Even though the northstar is Flutter, this repo contains working code:

- `src/` — Svelte 5 frontend (Arsenal, Drill, Stats, Settings screens)
- `src-tauri/` — Tauri 2 Rust backend with SQLite migrations
- `server/` — Phoenix/Elixir backend (REST sync API + LiveView web client)
- `openspec/` — Spec-driven development proposals
- `SPEC.md` — Full architecture specification

The Phoenix server (`server/`) is reusable — it's the same backend for Flutter and web.

## Links

- **Flutter version (primary):** https://github.com/stussysenik/breakdex-flutter
- **This repo (Tauri experiment):** https://github.com/stussysenik/breakdex
