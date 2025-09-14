import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PermissionApi {
  static const _baseUrl = 'https://sanchara-api1.sreecharandesu.in/api';

  static Future<String?> _getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('authToken');
  }

  /// Fetches the last-known permission status for [permission] on [deviceid].
  static Future<String?> getPermissionStatus({
    required String deviceid,
    required String permission,
  }) async {
    final token = await _getAuthToken();
    final uri = Uri.parse('$_baseUrl/permissions/status');

    final res = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'deviceid': deviceid, 'permission': permission}),
    );

    if (res.statusCode == 200 || res.statusCode == 201) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      return map['data']?['status'] as String?;
    }

    print("❌ Failed to fetch permission status: ${res.statusCode} ${res.body}");
    return null;
  }

  /// Logs the outcome of a permission request.
  static Future<bool> logPermission({
    required String deviceid,
    required String permission,
    required String status,
    String? error,
    String? userId,
    String? dedicated,
  }) async {
    final token = await _getAuthToken();
    final uri = Uri.parse('$_baseUrl/permissions/log');
    final body = <String, dynamic>{
      'deviceid': deviceid,
      'permission': permission,
      'status': status,
      if (error != null) 'error': error,
      if (userId != null) 'userId': userId,
      if (dedicated != null) 'dedicated': dedicated,
    };

    final res = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );

    if (res.statusCode == 200 || res.statusCode == 201) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      return map['success'] as bool? ?? false;
    }

    print("❌ Failed to log permission: ${res.statusCode} ${res.body}");
    return false;
  }
}
