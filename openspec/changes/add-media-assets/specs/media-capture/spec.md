# Media Capture

## Overview
Users can attach photos and videos to moves from their device. Files are stored locally in the app data directory using content-addressed storage (SHA-256 hash filenames).

## ADDED Requirements

### Requirement: REQ-MC-01 File Picker Integration
The system SHALL allow users to pick photos and videos from their device using the native file picker dialog.

**Accepted formats:** JPEG, PNG, HEIC (photos); MP4, MOV, WebM (videos)
**Max file size:** 500MB (soft limit with warning)

#### Scenario: User picks a video from device
- **Given** the user is adding or editing a move
- **When** they tap "Add Photo/Video"
- **Then** the native file picker opens filtered to image/video types
- **And** the selected file is copied to `$APPDATA/breakdex/media/{sha256}.{ext}`
- **And** a `media` row is inserted with hash, mime_type, size_bytes, and local_path

#### Scenario: User picks multiple files
- **Given** the user is on a move detail
- **When** they pick a second file for the same move
- **Then** both media entries exist for that move
- **And** both display in order of creation

#### Scenario: Duplicate file detection
- **Given** a file with hash `abc123` already exists locally
- **When** the user picks the same file again (same content)
- **Then** no duplicate file is written to disk
- **And** a new `media` row is created pointing to the existing hash

### Requirement: REQ-MC-02 Media Database Schema
The system MUST create a `media` table that stores metadata for all attached files.

#### Scenario: Media table created on migration
- **Given** the app starts for the first time (or upgrades)
- **When** SQLite migrations run
- **Then** a `media` table exists with columns: id, move_id, hash, filename, mime_type, size_bytes, local_path, remote_url, created_at
- **And** a foreign key constraint links move_id to moves.id with CASCADE delete

### Requirement: REQ-MC-03 Media Deletion
The system SHALL remove the database row when media is deleted. File cleanup MUST happen when no other media rows reference the same hash.

#### Scenario: Delete media that is unique
- **Given** a media entry with hash `abc123` attached to one move
- **When** the user deletes that media
- **Then** the `media` row is removed
- **And** the file `$APPDATA/breakdex/media/abc123.ext` is deleted from disk

#### Scenario: Delete media with shared hash
- **Given** two media entries both reference hash `abc123`
- **When** the user deletes one
- **Then** only the `media` row is removed
- **And** the file on disk is preserved (other row still references it)

### Requirement: REQ-MC-04 Cascading Delete on Move Removal
When a move is deleted, the system MUST cascade-delete all its media entries.

#### Scenario: Move with media is deleted
- **Given** a move has 3 attached media files
- **When** the user deletes the move
- **Then** all 3 `media` rows are deleted (CASCADE)
- **And** files with no remaining references are cleaned from disk

## MODIFIED Requirements

### Requirement: REQ-MC-05 Arsenal Add Form Gains Media Picker
The Arsenal "Add Move" form SHALL include an "Add Photo/Video" button alongside the existing video URL input.

#### Scenario: Add move with photo
- **Given** the user opens the add move form
- **When** they pick a photo and fill in the name
- **Then** the move is created with the media attached
- **And** a thumbnail preview shows in the form before submitting

### Requirement: REQ-MC-06 Tauri Plugin Dependencies
The Tauri app MUST register `tauri-plugin-fs` and `tauri-plugin-dialog` at startup.

#### Scenario: Plugins registered at startup
- **Given** the Tauri app initializes
- **When** plugins load
- **Then** `tauri-plugin-fs` and `tauri-plugin-dialog` are available
- **And** the app can read/write to the app data directory
