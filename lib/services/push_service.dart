import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_service.dart';
import 'startup_log.dart';

/// Push messages sent from the Firebase console.
///
/// There is no server behind this: every install subscribes to one topic, and a
/// message addressed to that topic reaches all of them. Nothing here may hold
/// up a launch, so the caller runs it behind the bootstrap screen and every
/// failure is caught: a phone without Play services still opens the app.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  /// The topic every install subscribes to. Mo types this name in the Firebase
  /// console; changing it here means changing what he types there.
  static const String topic = 'alnada_all';

  bool _ready = false;
  StreamSubscription<RemoteMessage>? _foreground;

  Future<void> init() async {
    if (_ready) return;
    try {
      await StartupLog.write('push.init.start');
      await Firebase.initializeApp();
      // The Android 13 notification permission is asked where the app already
      // asks it, from the welcome screen and the settings row, so nothing is
      // requested here and a refusal only means no notification appears.
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      _foreground = FirebaseMessaging.onMessage.listen(_show);
      _ready = true;
      await StartupLog.write('push.init.end');
    } catch (e) {
      // No push is a smaller loss than no app: the rest of startup carries on.
      await StartupLog.write('push.init.failed $e');
      debugPrint('push: init failed: $e');
    }
  }

  /// A message that arrives while the app is open. In the background and when
  /// the app is closed the system shows the notification itself, and a tap on
  /// it opens the app.
  void _show(RemoteMessage message) {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title'] as String?;
    final body = notification?.body ?? message.data['body'] as String?;
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }
    unawaited(
      NotificationService().showPushMessage(
        title: title ?? '',
        body: body ?? '',
      ),
    );
  }

  Future<void> dispose() async {
    await _foreground?.cancel();
    _foreground = null;
  }
}
