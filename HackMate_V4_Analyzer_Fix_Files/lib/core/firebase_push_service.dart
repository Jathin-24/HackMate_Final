import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'notifications.dart';

@pragma('vm:entry-point')
Future<void> hackMateFirebaseBackgroundHandler(RemoteMessage message) async {
  // Notification payloads are displayed by Android/iOS when the app is backgrounded.
  // Keep this handler side-effect free; deep-link handling occurs when the app resumes.
}

class FirebasePushService {
  FirebasePushService._();
  static final instance = FirebasePushService._();
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<AuthState>? _authSubscription;
  String? _latestToken;
  bool available = false;

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp(); // Reads google-services.json / GoogleService-Info.plist.
      FirebaseMessaging.onBackgroundMessage(hackMateFirebaseBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission(alert: true, badge: true, sound: true);
      if (permission.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await messaging.getToken();
      _latestToken = token;
      if (token != null) await _saveToken(token);
      await _authSubscription?.cancel();
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) async {
        if (state.event == AuthChangeEvent.signedIn && _latestToken != null) await _saveToken(_latestToken!);
        
      });
      await _tokenSubscription?.cancel();
      _tokenSubscription = messaging.onTokenRefresh.listen((token) {
        _latestToken = token;
        unawaited(_saveToken(token));
      });
      await _foregroundSubscription?.cancel();
      _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ?? message.data['title']?.toString() ?? 'HackMate update';
        final body = message.notification?.body ?? message.data['body']?.toString() ?? 'Open HackMate to view the update.';
        final id = message.data['notification_id']?.toString().hashCode ?? DateTime.now().millisecondsSinceEpoch;
        NotificationService.instance.showNow(id: id & 0x7fffffff, title: title, body: body);
      });
      available = true;
    } catch (_) {
      // Firebase config is intentionally optional until the project owner adds native config files.
      available = false;
    }
  }

  Future<void> _saveToken(String token) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => 'web',
    };
    await client.from('device_tokens').upsert({
      'user_id': user.id,
      'token': token,
      'platform': platform,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'token');
  }

  Future<void> removeCurrentDevice() async {
    if (_latestToken == null || Supabase.instance.client.auth.currentUser == null) return;
    try { await Supabase.instance.client.from('device_tokens').delete().eq('token', _latestToken!); } catch (_) { /* Logout must not depend on optional push registration. */ }
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    await _authSubscription?.cancel();
  }
}
