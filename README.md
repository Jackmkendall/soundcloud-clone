# SoundCloud Clone — ad-free, for iPhone 14 Pro

A native SwiftUI clone of the SoundCloud app with **no ads anywhere**.
It uses SoundCloud's own private API v2 (the same backend the official app
uses), so Home, Search, user profiles, playback, and Likes all work with
real tracks.

## What works

- **Home** — live feed of real tracks (Latest / Hip-Hop / Electronic / Rock), pull-to-refresh
- **Search** — search Tracks and People; tapping a person opens their profile with all their tracks
- **Playback** — native HLS streaming (AVPlayer), mini-player bar, full-screen Now Playing
  with play/pause, next-track, and Like
- **Library** — liked tracks, saved on the phone and surviving restarts
- **No ads** — there is no ad layer in this app at all

## How the app is built (no Mac needed)

This repo is compiled by GitHub Actions on a macOS runner:

1. Push this folder to a GitHub repository.
2. The workflow `.github/workflows/build-ipa.yml` runs automatically
   (or run it manually from the Actions tab → "Build unsigned IPA").
3. Download the artifact **SoundCloudClone-unsigned-ipa** from the run.

## Install on your iPhone 14 Pro

The IPA from GitHub is unsigned, so sign it with a free Apple ID using
either tool (both run on Windows or Mac):

- **Sideloadly** (https://sideloadly.io) — easiest: drag the IPA in, enter
  your Apple ID, plug in the iPhone via USB, click Start.
- **AltStore** (https://altstore.io) — install AltStore on the phone first,
  then sync the IPA to it.

Note: a free Apple ID re-signs the app every 7 days; AltStore/Sideloadly
refresh it automatically when your phone is on the same Wi‑Fi as your PC.

## If you ever get a Mac

Run `xcodegen generate` in this folder (after `brew install xcodegen`),
open the generated `SoundCloudClone.xcodeproj` in Xcode, plug in the iPhone,
and press Run.

## Known limits

- SoundCloud's official app also has login/follows/uploads; this clone covers
  listening, search, profiles, and Likes (login would need an OAuth flow).
- The API client id is scraped live from soundcloud.com, so it self-heals when
  SoundCloud rotates it; a fallback id is baked in.