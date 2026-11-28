# LAN Sync with QR Code Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Complete the LAN sync feature by adding QR code display on the PC server, a QR scanner on the phone client, auto-sync upon scanning (variant B), fixing the PC copy-URL button, and auto-pulling on phone startup.

**Architecture:** PC runs `SyncServer` (HTTP). PC's SyncScreen renders a QR code of its LAN URL using `qr_flutter`. Phone's SyncScreen has a "Quét mã QR" button using `mobile_scanner`, which scans the URL, saves it to `shared_preferences`, and triggers an immediate sync (`pull` + `push`). Additionally, `AppState.init()` performs a silent background `pull` on startup if a saved URL exists.

**Tech Stack:** Flutter, `qr_flutter`, `mobile_scanner`, `shared_preferences`, `dart:io` HttpServer.

**Spec:** `docs/superpowers/specs/2026-11-28-lan-sync-qr-design.md`

## Global Constraints
- Target platforms: Linux (PC server/primary), Android (Phone secondary).
- State persistence: Local sync URL stored via `shared_preferences`, not synced over LAN.
- Conflict resolution: `updatedAt` comparison (newest wins, PC primary).

## Review Focus
1. **Camera permission denied**: App must catch camera exceptions gracefully and show a snackbar instead of crashing.
2. **Invalid QR scanned**: Scanner must validate that the scanned string starts with `http://` before saving.
3. **Network timeout on startup auto-pull**: Silent try/catch so startup is never blocked if PC is offline.
4. **Copy URL fix**: Clicking copy on PC must successfully place the URL into system clipboard and notify the user.

---

### Task 1: Dependencies and Android Manifest

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Consumes: None
- Produces: New packages available in Dart code, Camera permission declared for Android.

- [ ] **Step 1: Add dependencies to `pubspec.yaml`**

Add `qr_flutter: ^4.1.0`, `mobile_scanner: ^5.2.0`, `shared_preferences: ^2.3.2` under `dependencies`.

- [ ] **Step 2: Add CAMERA permission to `android/app/src/main/AndroidManifest.xml`**

Add `<uses-permission android:name="android.permission.CAMERA" />` inside `<manifest>`.

- [ ] **Step 3: Run pub get**

Run: `/home/thien/.local/flutter/bin/flutter pub get`
Expected: Exit code 0, packages installed successfully.

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml android/app/src/main/AndroidManifest.xml
git commit -m "feat: add qr_flutter, mobile_scanner, shared_preferences and camera permission"
```

---

### Task 2: QR Scanner Dialog / Screen and Storage Helpers

**Files:**
- Create: `lib/ui/widgets/qr_scan_dialog.dart`
- Create: `lib/services/sync_prefs.dart`

**Interfaces:**
- Produces: `SyncPrefs.saveUrl(String)`, `SyncPrefs.getUrl()`, `QrScanDialog` widget returning scanned URL string.

- [ ] **Step 1: Create `lib/services/sync_prefs.dart`**

```dart
import 'package:shared_preferences/shared_preferences.dart';

class SyncPrefs {
  static const _key = 'sync_server_url';

  static Future<void> saveUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, url);
  }

  static Future<String?> getUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }
}
```

- [ ] **Step 2: Create `lib/ui/widgets/qr_scan_dialog.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScanDialog extends StatefulWidget {
  const QrScanDialog({super.key});

  @override
  State<QrScanDialog> createState() => _QrScanDialogState();
}

class _QrScanDialogState extends State<QrScanDialog> {
  bool _found = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quét mã QR máy PC'),
      ),
      body: MobileScanner(
        onDetect: (capture) {
          if (_found) return;
          final barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            final raw = barcode.rawValue;
            if (raw != null && (raw.startsWith('http://') || raw.startsWith('https://'))) {
              _found = true;
              Navigator.pop(context, raw);
              break;
            }
          }
        },
      ),
    );
  }
}
```

- [ ] **Step 3: Commit**

```bash
git add lib/services/sync_prefs.dart lib/ui/widgets/qr_scan_dialog.dart
git commit -m "feat: add SyncPrefs and QrScanDialog widget"
```

---

### Task 3: Update SyncScreen and AppState for Auto-Sync & QR Display

**Files:**
- Modify: `lib/state/app_state.dart`
- Modify: `lib/ui/screens/sync_screen.dart`

**Interfaces:**
- Consumes: `SyncPrefs`, `QrScanDialog`, `SyncClient`
- Produces: Updated SyncScreen with PC QR view, phone QR scanner button, fixed copy URL button, and startup auto-pull.

- [ ] **Step 1: Add auto-pull to `lib/state/app_state.dart`**

In `AppState.init()`, at the end, add:
```dart
    // Tự động pull ngầm từ PC nếu đã lưu URL
    _tryAutoPull();
```
And add method:
```dart
  Future<void> _tryAutoPull() async {
    try {
      final url = await SyncPrefs.getUrl();
      if (url != null && url.isNotEmpty) {
        await SyncClient().pull(url);
        await reloadAll();
      }
    } catch (_) {}
  }
```
*(Make sure to import `sync_prefs.dart` and `export_service.dart` or `SyncClient` in app_state.dart).*

- [ ] **Step 2: Update `lib/ui/screens/sync_screen.dart`**

- Import `qr_flutter/qr_flutter.dart`, `services/sync_prefs.dart`, `widgets/qr_scan_dialog.dart`, `services/export_service.dart` (for SyncClient).
- In `initState`, load saved URL into `_urlCtrl`.
- On PC server running: render `QrImageView(data: _serverUrl!, size: 200)`.
- Fix copy button: use `Clipboard.setData(ClipboardData(text: _serverUrl!))` + SnackBar.
- Add "Quét mã QR" button next to TextField on Phone: opens `QrScanDialog`, gets scanned URL, saves to `SyncPrefs`, sets `_urlCtrl.text`, and immediately runs `_syncNow()`.

- [ ] **Step 3: Verify build / analyze**

Run: `/home/thien/.local/flutter/bin/flutter analyze lib/`
Expected: No errors.

- [ ] **Step 4: Commit**

```bash
git add lib/state/app_state.dart lib/ui/screens/sync_screen.dart
git commit -m "feat: complete LAN sync with QR display, scanner, copy fix, and startup auto-pull"
```
