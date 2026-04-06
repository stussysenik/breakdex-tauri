# Breakdex Tauri — Experiment Complete

## Status: Experiment / Archived

This repo was a technical exploration of building [Breakdex](https://github.com/stussysenik/breakdex) (a breakdance move trainer with FSRS spaced repetition) using Tauri 2 + Svelte 5 + Phoenix/Elixir.

The experiment validated key architecture decisions. The northstar is confirmed.

## Repositories

| Repo | Purpose | Status |
|------|---------|--------|
| [breakdex-flutter](https://github.com/stussysenik/breakdex-flutter) | **Primary** — Flutter native app (iOS, Android, macOS, Windows) | Active development |
| [breakdex-tauri](https://github.com/stussysenik/breakdex-tauri) | Tauri experiment + Phoenix backend | Archived (this repo) |
| [breakdex](https://github.com/stussysenik/breakdex) | Original prototype | Legacy |

## What This Experiment Validated

### Technical Decisions Confirmed

1. **Sync protocol works** — SQLite <-> Postgres bidirectional sync via timestamp-based last-write-wins, tested in both Svelte client and Phoenix API
2. **FSRS client-side scheduling works** — ts-fsrs on client with server validation via Phoenix
3. **Content-addressed media storage** — SHA-256 hash-based filenames for dedup across devices
4. **Phoenix API is the right backend** — REST sync + LiveView web from one Elixir codebase
5. **Google Drive is the right media storage** — $0 cost, users own data, REST API works on every platform

### Architecture Decisions Confirmed

1. **Flutter for native, not Tauri** — Flutter already has 40+ screens, 19 DB tables, native iOS plugins (AVFoundation, CoreML/Vision), pluggable storage providers. Tauri mobile can't compete with Flutter's native API access.
2. **CoreML/Vision works from Flutter** — Platform channels bridge to any native API. The Flutter app already runs 3D pose detection (17-joint skeleton via `VNDetectHumanBodyPose3DRequest`) and person segmentation (DeepLabV3) through Swift platform channels in `ios/Runner/VisionML.swift`.
3. **Google Drive over Supabase/Firebase for media** — User owns their data, $0 storage cost at any scale, `drive.file` scope is privacy-safe, REST API is identical across Dart/Swift/Kotlin/JS.
4. **Phoenix on Railway for metadata** — $5-20/mo for Postgres + sync API. Server stores moves, FSRS cards, reviews, and `drive_file_id` references. No video files touch the server.
5. **Svelte + vanilla JS + JSDoc is a valid web stack** — No TypeScript needed. JSDoc + `@ts-check` gives type safety without a build step. This remains an option for the web client if Phoenix LiveView is too heavy.

### Storage Evaluation Results

| Option | Cost at 1K users | Who stores the data | Verdict |
|--------|-----------------|---------------------|---------|
| **Google Drive API** | **$0** | User's own account (15GB free) | **Winner** |
| Supabase Storage | ~$150-300/mo | Your Supabase project | Good all-in-one, expensive for video at scale |
| Firebase Storage | ~$200-500/mo | Your Firebase project | Best SDKs, worst lock-in + $0.12/GB egress |
| Cloudflare R2 | ~$43/mo | Your Cloudflare account | Cheapest self-hosted, $0 egress |
| Railway volumes | ~$400+/mo | Your Railway account | Not designed for media storage |

## Northstar Architecture

```
┌─────────────────────────────────────────────────────────┐
│              Google Sign-In (auth everywhere)            │
└──────────────────────────┬──────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────┐
│            Phoenix API on Railway ($5-20/mo)             │
│    Postgres: moves, fsrs_cards, reviews, media meta     │
│    NO video files — just metadata + drive_file_id       │
└──────────────────────────┬──────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────┐
│          Google Drive (user's account, free 15GB)        │
│          Breakdex/media/{sha256}.ext                     │
│          Same REST API from every client                 │
└──────────┬──────────────┬──────────────┬────────────────┘
           │              │              │
     ┌─────▼──────┐ ┌────▼──────┐ ┌─────▼──────────┐
     │  Flutter    │ │   Web     │ │  Future Native │
     │  iOS/Droid  │ │  Svelte   │ │  Swift/Kotlin  │
     │  Mac/Win    │ │  or LV    │ │  (if needed)   │
     └────────────┘ └───────────┘ └────────────────┘
```

### Platform Coverage

| Platform | Solution | Native APIs |
|----------|----------|-------------|
| iOS | Flutter + platform channels | CoreML, Vision, AVFoundation, ARKit |
| Android | Flutter + platform channels | ML Kit, CameraX, MediaCodec |
| macOS | Flutter desktop + platform channels | CoreML, AVFoundation, AppKit (when needed) |
| Windows | Flutter desktop | Same codebase as mobile |
| Web | Svelte + Vite OR Phoenix LiveView | N/A (browser APIs only) |

Flutter gives full native API access on every platform through platform channels — CoreML, AVFoundation, Vision framework, camera, filesystem, sensors. No need for separate native Swift or Kotlin apps unless Flutter itself becomes a bottleneck.

### Custom Design Language — 100% Pixel Control

Flutter does NOT use native platform widgets. It paints every pixel via its own rendering engine (Skia/Impeller). This means:

- **Total UI ownership** — build your own design language from scratch, not constrained by Material, Cupertino, or AppKit
- **Pixel-identical across platforms** — your custom UI looks exactly the same on iOS, Android, macOS, and Windows
- **macOS = same UI as mobile** — no need to redesign for desktop. Your Lightning design system (Things + iA Writer inspired, Inter + IBM Plex Mono typography, custom category color palette) renders identically everywhere
- **Every animation, transition, and interaction is yours** — no platform UI fighting back

This is a major advantage over Tauri/Electron (constrained by browser CSS rendering) and native SwiftUI/Jetpack Compose (constrained by platform design guidelines). With Flutter, the app IS your design language — the platform is just a canvas.

The `breakdex-flutter` design system is fully tokenized: `colors.dart`, `spacing.dart`, `typography.dart`, `depth.dart`. One source of truth, rendered identically on every screen on every platform.

## GPU Shaders in Flutter — No Rust/Zig Needed

Flutter supports GLSL fragment shaders natively via `FragmentProgram`. The Skia/Impeller engine compiles them to Metal (Apple), Vulkan (Android/Windows), or OpenGL. No Rust, no Zig, no C++ — just Dart + GLSL.

```dart
// Load a custom shader
final program = await FragmentProgram.fromAsset('shaders/grain.frag');
final shader = program.fragmentShader()
  ..setFloat(0, time)
  ..setFloat(1, intensity);

// Use in CustomPainter
canvas.drawRect(rect, Paint()..shader = shader);
```

### Why Shaders Matter for Breakdex

| Shader | What it does | Where |
|--------|-------------|-------|
| **Animated grain** | Subtle noise drift on card backgrounds, tactile feel | Drill flashcards, Arsenal cards |
| **Glow pulse** | Breathing glow on the current due card, draws attention | Drill screen |
| **Category ambient** | Per-category color wash (footwork=blue, power=amber) | Move detail backgrounds |
| **Pose skeleton glow** | Neon glow on detected skeleton joints, futuristic feel | Move analysis overlay |
| **Mastery halo** | Animated ring around mastered moves in flow graph | Flow graph nodes |

### The Rendering Stack (Flutter)

```
GLSL Fragment Shaders  → per-pixel GPU effects (grain, glow, ambient)
CustomPainter          → force-directed graphs, pose overlay, particles
Skia/Impeller          → Flutter's rendering engine (paints everything)
Dart                   → widget tree, state, animation controllers
```

No Rust or Zig needed. Flutter compiles GLSL to native GPU instructions through Impeller. You write `.frag` files, put them in `shaders/`, load them from Dart. The GPU runs them at 60/120fps with zero CPU cost.

### Zig/Rust Verdict for Breakdex

**Not needed.** Flutter's platform channels bridge to native APIs (CoreML, AVFoundation) via Swift/Kotlin. GLSL shaders run on the GPU via Impeller. There's no performance gap that requires a systems language. Zig and Rust solve problems Breakdex doesn't have — custom memory management, bare-metal rendering, OS kernel interaction. Flutter + Dart + GLSL + Swift/Kotlin covers everything.

Zig/Rust ARE relevant for WSE via Tauri (Rust is Tauri's backend) — but Breakdex is Flutter, not Tauri.

## Roadmap

1. **Ship Flutter iOS** — primary app, 90% complete ([breakdex-flutter](https://github.com/stussysenik/breakdex-flutter))
2. **Flutter Android** — same codebase, enable target
3. **Implement Google Drive** — media sync across all devices (Flutter already has `googleapis` + `google_sign_in`)
4. **Add GLSL shaders** — grain texture, glow effects, category ambient backgrounds
5. **Web client** — deploy Svelte frontend via Vite or keep Phoenix LiveView
6. **Flutter macOS/Windows** — same codebase, enable targets

## What's in This Repo

Working code from the experiment:

- `src/` — Svelte 5 + vanilla JS + JSDoc frontend (Arsenal, Drill, Stats, Settings)
- `src-tauri/` — Tauri 2 Rust backend with SQLite migrations
- `server/` — **Phoenix/Elixir backend (reusable)** — REST sync API + LiveView web client
- `openspec/` — Spec-driven development proposals (media asset storage, cloud sync)
- `SPEC.md` — Full architecture specification
- `tasks/` — Implementation plans and task breakdowns

The Phoenix server (`server/`) is directly reusable as the API backend for Flutter and web clients.

## Key Learnings

- **Don't maintain two codebases doing the same thing.** Tauri + Flutter = double the work for marginal gain.
- **Flutter's platform channels are the escape hatch.** Any native API (CoreML, AVFoundation, etc.) is accessible — you're never locked out.
- **GLSL shaders work natively in Flutter.** No Rust/Zig/C++ needed. `FragmentProgram.fromAsset()` compiles to Metal/Vulkan/OpenGL.
- **Google Drive `drive.file` scope is underrated.** App-only access to user's Drive, $0 cost, works everywhere via REST.
- **JSDoc + `@ts-check` is enough.** TypeScript adds build complexity without meaningful benefit for a project this size.
- **Ship one thing first.** The Flutter iOS app is the launch vehicle. Everything else follows.
- **Shaders are shared knowledge.** GLSL works in both Flutter (via FragmentProgram) and Svelte/web (via WebGL). Write once, use in both products.
- **Rails when you need to make money.** If Breakdex ever needs subscriptions, premium features, or a marketplace — reach for Rails. `pay` gem, Stripe, `devise`, ActiveAdmin. Ship in an afternoon. Phoenix stays as the sync/real-time engine. Nobody IPO'd by picking the perfect stack — Shopify, GitHub, Airbnb, Coinbase all shipped messy Rails monoliths first and optimized later.
