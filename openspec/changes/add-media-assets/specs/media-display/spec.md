# Media Display

## Overview
Photos and videos attached to moves display inline in both Arsenal (move cards) and Drill (flashcards). Legacy `video_url` entries continue to work alongside new local media.

## ADDED Requirements

### Requirement: REQ-MD-01 Media Gallery on Move Cards
The system SHALL display attached media as a compact gallery on Arsenal move cards.

#### Scenario: Move has one photo
- **Given** a move has one photo attached
- **When** it renders in the Arsenal list
- **Then** a thumbnail image displays on the move card
- **And** tapping the thumbnail opens a larger preview

#### Scenario: Move has multiple media
- **Given** a move has 3 attached files (2 photos, 1 video)
- **When** it renders in Arsenal
- **Then** the first media shows as thumbnail with a "+2" badge
- **And** tapping opens a gallery view

#### Scenario: Move has video_url but no local media
- **Given** a move has `video_url` set but no `media` rows
- **When** it renders in Arsenal
- **Then** the existing video link icon displays (backward compatible)

### Requirement: REQ-MD-02 Media Player in Drill Flashcards
The Drill screen SHALL display attached media inline when a flashcard is revealed.

#### Scenario: Revealed card with video
- **Given** a due card has a local video attached
- **When** the user reveals the flashcard
- **Then** the video plays inline with controls (play, pause, scrub)
- **And** the video uses the local file path (no network needed)

#### Scenario: Revealed card with photo
- **Given** a due card has a photo attached
- **When** the user reveals the flashcard
- **Then** the photo displays full-width in the card

#### Scenario: Revealed card with legacy video_url
- **Given** a due card has `video_url` but no local media
- **When** the user reveals the flashcard
- **Then** the existing embed/video/link behavior works unchanged

### Requirement: REQ-MD-03 Resolvable Media URLs
The system MUST provide a `getMediaUrl()` function that resolves the best available URL for any media entry.

#### Scenario: Media has local_path (Tauri)
- **Given** media with `local_path` set
- **When** `getMediaUrl()` is called
- **Then** it returns a `convertFileSrc()` URL for the local file (Tauri asset protocol)

#### Scenario: Media has remote_url only (web)
- **Given** media with `remote_url` set but no `local_path`
- **When** `getMediaUrl()` is called
- **Then** it returns the `remote_url` for server-hosted display

#### Scenario: Media has neither path
- **Given** media with both paths null
- **When** `getMediaUrl()` is called
- **Then** it returns null and the UI shows a placeholder

## MODIFIED Requirements

### Requirement: REQ-MD-04 Drill videoInfo Extended
The Drill screen SHALL check local media first, then fall back to `video_url` for display.

#### Scenario: Card with both local media and video_url
- **Given** a card has local media AND a legacy `video_url`
- **When** the flashcard is revealed
- **Then** local media takes priority and displays
- **And** `video_url` is ignored (not shown twice)
