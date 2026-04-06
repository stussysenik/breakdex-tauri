# Media Sync

## Overview
Binary media files sync separately from data. Metadata (the `media` table rows) flows through the existing sync_changes mechanism. Binary files upload/download via dedicated endpoints.

## ADDED Requirements

### Requirement: REQ-MS-01 Media Metadata Syncs with Data
The system MUST track media table changes through the existing `trackChange()` mechanism, same as moves/cards/reviews.

#### Scenario: New media triggers sync change
- **Given** the user attaches a photo to a move
- **When** the media row is inserted
- **Then** `trackChange(id, "media", "create", payload)` is called
- **And** the change appears in `sync_changes` for the next push

#### Scenario: Deleted media triggers sync change
- **Given** the user deletes a media entry
- **When** the media row is removed
- **Then** `trackChange(id, "media", "delete", {id})` is called

### Requirement: REQ-MS-02 Binary Upload on Push
The system SHALL upload unsynced binary files to the server after data sync push completes.

#### Scenario: Push with new local media
- **Given** 2 media entries have `local_path` but no `remote_url`
- **When** sync push runs
- **Then** data changes push first (existing behavior)
- **Then** each unsynced file uploads via `POST /api/media/upload` (multipart: file + hash + mime_type)
- **And** on success, `media.remote_url` is updated with the server URL
- **And** a progress indicator shows upload status

#### Scenario: Push with already-synced media
- **Given** all media entries have `remote_url` set
- **When** sync push runs
- **Then** no binary uploads occur (only data sync)

#### Scenario: Upload fails mid-sync
- **Given** 3 files need uploading and the 2nd fails
- **When** the upload fails
- **Then** the 1st file's `remote_url` is preserved
- **And** the 2nd and 3rd remain unsynced for next attempt
- **And** data sync is not rolled back

### Requirement: REQ-MS-03 Binary Download on Pull
The system SHALL download missing binary files from the server after data sync pull completes.

#### Scenario: Pull introduces new media from another device
- **Given** sync pull brings 2 new media rows with `remote_url` but no `local_path`
- **When** pull completes
- **Then** each file downloads via `GET /api/media/:hash`
- **And** saved to `$APPDATA/breakdex/media/{hash}.{ext}`
- **And** `media.local_path` is updated

#### Scenario: File already exists locally (dedup)
- **Given** a pulled media entry has hash `abc123`
- **And** `$APPDATA/breakdex/media/abc123.mp4` already exists
- **When** download check runs
- **Then** no download occurs
- **And** `local_path` is set to the existing file path

### Requirement: REQ-MS-04 Phoenix Media Controller
The Phoenix server MUST provide upload and download endpoints for binary media files.

#### Scenario: Upload endpoint
- **Given** a POST to `/api/media/upload` with multipart body containing `file`, `hash`, `mime_type`
- **When** the server receives it
- **Then** the file is saved to `priv/static/uploads/{hash}.{ext}`
- **And** response returns `{hash, url, size_bytes}`

#### Scenario: Download endpoint
- **Given** a GET to `/api/media/:hash`
- **When** the file exists
- **Then** the binary is streamed with correct Content-Type header

#### Scenario: Download non-existent file
- **Given** a GET to `/api/media/:hash` for unknown hash
- **When** the file doesn't exist
- **Then** 404 is returned

### Requirement: REQ-MS-05 Apply Server Changes for Media Table
The `applyServerChange()` function in `sync.js` MUST handle media table changes.

#### Scenario: Server pushes media create
- **Given** a media create change arrives from server
- **When** applied locally
- **Then** `INSERT OR REPLACE INTO media` runs with the payload
- **And** `local_path` is null until binary downloads

#### Scenario: Server pushes media delete
- **Given** a media delete change arrives from server
- **When** applied locally
- **Then** the `media` row is removed
- **And** the local file is cleaned up if no other rows reference the hash

## MODIFIED Requirements

### Requirement: REQ-MS-06 Sync Function Extended
The `sync()` function in `sync.js` SHALL gain a media sync phase after data sync.

#### Scenario: Full sync with media
- **Given** there are data changes and unsynced media
- **When** `sync()` is called
- **Then** execution order is: push data → push media binaries → pull data → pull media binaries
- **And** the result includes `{pushed, pulled, mediaUploaded: number, mediaDownloaded: number}`

### Requirement: REQ-MS-07 Phoenix LiveView Upload
The web Arsenal LiveView SHALL support file upload for moves.

#### Scenario: Web user uploads a video
- **Given** the user is on the web Arsenal page
- **When** they add a move and attach a video file
- **Then** the file uploads via LiveView's built-in upload system
- **And** a `media` row is created in Postgres with `remote_url` set
