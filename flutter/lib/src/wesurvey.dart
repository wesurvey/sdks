import 'dart:async';

import 'package:flutter/services.dart';

import 'configuration.dart';
import 'event.dart';

class WeSurveySession {
  WeSurveySession._(this._channel);

  final MethodChannel _channel;
  bool isPresented = true;

  void _markDismissed() {
    isPresented = false;
  }

  Future<void> dismiss() async {
    if (!isPresented) {
      return;
    }
    _markDismissed();
    try {
      await _channel.invokeMethod<void>('dismiss');
    } catch (_) {
      WeSurvey._releaseSession(this);
      rethrow;
    }
  }
}

class WeSurvey {
  static const MethodChannel _channel = MethodChannel('cn.wesurvey/sdk');
  static const EventChannel _events = EventChannel('cn.wesurvey/sdk/events');

  static WeSurveySession? _activeSession;
  static StreamSubscription<dynamic>? _sharedSubscription;
  static void Function(WeSurveyEvent event)? _activeOnEvent;
  static int _pendingPresents = 0;

  static void _ensureListening() {
    if (_sharedSubscription != null) {
      return;
    }
    _sharedSubscription = _events.receiveBroadcastStream().listen((dynamic raw) {
      if (raw is! Map) {
        return;
      }
      final event = WeSurveyEvent.fromMap(Map<Object?, Object?>.from(raw));
      final session = _activeSession;
      final handler = _activeOnEvent;
      try {
        handler?.call(event);
      } finally {
        if (event.type == 'dismissed' && session != null) {
          _releaseSession(session);
        }
      }
    });
  }

  static void _cancelSubscriptionIfIdle() {
    if (_activeSession == null && _pendingPresents == 0) {
      final sub = _sharedSubscription;
      _sharedSubscription = null;
      unawaited(sub?.cancel());
    }
  }

  static void _releaseSession(WeSurveySession session) {
    session._markDismissed();
    if (identical(_activeSession, session)) {
      _activeSession = null;
      _activeOnEvent = null;
      _cancelSubscriptionIfIdle();
    }
  }

  /// 打开问卷。原生已有前台 Session 时抛出 PlatformException，code 为 `already_presented`。
  static Future<WeSurveySession> present({
    required String url,
    WeSurveyConfiguration configuration = const WeSurveyConfiguration(),
    void Function(WeSurveyEvent event)? onEvent,
  }) async {
    // 已有活动会话时先调用原生，避免重复订阅 EventChannel 覆盖并清空原会话的 eventSink。
    final hadActive = _activeSession != null || _sharedSubscription != null;
    final session = WeSurveySession._(_channel);
    if (!hadActive) {
      _activeSession = session;
      _activeOnEvent = onEvent;
      _ensureListening();
    }
    _pendingPresents++;
    try {
      await _channel.invokeMethod<void>('present', <String, Object?>{
        'url': url,
        ...configuration.toMap(),
      });
    } catch (error) {
      _pendingPresents--;
      if (!hadActive && identical(_activeSession, session)) {
        _activeSession = null;
        _activeOnEvent = null;
        if (_pendingPresents == 0) {
          final sub = _sharedSubscription;
          _sharedSubscription = null;
          await sub?.cancel();
        }
      } else {
        _cancelSubscriptionIfIdle();
      }
      session._markDismissed();
      rethrow;
    }
    _pendingPresents--;
    if (hadActive) {
      _activeSession = session;
      _activeOnEvent = onEvent;
      _ensureListening();
    }
    return session;
  }
}
