# File Manager Pro / مدیر فایل حرفه‌ای

A professional cross-platform file manager built with **Flutter + Riverpod**, targeting **Windows** and **Android** (Linux supported for development/testing).

## Architecture

Clean Architecture with platform adapters — the UI and application layers never touch platform APIs directly:

```
lib/
├── domain/            # Pure entities + FileSystemRepository contract
├── data/              # Platform adapters
│   ├── local/         #   dart:io adapter (Linux/dev, Android app dirs)
│   ├── windows/       #   Win32 FFI: drive enumeration + Recycle Bin (SHFileOperation)
│   └── android/       #   SAF (content:// URIs) via MethodChannel + dart:io fallback
├── application/       # Services: ZIP (archive package), isolate-based search
├── state/             # Riverpod controllers (browse, selection, clipboard,
│                      #   operations queue, bookmarks, recents, search, settings)
├── ui/                # Adaptive shell (dual-pane desktop / single-pane mobile),
│                      #   preview screen, search sheet, operations sheet, dialogs
└── l10n/              # fa + en (generated with `flutter gen-l10n`)
```

## Features

- Browse/copy/move/delete/rename/create-folder, hidden files toggle
- Back/forward history, breadcrumbs, sorting (natural name order)
- Multi-select with copy/cut/delete/compress/extract bar
- ZIP compression & extraction (with zip-slip protection)
- Recursive search (runs off the UI isolate)
- Preview: images, text files, metadata for everything else
- "Open with system" (ShellExecute on Windows, ACTION_VIEW on Android)
- Operation queue with live progress + auto refresh on settle
- Bookmarks & recents (persisted), dual-pane mode, dark/light theme
- Persian (RTL) + English UI

## Build

```bash
flutter pub get
flutter gen-l10n

# Windows (on a Windows machine)
flutter build windows --release

# Android (on a machine with the Android SDK)
flutter build apk --release
```

## Development checks

```bash
flutter analyze
flutter test
```

## Android permissions

`AndroidManifest.xml` requests `MANAGE_EXTERNAL_STORAGE`; the app falls back to
SAF tree access (`ACTION_OPEN_DOCUMENT_TREE`) via the `pickSafTree` channel
method when full access is not granted.
