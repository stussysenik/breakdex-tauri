# Lessons Learned

## 2026-04-06: Cloud sync was completely broken

**Issue:** `trackChange()` was exported from `sync.js` but never imported or called anywhere.
All CRUD operations in `db.js` silently skipped change tracking, meaning push sync always
sent 0 changes to the server.

**Root cause:** The sync engine and database layer were built as separate modules without
wiring them together. The `sync_changes` table creation in `trackChange` is lazy
(`CREATE TABLE IF NOT EXISTS`), so it was never even created.

**Fix:** Import `trackChange` in `db.js` and call it after every mutation.

**Rule:** After building a sync/tracking system, always verify the integration point exists
with a simple grep: `grep -r "trackChange" src/` should show both the definition AND call sites.

## 2026-04-06: iOS simulator build has pre-existing linker error

**Issue:** `npx tauri ios dev "iPhone 16 Pro"` fails with:
```
Undefined symbols for architecture arm64:
  "__swift_FORCE_LOAD_$_swiftCompatibility56"
  "__swift_FORCE_LOAD_$_swiftCompatibilityConcurrency"
```

**Root cause:** Tauri 2.10 + Xcode 26.4 toolchain mismatch. The `libapp.a` references
Swift compatibility libraries not present in the newer Xcode SDK.

**Workaround:** macOS desktop build works fine. Web (Vite) build works fine.
The iOS build likely needs a Tauri CLI update or Xcode version pin.

**Rule:** Always verify the iOS build works independently before making code changes that
depend on simulator testing. Check `npx tauri ios dev` first.
