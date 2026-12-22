import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

Future<String?> accountDialog(BuildContext context) {
  String name = '', password = '', error = '';
  bool register = false, busy = false;
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) {
        Future<void> submit() async {
          if (busy) return;
          final id = name.trim().toLowerCase();
          if (id.length < 3 || password.length < 8) {
            refresh(() => error = 'Tên từ 3 ký tự, mật khẩu từ 8 ký tự.');
            return;
          }
          refresh(() => busy = true);
          try {
            final db = Hive.box<String>('packcraft');
            final key = 'account.$id';
            final existing = db.get(key);
            if (register && existing != null) {
              error = 'Tên này đã có người dùng.';
              return;
            }
            final random = Random.secure();
            final salt = existing == null
                ? List.generate(16, (_) => random.nextInt(256))
                : base64Decode(existing.split('.').first);
            final hash = await Pbkdf2(
              macAlgorithm: Hmac.sha256(),
              iterations: 600000,
              bits: 256,
            ).deriveKeyFromPassword(password: password, nonce: salt);
            final record =
                '${base64Encode(salt)}.${base64Encode(await hash.extractBytes())}';
            if (register) {
              await db.put(key, record);
            } else if (existing != record) {
              error = 'Tên hoặc mật khẩu chưa đúng.';
              return;
            }
            if (ctx.mounted) Navigator.pop(ctx, id);
          } catch (_) {
            error = 'Không thể mở tài khoản trên thiết bị này.';
          } finally {
            if (ctx.mounted) refresh(() => busy = false);
          }
        }

        return AlertDialog(
          title: Text(register ? 'Tạo tài khoản cục bộ' : 'Đăng nhập'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Tài khoản trên thiết bị này lưu riêng giỏ hàng, yêu thích và đơn thử.',
                ),
                TextField(
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Tên đăng nhập'),
                  onChanged: (v) => name = v,
                ),
                TextField(
                  enabled: !busy,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mật khẩu'),
                  onChanged: (v) => password = v,
                ),
                if (error.isNotEmpty) Text(error),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy
                  ? null
                  : () => refresh(() => register = !register),
              child: Text(register ? 'Đã có tài khoản' : 'Tạo tài khoản'),
            ),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(register ? 'Đăng ký' : 'Đăng nhập'),
            ),
          ],
        );
      },
    ),
  );
}
