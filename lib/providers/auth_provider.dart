import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../utils/app_constants.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final StorageService _storageService = StorageService();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;
  bool _isUploadingPhoto = false;
  double _uploadProgress = 0;

  // Local file path for this account's profile picture
  String? _localPhotoPath;

  // Incremented on every upload so widgets with a matching
  // ValueKey rebuild immediately (busts Flutter's ImageCache).
  int _photoVersion = 0;

  // Real-time Firestore listener
  Stream<DocumentSnapshot>? _userStream;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isUploadingPhoto => _isUploadingPhoto;
  double get uploadProgress => _uploadProgress;

  // Local photo path takes priority over Firestore photoUrl
  String? get localPhotoPath => _localPhotoPath;

  // Changes every time the photo is updated — use as a ValueKey
  // on Image.file() widgets to force a fresh decode from disk.
  int get photoVersion => _photoVersion;

  AuthProvider() {
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _status = AuthStatus.unauthenticated;
      _user = null;
      _localPhotoPath = null;
      notifyListeners();
      return;
    }

    final userModel =
        await _authService.fetchUser(firebaseUser.uid);
    if (userModel != null) {
      _user = userModel;
      _status = AuthStatus.authenticated;
      // Load any previously saved local photo for this account
      _localPhotoPath = await _storageService
          .getLocalPhotoPath(firebaseUser.uid);
      _startUserStream(firebaseUser.uid);
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  void _startUserStream(String uid) {
    _userStream = _db
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots();

    _userStream!.listen((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return;
      _user = UserModel.fromMap(
          snapshot.data() as Map<String, dynamic>);
      notifyListeners();
    });
  }

  // ── Register ──────────────────────────────────────────────
  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      _user = await _authService.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      _status = AuthStatus.authenticated;
      _localPhotoPath = null;
      _startUserStream(_user!.uid);
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.getErrorMessage(e.code);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Login ─────────────────────────────────────────────────
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      _user = await _authService.login(
          email: email, password: password);
      _status = AuthStatus.authenticated;
      // Load local photo for this account
      _localPhotoPath = await _storageService
          .getLocalPhotoPath(_user!.uid);
      _startUserStream(_user!.uid);
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.getErrorMessage(e.code);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Upload profile picture (local only) ───────────────────
  Future<bool> uploadProfilePicture({
    bool fromCamera = false,
  }) async {
    final uid = _user?.uid;
    if (uid == null) return false;

    final file = await _storageService.pickImage(
        fromCamera: fromCamera);
    if (file == null) return false;

    _isUploadingPhoto = true;
    _uploadProgress = 0;
    notifyListeners();

    try {
      final savedPath =
          await _storageService.saveLocalPhoto(
        uid: uid,
        imageFile: file,
        onProgress: (p) {
          _uploadProgress = p;
          notifyListeners();
        },
      );

      if (savedPath == null) return false;

      // Evict stale bytes from Flutter's ImageCache so the widget
      // re-reads from disk instead of showing the old photo.
      _evictFileFromCache(savedPath);

      _localPhotoPath = savedPath;
      _photoVersion++;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    } finally {
      _isUploadingPhoto = false;
      _uploadProgress = 0;
      notifyListeners();
    }
  }

  // ── Remove profile picture ────────────────────────────────
  Future<void> removeProfilePicture() async {
    final uid = _user?.uid;
    if (uid == null) return;
    if (_localPhotoPath != null) _evictFileFromCache(_localPhotoPath!);
    await _storageService.removeLocalPhoto(uid);
    _localPhotoPath = null;
    _photoVersion++;
    notifyListeners();
  }

  // ── Update display name ───────────────────────────────────
  Future<bool> updateDisplayName(String name) async {
    final uid = _user?.uid;
    if (uid == null) return false;

    try {
      await _db
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({'displayName': name.trim()});

      await FirebaseAuth.instance.currentUser
          ?.updateDisplayName(name.trim());

      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Logout ────────────────────────────────────────────────
  Future<void> logout() async {
    await _storageService.clearCache();
    await _authService.logout();
    _user = null;
    _localPhotoPath = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Forgot Password ───────────────────────────────────────
  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    _clearError();
    try {
      await _authService.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.getErrorMessage(e.code);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Refresh user ──────────────────────────────────────────
  Future<void> refreshUser() async {
    final firebaseUser = _authService.currentUser;
    if (firebaseUser == null) return;
    final userModel =
        await _authService.fetchUser(firebaseUser.uid);
    if (userModel != null) {
      _user = userModel;
      notifyListeners();
    }
  }

  void clearError() => _clearError();

  // Removes a local image file from Flutter's ImageCache so the
  // next Image.file() call re-reads from disk instead of returning
  // stale cached bytes.
  void _evictFileFromCache(String path) {
    final key = FileImage(File(path));
    PaintingBinding.instance.imageCache.evict(key);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }
}
