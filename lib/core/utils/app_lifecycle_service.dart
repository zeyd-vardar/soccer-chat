import 'dart:async';

import 'package:flutter/widgets.dart';

class AppLifecycleService with WidgetsBindingObserver {
  AppLifecycleService() {
    WidgetsBinding.instance.addObserver(this);
    _state =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
  }

  late AppLifecycleState _state;
  Completer<void>? _resumeCompleter;

  bool get isResumed => _state == AppLifecycleState.resumed;

  Future<void> waitUntilResumed() {
    if (isResumed) return Future.value();
    return (_resumeCompleter ??= Completer<void>()).future;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _state = state;
    if (isResumed) {
      _resumeCompleter?.complete();
      _resumeCompleter = null;
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!(_resumeCompleter?.isCompleted ?? true)) {
      _resumeCompleter?.complete();
    }
  }
}
