import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../models/hr_models.dart';

/// Hasil autentikasi Firebase (Email/Password, Daftar Akun, atau Login With Google).
class FirebaseAuthResult {
  const FirebaseAuthResult({
    required this.uid,
    required this.name,
    required this.email,
    required this.emailVerified,
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final bool emailVerified;
  final String? photoUrl;
}

/// Layanan terpusat Firebase:
/// 1. Firebase Authentication (Email/Password, Login With Google, Daftar Akun,
///    Verifikasi Email, & Lupa Password via Email).
/// 2. Firebase Cloud Messaging (FCM) untuk push notification.
/// 3. Cloud Firestore (`users`, `notifications`, `mail`, `retention_logs`)
///    untuk penyimpanan data & output real-time pada aplikasi mobile.
class FirebaseService {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  bool _isInitialized = false;
  String? _fcmToken;
  StreamSubscription<RemoteMessage>? _fcmSubscription;

  bool get isReady => _isInitialized && DefaultFirebaseOptions.isConfigured;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    if (_isInitialized) return;
    if (!DefaultFirebaseOptions.isConfigured) {
      return;
    }
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _isInitialized = true;
      await _setupMessaging();
    } catch (_) {
      _isInitialized = false;
    }
  }

  Future<void> _setupMessaging() async {
    if (!isReady) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      _fcmSubscription?.cancel();
      _fcmSubscription = FirebaseMessaging.onMessage.listen((message) {
        final notif = message.notification;
        if (notif != null) {
          createNotification(
            title: notif.title ?? 'Notifikasi RetainHR',
            body: notif.body ?? '',
            type: 'fcm_push',
          );
        }
      });
    } catch (_) {
      // Abaikan jika browser/emulator tidak mendukung FCM token
    }
  }

  // ---------------------------------------------------------------------------
  // FIREBASE AUTHENTICATION
  // ---------------------------------------------------------------------------

  Future<FirebaseAuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await _syncUserToFirestore(user);
    return _mapUser(user);
  }

  /// Daftar akun baru + otomatis kirim Notification Email Verifikasi Firebase
  /// + simpan profil & notifikasi selamat datang ke Cloud Firestore.
  Future<FirebaseAuthResult> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    final credential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    await user.sendEmailVerification();
    await user.reload();

    final refreshed = FirebaseAuth.instance.currentUser ?? user;
    await _syncUserToFirestore(refreshed, explicitName: name.trim());
    await createNotification(
      title: 'Akun Terdaftar & Email Verifikasi Terkirim',
      body:
          'Selamat datang ${name.trim()}! Silakan cek inbox ${email.trim()} untuk memverifikasi akun Anda.',
      type: 'auth_email',
      recipientEmail: email.trim(),
      sendEmailTrigger: true,
    );
    return _mapUser(refreshed, explicitName: name.trim());
  }

  /// Login With Google menggunakan Firebase Authentication (`GoogleAuthProvider`).
  Future<FirebaseAuthResult> signInWithGoogle() async {
    _ensureConfigured();
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile');

    final UserCredential credential;
    if (kIsWeb) {
      credential = await FirebaseAuth.instance.signInWithPopup(provider);
    } else {
      credential = await FirebaseAuth.instance.signInWithProvider(provider);
    }

    final user = credential.user!;
    await _syncUserToFirestore(user);
    await createNotification(
      title: 'Login Google Berhasil',
      body: 'Sesi HR Admin masuk menggunakan akun Google (${user.email ?? '-'}).',
      type: 'auth_email',
      recipientEmail: user.email,
    );
    return _mapUser(user);
  }

  /// Lupa Password — mengirim email reset password resmi dari Firebase Auth.
  Future<void> sendPasswordResetEmail(String email) async {
    _ensureConfigured();
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
    await createNotification(
      title: 'Permintaan Reset Password',
      body: 'Tautan atur ulang kata sandi telah dikirim ke ${email.trim()}.',
      type: 'auth_email',
      recipientEmail: email.trim(),
    );
  }

  /// Kirim ulang email verifikasi akun Firebase Auth.
  Future<void> resendEmailVerification() async {
    _ensureConfigured();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Belum ada sesi Firebase Auth aktif.');
    }
    await user.sendEmailVerification();
  }

  Future<void> signOut() async {
    if (!isReady) return;
    await FirebaseAuth.instance.signOut();
  }

  // ---------------------------------------------------------------------------
  // CLOUD FIRESTORE (NOTIFIKASI, TRIGGER EMAIL, & OUTPUT DATA RETENTION LOGS)
  // ---------------------------------------------------------------------------

  Future<void> _syncUserToFirestore(User user, {String? explicitName}) async {
    if (!isReady) return;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
      <String, dynamic>{
        'uid': user.uid,
        'name': explicitName ?? user.displayName ?? 'HR Admin',
        'email': user.email ?? '',
        'role': 'HR Analytics Manager',
        'emailVerified': user.emailVerified,
        'photoUrl': user.photoURL,
        'fcmToken': _fcmToken,
        'lastLoginAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Simpan notifikasi ke Firestore `notifications` (+ opsional antrean email ke `mail`).
  Future<void> createNotification({
    required String title,
    required String body,
    String type = 'turnover_alert',
    String? recipientEmail,
    bool sendEmailTrigger = false,
  }) async {
    if (!isReady) return;
    final db = FirebaseFirestore.instance;
    await db.collection('notifications').add(<String, dynamic>{
      'title': title,
      'body': body,
      'type': type,
      'isRead': false,
      'recipientEmail': recipientEmail,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });

    // Format resmi Firebase Extension "Trigger Email from Firestore"
    if (sendEmailTrigger &&
        recipientEmail != null &&
        recipientEmail.trim().isNotEmpty) {
      await db.collection('mail').add(<String, dynamic>{
        'to': <String>[recipientEmail.trim()],
        'message': <String, dynamic>{
          'subject': '[RetainHR] $title',
          'text': body,
        },
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  Stream<List<AppNotificationItem>> notificationsStream() {
    if (!isReady) {
      return const Stream<List<AppNotificationItem>>.empty();
    }
    return FirebaseFirestore.instance
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => AppNotificationItem.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Tambah catatan tindak lanjut retensi HR ke Cloud Firestore (`retention_logs`).
  Future<void> addRetentionLog({
    required String employeeName,
    required String department,
    required String actionType,
    required String note,
    required String createdBy,
  }) async {
    _ensureConfigured();
    await FirebaseFirestore.instance.collection('retention_logs').add(
      <String, dynamic>{
        'employeeName': employeeName.trim(),
        'department': department.trim(),
        'actionType': actionType.trim(),
        'note': note.trim(),
        'createdBy': createdBy.trim(),
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  /// Stream output real-time data `retention_logs` dari Cloud Firestore ke aplikasi mobile.
  Stream<List<RetentionLogItem>> retentionLogsStream() {
    if (!isReady) {
      return const Stream<List<RetentionLogItem>>.empty();
    }
    return FirebaseFirestore.instance
        .collection('retention_logs')
        .orderBy('createdAt', descending: true)
        .limit(15)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => RetentionLogItem.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  FirebaseAuthResult _mapUser(User user, {String? explicitName}) {
    return FirebaseAuthResult(
      uid: user.uid,
      name: explicitName ?? user.displayName ?? user.email ?? 'HR Admin',
      email: user.email ?? '',
      emailVerified: user.emailVerified,
      photoUrl: user.photoURL,
    );
  }

  void _ensureConfigured() {
    if (!isReady) {
      throw StateError(
        'Konfigurasi Firebase belum diisi di lib/firebase_options.dart. Jalankan "flutterfire configure" terlebih dahulu.',
      );
    }
  }
}
