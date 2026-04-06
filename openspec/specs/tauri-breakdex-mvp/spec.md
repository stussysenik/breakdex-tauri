# Breakdex Tauri MVP

## Overview
Minimal cross-platform port of breakdex-flutter using Tauri 2, React, TypeScript, and SQLite.

## Target Platforms
- macOS (desktop) - primary dev target
- iOS (via Tauri 2 mobile)
- Android (via Tauri 2 mobile — requires Android Studio setup)
- Web (via Vite static build)

## MVP Features

### Arsenal (Move Library)
- List all moves with name, category, and optional video URL
- Add new moves with name, category selection, and video URL
- Delete moves
- Filter by category (footwork, freeze, power, toprock, combo, other)

### Drill (FSRS Review)
- Load due cards based on FSRS scheduling
- Flashcard UI with tap-to-reveal
- Rate: Again / Hard / Good / Easy
- Session progress tracking
- Completion screen with review count

### Progress (Stats)
- Total moves count
- Total reviews and today's reviews
- Cards by FSRS state (New, Learning, Review, Relearning)
- Category mastery percentages

## Data Model

### moves
| Column | Type | Description |
|--------|------|-------------|
| id | TEXT PK | UUID |
| name | TEXT | Move name |
| category | TEXT | Category slug |
| video_url | TEXT? | Optional video URL |
| notes | TEXT? | Optional notes |
| created_at | TEXT | ISO datetime |

### fsrs_cards
| Column | Type | Description |
|--------|------|-------------|
| entity_id | TEXT PK | References moves.id |
| due | TEXT | Next review datetime |
| stability | REAL | FSRS stability |
| difficulty | REAL | FSRS difficulty |
| elapsed_days | INT | Days since last review |
| scheduled_days | INT | Scheduled interval |
| reps | INT | Total repetitions |
| lapses | INT | Number of lapses |
| state | INT | 0=New, 1=Learning, 2=Review, 3=Relearning |
| last_review | TEXT? | Last review datetime |

### reviews
| Column | Type | Description |
|--------|------|-------------|
| id | TEXT PK | UUID |
| move_id | TEXT FK | References moves.id |
| rating | INT | 1=Again, 2=Hard, 3=Good, 4=Easy |
| reviewed_at | TEXT | ISO datetime |

## Architecture
- **Frontend**: React + TypeScript + Vite
- **Backend**: Rust (Tauri 2) with tauri-plugin-sql (SQLite)
- **FSRS**: ts-fsrs v5 npm package (client-side scheduling)
- **State**: React useState/useCallback (no external state library)
- **Styling**: Vanilla CSS with CSS custom properties

## Non-goals (for MVP)
- Cloud sync
- Video recording/editing
- Combo builder
- Flow graph
- Battle mode
- Labs/projects
- ML pose detection
- Authentication
