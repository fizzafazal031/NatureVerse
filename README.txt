# NatureVerse Gemini Update

This archive contains:
- `backend/` — Gemini-backed FastAPI service.
- `lib/` — the supplied Flutter lib folder, with only the AI service timeout extended.

The existing Flutter screen widgets and Firebase detection-history service were preserved.
The Flutter app continues to call the same backend endpoint paths.

See `backend/README.md` for setup and API-key configuration.
The Flutter app's full root project (including `pubspec.yaml` and `android/`) was not part
of the uploads, so this archive cannot be a complete runnable Flutter project by itself.
