import 'package:shared_preferences/shared_preferences.dart';

/// Lưu địa chỉ server sync trên thiết bị hiện tại (không qua LAN).
/// Mỗi phone có thể kết nối với PC khác nhau nên lưu cục bộ.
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
