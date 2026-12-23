import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'studio_fabric.dart';

class StudioSurface extends StatefulWidget {
  const StudioSurface(
    this.payload,
    this.fallback, {
    super.key,
    this.asset = 'index',
  });
  final String asset;
  final String payload;
  final Widget fallback;
  @override
  State<StudioSurface> createState() => StudioSurfaceState();
}

class StudioSurfaceState extends State<StudioSurface> {
  final fabric = StudioFabric();
  WebViewController? controller;
  Timer? timeout;
  bool ready = false, failed = false, sending = false;
  @override
  void initState() {
    super.initState();
    if ((defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) &&
        WebViewPlatform.instance != null) {
      start();
    }
  }

  void fallback() {
    if (mounted && !failed) setState(() => failed = true);
  }

  Future<String?> snapshot([double? angle]) async {
    if (failed || !ready) return null;
    final data = await controller!.runJavaScriptReturningResult(
      'window.laptopShot($angle)',
    );
    final text = data.toString();
    return text.startsWith('"') ? jsonDecode(text) as String : text;
  }

  Future<void> start() async {
    try {
      final c = WebViewController();
      controller = c;
      timeout = Timer(const Duration(seconds: 20), fallback);
      await c.setJavaScriptMode(JavaScriptMode.unrestricted);
      await c.setBackgroundColor(Colors.transparent);
      await c.addJavaScriptChannel(
        'LaptopBridge',
        onMessageReceived: (m) {
          if (!mounted) return;
          if (m.message == 'ready') {
            ready = true;
            send();
          }
          if (m.message == 'rendered') timeout?.cancel();
          if (m.message == 'failed') fallback();
        },
      );
      if (mounted) {
        await c.loadFlutterAsset('assets/laptop/${widget.asset}.html');
      }
    } catch (_) {
      fallback();
    }
  }

  // Drop intermediate drag frames when the WebView is busy.
  Future<void> send() async {
    if (!ready || sending || failed || !mounted) return;
    sending = true;
    try {
      while (mounted && !failed) {
        final value = widget.payload;
        final message = await fabric.prepare(value);
        if (!mounted) return;
        await controller!.runJavaScript(
          'window.setLaptop(JSON.parse(${jsonEncode(message)}));',
        );
        if (!mounted || value == widget.payload) break;
      }
    } catch (_) {
      fallback();
    } finally {
      sending = false;
    }
  }

  @override
  void didUpdateWidget(StudioSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.payload != oldWidget.payload) send();
  }

  @override
  void dispose() {
    timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => failed || controller == null
      ? widget.fallback
      : WebViewWidget(controller: controller!);
}
