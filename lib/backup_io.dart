import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const backupEnabled = kDebugMode && bool.fromEnvironment('PACKCRAFT_MYSQL');
final _queue = <String, String>{};
bool _running = false;

void backup(String scope, String path, Object data) {
  if (!backupEnabled) return;
  _queue['$path.$scope'] = jsonEncode(data);
  if (!_running) unawaited(_flush());
}

Future<void> _flush() async {
  _running = true;
  try {
    while (_queue.isNotEmpty) {
      final key = _queue.keys.first;
      final body = _queue.remove(key)!;
      try {
        final prefs = await SharedPreferences.getInstance();
        final id = 'packcraft.mysql.$key';
        var token = prefs.getString(id);
        if (token == null) {
          final rng = Random.secure();
          token = base64UrlEncode(List.generate(32, (_) => rng.nextInt(256)));
          if (!await prefs.setString(id, token)) continue;
        }
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 2);
        try {
          await _send(
            client,
            key.split('.').first,
            token,
            body,
          ).timeout(const Duration(seconds: 8));
        } finally {
          client.close(force: true);
        }
      } catch (_) {
        debugPrint(
          'PackCraft: chưa sao lưu MySQL. Sẽ thử lại khi lưu hoặc mở lại.',
        );
      }
    }
  } finally {
    _running = false;
  }
}

Future<void> _send(
  HttpClient client,
  String path,
  String token,
  String body,
) async {
  final request = await client.putUrl(Uri.http('127.0.0.1:43871', '/$path'));
  request.followRedirects = false;
  request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
  request.headers.contentType = ContentType.json;
  request.add(utf8.encode(body));
  final response = await request.close();
  await response.drain<void>();
  if (response.statusCode != 204) throw HttpException('Backup failed');
}
