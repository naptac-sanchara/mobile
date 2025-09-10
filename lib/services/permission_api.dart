import 'dart:convert';
import 'package:http/http.dart' as http;

class PermissionApi {
  static const _baseUrl = 'https://sanchara-api1.sreecharandesu.in/api';

  /// Fetches the last-known permission status for [permission] on [deviceId].
  /// Returns the status string (e.g. "granted", "denied") or null if none.
  static Future<String?> getPermissionStatus({
    required String deviceId,
    required String permission,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/permissions/status'
      '?deviceId=$deviceId'
      '&permission=$permission',
    );
    final res = await http.get(uri);
    if (res.statusCode == 200) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      return map['data']?['status'] as String?;
    }
    return null;
  }

  /// Logs the outcome of a permission request.
  ///
  /// You can pass an optional [userId] and [dedicated] tag to track
  /// both device-level and user-level permission decisions.
  /// Returns true if the server acknowledged the log.
  static Future<bool> logPermission({
    required String deviceId,
    required String permission,
    required String status,
    String? error,
    String? userId,
    String? dedicated,
  }) async {
    final uri = Uri.parse('$_baseUrl/permissions/log');
    final body = <String, dynamic>{
      'deviceId': deviceId,
      if (userId     != null) 'userId':     userId,
      if (dedicated  != null) 'dedicated':  dedicated,
      'permission': permission,
      'status':     status,
      if (error      != null) 'error':      error,
    };

    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (res.statusCode == 200) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      return map['success'] as bool? ?? false;
    }
    return false;
  }
}
