import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;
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
  web.HTMLIFrameElement? frame;
  late final JSFunction listener;
  bool ready = false, failed = false;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    listener = ((web.MessageEvent e) {
      if (frame == null ||
          e.origin != web.window.location.origin ||
          e.source != frame!.contentWindow ||
          !e.data.isA<JSString>()) {
        return;
      }
      final value = (e.data as JSString).toDart;
      if (value == 'laptop:ready') {
        ready = true;
        send();
      }
      if (value == 'laptop:rendered') {
        timer?.cancel();
      }
      if (value == 'laptop:failed') {
        fallback();
      }
    }).toJS;
    web.window.addEventListener('message', listener);
  }

  void fallback() {
    if (mounted && !failed) setState(() => failed = true);
  }

  void create(Object element) {
    final iframe = element as web.HTMLIFrameElement;
    frame = iframe;
    iframe.style
      ..border = 'none'
      ..pointerEvents = 'none'
      ..width = '100%'
      ..height = '100%';
    iframe.title = 'Balo 3D';
    iframe.src = Uri.base
        .resolve('assets/assets/laptop/${widget.asset}.html')
        .toString();
    timer = Timer(const Duration(seconds: 20), fallback);
  }

  Future<String?> snapshot([double? angle]) async {
    if (failed || !ready) return null;
    return frame?.contentWindow
        ?.callMethod<JSString>('laptopShot'.toJS, angle?.toJS)
        .toDart;
  }

  final fabric = StudioFabric();
  bool sending = false;
  Future<void> send() async {
    if (!ready || failed || sending) return;
    sending = true;
    try {
      while (mounted && !failed) {
        final value = widget.payload;
        final message = await fabric.prepare(value);
        if (!mounted) break;
        frame?.contentWindow?.postMessage(
          message.toJS,
          web.window.location.origin.toJS,
        );
        if (value == widget.payload) break;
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
    timer?.cancel();
    web.window.removeEventListener('message', listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => failed
      ? widget.fallback
      : HtmlElementView.fromTagName(
          tagName: 'iframe',
          onElementCreated: create,
        );
}
