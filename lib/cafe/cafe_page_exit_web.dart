import 'dart:js_interop';
import 'package:web/web.dart';

void Function() listenCafePageExit(void Function() save) {
  final listener = ((Event _) => save()).toJS;
  window.addEventListener('pagehide', listener);
  return () => window.removeEventListener('pagehide', listener);
}
