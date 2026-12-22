import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PushStatus { off, busy, on, blocked, error }

enum PushTarget {
  catalog,
  product,
  cart,
  orders,
  favorites;

  static PushTarget parse(Object? value) =>
      values.firstWhere((v) => v.name == value, orElse: () => catalog);
}

class PushCubit extends Cubit<PushStatus> {
  PushCubit(this.uid, this.db, this.prefs, this.messaging)
    : super(PushStatus.off);
  final String uid;
  final FirebaseFirestore db;
  final SharedPreferencesAsync prefs;
  final FirebaseMessaging messaging;
  final _opened = StreamController<RemoteMessage>.broadcast();
  final _received = StreamController<RemoteMessage>.broadcast();
  Stream<RemoteMessage> get opened => _opened.stream;
  Stream<RemoteMessage> get received => _received.stream;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  String get _key => 'nova.device.$uid';
  String _language = 'ru';
  String? _lastMessage;
  ({String token, String language})? _saved;
  bool _enabled = false;

  void _route(RemoteMessage message) {
    if (isClosed ||
        !_enabled ||
        message.messageId != null && message.messageId == _lastMessage) {
      return;
    }
    _lastMessage = message.messageId;
    _opened.add(message);
  }

  Future<void> start(String language) async {
    _language = language;
    _subscriptions.addAll([
      FirebaseMessaging.onMessageOpenedApp.listen(_route),
      FirebaseMessaging.onMessage.listen((message) {
        if (_enabled && !isClosed) _received.add(message);
      }),
      // The exam requires registration tokens. FID mode disables the token API.
      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((token) {
        if (_enabled && state != PushStatus.busy) refresh();
      }),
    ]);
    try {
      _enabled = await prefs.getString(_key) != null;
      if (isClosed) return;
      final message = await messaging.getInitialMessage();
      if (message != null) _route(message);
      await refresh();
    } catch (_) {
      _status(PushStatus.error);
    }
  }

  Future<void> language(String language) async {
    if (_language == language) return;
    _language = language;
    await refresh();
  }

  void _status(PushStatus value) {
    if (!isClosed) emit(value);
  }

  Future<void> refresh() async {
    if ((_enabled || state == PushStatus.blocked) &&
        state != PushStatus.busy &&
        !isClosed) {
      await _register(false);
    }
  }

  Future<void> enable() => _register(true);

  Future<void> _register(bool ask) async {
    if (isClosed || state == PushStatus.busy) return;
    _status(PushStatus.busy);
    try {
      final settings = ask
          ? await messaging.requestPermission()
          : await messaging.getNotificationSettings();
      if (isClosed) return;
      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        _status(PushStatus.blocked);
        return;
      }
      await messaging.setAutoInitEnabled(true);
      // ignore: deprecated_member_use
      final token = await messaging.getToken().timeout(
        const Duration(seconds: 20),
      );
      if (token == null || isClosed) {
        throw StateError('FCM registration unavailable');
      }
      final registration = (token: token, language: _language);
      if (_saved == registration) {
        _status(PushStatus.on);
        return;
      }
      final collection = db
          .collection('novaUsers')
          .doc(uid)
          .collection('devices');
      final ref = collection.doc(await prefs.getString(_key));
      await prefs.setString(_key, ref.id);
      _enabled = true;
      await ref
          .set({
            'language': registration.language,
            'token': token,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 12));
      _saved = registration;
      _status(PushStatus.on);
      if (_language != registration.language) await refresh();
    } catch (_) {
      _status(PushStatus.error);
    }
  }

  Future<bool> disable() async {
    if (state == PushStatus.busy) return false;
    _status(PushStatus.busy);
    try {
      final id = await prefs.getString(_key);
      _enabled = false;
      _saved = null;
      if (id != null) {
        await db
            .collection('novaUsers')
            .doc(uid)
            .collection('devices')
            .doc(id)
            .delete()
            .timeout(const Duration(seconds: 10));
        await messaging.setAutoInitEnabled(false);
        // ignore: deprecated_member_use
        await messaging.deleteToken().timeout(const Duration(seconds: 10));
        await prefs.remove(_key);
      }
      _status(PushStatus.off);
      return true;
    } catch (_) {
      _status(PushStatus.error);
      return false;
    }
  }

  @override
  Future<void> close() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    await _received.close();
    await _opened.close();
    await super.close();
  }
}
