# NoteFX - Forex Trading Journal

A cross-platform Flutter app for logging forex trades with a flexible checklist system, LAN sync between PC and mobile, and QR-based data exchange.

## Features

- **Trading Journal**: Log entries with pair, direction (LONG/SHORT), lot size, SL/TP levels
- **Customizable Checklist**: Configure entry conditions with weighted scoring and veto warnings
- **LAN Sync**: Sync data between PC (desktop) and mobile devices via QR code scanner
- **Statistics**: Track win rate, P&L by plan and currency pair
- **Export**: Export trade history to Excel

## Platforms

- Linux Desktop ✅
- Android ✅
- iOS ⬜ (requires Mac build environment)
- Windows ✅

## Getting Started

### Prerequisites

- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0 < 4.0.0

### Installation

```bash
flutter pub get
flutter run
```

### Build APK

```bash
flutter build apk --release
```

### Build iOS IPA (macOS only)

```bash
flutter build ios --release
```

## Sync Setup

1. Start the PC server from the app's Settings
2. On mobile, scan the QR code displayed on PC
3. Data syncs automatically via local network

## License

MIT
