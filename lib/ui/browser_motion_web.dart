import 'package:web/web.dart' as web;

bool browserRequestsReducedMotion() =>
    web.window.matchMedia('(prefers-reduced-motion: reduce)').matches;
