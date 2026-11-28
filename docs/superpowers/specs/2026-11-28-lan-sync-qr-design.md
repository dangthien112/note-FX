# Design: LAN Sync với QR Code (PC chủ, Phone phụ)

## Mục tiêu
- PC là nguồn dữ liệu chính. Phone chỉ dùng khi không ở PC.
- Quét QR trên Phone → lưu địa chỉ PC → **tự động sync ngay** (pull dữ liệu PC về + push lệnh phone lên PC).
- App mở lại trên Phone: tự pull dữ liệu mới nhất từ PC (nếu đã từng quét QR) — nền, không chặn UI.

## Thành phần hiện có (giữ nguyên)
- `SyncServer` (PC): HTTP server port 8790–8798, `/pull`, `/push`, `/health`.
- `SyncClient` (Phone): `pull()` + `push()` → merge theo `updatedAt` (mới hơn thắng).
- `ExportService.exportAllJson()` / `importAllJson()`: backup + sync payload.

## Thay đổi mới

### 1. Dependencies (`pubspec.yaml`)
```yaml
dependencies:
  qr_flutter: ^4.1.0          # render QR trên PC
  mobile_scanner: ^5.2.0      # camera scan QR trên Android/iOS
  shared_preferences: ^2.3.2  # lưu syncUrl riêng từng thiết bị (không sync qua LAN)
```

### 2. `SyncScreen` (cả PC + Phone dùng chung)
| Khu vực | PC (Desktop) | Phone (Mobile) |
|---------|--------------|----------------|
| Server URL hiển thị | Hiện URL + **QR code** (`qr_flutter.QrImageView`) | Ẩn phần server |
| Nút "Quét mã QR" | Ẩn | **Hiện** (OutlinedButton.icon, `Icons.qr_code_scanner`) |
| Khi quét xong | — | Parse URL → validate → lưu `shared_preferences` (key: `sync_server_url`) → gán `_urlCtrl` → **tự gọi `_syncNow()`** (B) |
| Nút "Đồng bộ" | Ẩn (PC không pull từ phone) | Hiện — dùng URL đã lưu/đã nhập |
| Copy URL | **Sửa** nút copy (hiện tại no-op) → `Clipboard.setData` + snackbar | Giống PC |

### 3. Tự pull khi mở app
- Trong `AppState.init()`: sau khi load xong local data → nếu `SharedPreferences` có `sync_server_url` → chạy nền `SyncClient.pull(url)` (try/catch silent, không set `syncing=true` để không chặn UI). Pull xong → `reloadAll()`.

### 4. Android manifest (`android/app/src/main/AndroidManifest.xml`)
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.INTERNET" />
```
(Flutter template đã có INTERNET; chỉ thêm CAMERA).

### 5. Lưu ý bảo mật / UX
- `sync_server_url` lưu cục bộ (`shared_preferences`), **không** merge qua LAN → mỗi phone có thể kết PC khác nhau.
- QR chứa `http://192.168.x.x:port` — chỉ dùng trong LAN, không cần auth (yêu cầu: cùng Wi-Fi, trust network).
- Nút copy URL trên PC bây giờ hoạt động đúng (hiện tại bị no-op).

## Giao diện mới (sketch text)

```
PC SyncScreen:
┌──────────────────────────────────────┐
│ Server đồng bộ (mở trên PC)  [ON]    │
│ ┌──────────────────────────────────┐ │
│ │  QR CODE (300x300)               │ │
│ │  http://192.168.1.15:8790        │ │
│ │  [Copy]                          │ │
│ └──────────────────────────────────┘ │
│ Phone: quét QR → tự đồng bộ          │
└──────────────────────────────────────┘

Phone SyncScreen:
┌──────────────────────────────────────┐
│ Đồng bộ với PC                       │
│ ┌──────────────────────────────────┐ │
│ │ http://192.168.1.15:8790  [Scan] │ │ ← Saved URL + nút Quét QR
│ └──────────────────────────────────┘ │
│           [Đồng bộ]                  │
└──────────────────────────────────────┘
```

## Rủi ro & Mitigation
| Rủi ro | Mitigation |
|--------|------------|
| Camera permission bị từ chối | `mobile_scanner` tự hỏi; nếu từ chối → snackbar hướng dẫn cài đặt quyền |
| PC IP thay đổi (DHCP) | Quét QR lại; URL cũ bị lưu đè |
| Phone không cùng LAN | Server `/health` timeout → snackbar lỗi rõ ràng |
| Merge conflict dữ liệu | Logic `updatedAt` mới hơn thắng (đã có) — an toàn |

## Kích thước công việc
- Thêm 3 dependency, cập nhật manifest: ~15 phút
- Sửa `SyncScreen`: QR display + scanner route + copy fix + logic B: ~1.5h
- Hook auto-pull trong `AppState.init`: ~15 phút
- Test handshake PC↔Phone: ~30 phút

**Ước lượng**: nhỏ – 2–3h làm việc có test.

## File sẽ sửa / tạo
1. `pubspec.yaml` — thêm 3 dep
2. `android/app/src/main/AndroidManifest.xml` — thêm CAMERA
3. `lib/ui/screens/sync_screen.dart` — QR render, scanner, copy fix, auto-sync B
4. `lib/state/app_state.dart` — auto-pull khi init (import `shared_preferences`, `SyncClient`)
5. (Optional) `lib/services/sync_persistence.dart` — gói logic lưu/đọc syncUrl (để tách concern)