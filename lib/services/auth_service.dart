import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  bool _isGoogleSignInInitialized = false;

  static const String webServerClientId =
      '312808531481-elcpmll9l1r154mrnn89kkipg75i10lq.apps.googleusercontent.com';

  Future<void> _ensureGoogleSignInInitialized() async {
    if (kIsWeb) return;
    if (_isGoogleSignInInitialized) return;
    try {
      await GoogleSignIn.instance.initialize(
        serverClientId: webServerClientId,
      );
      _isGoogleSignInInitialized = true;
    } catch (e) {
      debugPrint('GoogleSignIn.instance.initialize notice: $e');
    }
  }

  bool get isFirebaseAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  FirebaseAuth? get _auth {
    if (!isFirebaseAvailable) return null;
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  FirebaseFirestore? get _firestore {
    if (!isFirebaseAvailable) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  UserModel? _currentUserProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUserProfile => _currentUserProfile;
  User? get currentUser => _auth?.currentUser;
  User? get firebaseUser => _auth?.currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Stream<User?> get authStateChanges {
    final auth = _auth;
    if (auth != null) {
      return auth.authStateChanges();
    }
    return Stream.value(null);
  }

  AuthService() {
    final auth = _auth;
    if (auth != null) {
      auth.authStateChanges().listen((User? user) async {
        if (user != null) {
          await fetchUserProfile(user.uid);
        } else {
          _currentUserProfile = null;
          notifyListeners();
        }
      });
    }
  }

  /// Maps Firebase Authentication error codes to human-friendly messages
  static String getFriendlyErrorMessage(String code, [String? fallback]) {
    switch (code) {
      case 'user-not-found':
      case 'invalid-credential':
        return 'No campus account found with these credentials. Please check your email and password.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account is already registered with this campus email.';
      case 'weak-password':
        return 'The password is too weak. Please use at least 6 characters.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'user-disabled':
        return 'This campus user account has been disabled. Please contact administrator.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase Console.';
      case 'popup-closed-by-user':
        return 'Google sign-in was canceled before completion.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with the same email but a different sign-in method.';
      case 'network-request-failed':
        return 'Network connection failure. Please check your internet connection.';
      default:
        return fallback ?? 'Authentication failed ($code). Please try again.';
    }
  }

  /// Validates campus email format - requires @gmail.com (or institutional domains)
  static bool isValidCampusEmail(String email) {
    final trimmed = email.trim().toLowerCase();
    if (!trimmed.contains('@')) return false;
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(trimmed)) return false;
    return trimmed.endsWith('@gmail.com') ||
        trimmed.endsWith('.edu') ||
        trimmed.endsWith('.edu.ph');
  }

  /// Check if the current user has verified their email address and reload Auth state
  Future<bool> checkEmailVerified() async {
    final user = _auth?.currentUser;
    if (user != null) {
      try {
        await user.reload();
        final verified = _auth?.currentUser?.emailVerified ?? false;
        if (verified) {
          // Persist user profile to Firestore ONLY now that email has been verified!
          await _saveUserProfileToFirestore(_auth!.currentUser!);
        }
        notifyListeners();
        return verified;
      } catch (e) {
        debugPrint('[AuthService] checkEmailVerified reload error: $e');
        return false;
      }
    }
    return false;
  }

  Future<void> _saveUserProfileToFirestore(User user) async {
    final fs = _firestore;
    if (fs == null) return;
    try {
      final doc = await fs
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 5));
      if (!doc.exists) {
        final profile = _currentUserProfile ??
            UserModel(
              uid: user.uid,
              fullName: user.displayName ?? 'Campus Member',
              email: user.email ?? '',
              studentOrStaffId:
                  'STU-${user.uid.substring(0, user.uid.length.clamp(0, 6)).toUpperCase()}',
              department: 'Campus Community',
              photoUrl: user.photoURL ?? '',
              createdAt: DateTime.now(),
            );
        await fs.collection('users').doc(user.uid).set({
          ...profile.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 6));
        _currentUserProfile = profile;
        debugPrint('[AuthService] Verified user profile persisted to Firestore users/${user.uid}.');
      } else {
        _currentUserProfile = UserModel.fromFirestore(doc);
      }
    } catch (e) {
      debugPrint('[AuthService] Error persisting verified profile: $e');
    }
  }

  /// Resend verification email to the current user's Gmail
  Future<void> resendVerificationEmail() async {
    final user = _auth?.currentUser;
    if (user != null) {
      await user.sendEmailVerification().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw TimeoutException('Verification request timed out. Please try again.'),
      );
    }
  }

  Future<void> fetchUserProfile(String uid) async {
    final fs = _firestore;
    if (fs == null) return;
    try {
      final doc = await fs
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 5));
      if (doc.exists) {
        _currentUserProfile = UserModel.fromFirestore(doc);
        notifyListeners();
      } else {
        // Fallback profile if user exists in Auth but not yet in Firestore
        final currentAuthUser = _auth?.currentUser;
        if (currentAuthUser != null && currentAuthUser.uid == uid) {
          _currentUserProfile = UserModel(
            uid: uid,
            fullName: currentAuthUser.displayName ?? 'Campus Member',
            email: currentAuthUser.email ?? '',
            studentOrStaffId: 'STU-${uid.substring(0, uid.length.clamp(0, 6)).toUpperCase()}',
            department: 'Campus Community',
            photoUrl: currentAuthUser.photoURL ?? '',
            createdAt: DateTime.now(),
          );
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Failed to load user profile: $e');
      final currentAuthUser = _auth?.currentUser;
      if (currentAuthUser != null && currentAuthUser.uid == uid) {
        _currentUserProfile = UserModel(
          uid: uid,
          fullName: currentAuthUser.displayName ?? 'Campus Member',
          email: currentAuthUser.email ?? '',
          studentOrStaffId: 'STU-${uid.substring(0, uid.length.clamp(0, 6)).toUpperCase()}',
          department: 'Campus Community',
          photoUrl: currentAuthUser.photoURL ?? '',
          createdAt: DateTime.now(),
        );
        notifyListeners();
      }
    }
  }

  /// Update verified user profile fields in Cloud Firestore (users/{uid}) and local state
  Future<void> updateUserProfile({
    required String fullName,
    required String studentOrStaffId,
    required String department,
    String contactPhone = '',
    String messengerHandle = '',
    String discordHandle = '',
  }) async {
    final user = _auth?.currentUser;
    final uid = user?.uid ?? _currentUserProfile?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('No active campus user session found.');
    }

    final email = user?.email ?? _currentUserProfile?.email ?? '';

    // Update or create users/{uid} document with SetOptions(merge: true)
    final fs = _firestore;
    if (fs != null) {
      await fs.collection('users').doc(uid).set({
        'uid': uid,
        'fullName': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'studentOrStaffId': studentOrStaffId.trim(),
        'department': department.trim(),
        'contactPhone': contactPhone.trim(),
        'messengerHandle': messengerHandle.trim(),
        'discordHandle': discordHandle.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(
        const Duration(seconds: 8),
        onTimeout: () {
          debugPrint('[AuthService] Firestore profile update timed out after 8s. Updated locally.');
        },
      );
    }

    // Sync Auth displayName
    if (user != null && fullName.trim().isNotEmpty) {
      try {
        await user.updateDisplayName(fullName.trim());
      } catch (e) {
        debugPrint('[AuthService] updateDisplayName notice: $e');
      }
    }

    // Update in-memory user profile
    _currentUserProfile = UserModel(
      uid: uid,
      fullName: fullName.trim(),
      email: email,
      studentOrStaffId: studentOrStaffId.trim(),
      department: department.trim(),
      contactPhone: contactPhone.trim(),
      messengerHandle: messengerHandle.trim(),
      discordHandle: discordHandle.trim(),
      photoUrl: _currentUserProfile?.photoUrl ?? user?.photoURL ?? '',
      createdAt: _currentUserProfile?.createdAt ?? DateTime.now(),
    );
    notifyListeners();
  }

  /// Sign in with Email and Password
  Future<UserCredential?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final auth = _auth;
    if (auth != null) {
      try {
        debugPrint('[AuthService] Signing in with email: $email');
        final credential = await auth
            .signInWithEmailAndPassword(
              email: email.trim().toLowerCase(),
              password: password,
            )
            .timeout(
              const Duration(seconds: 12),
              onTimeout: () => throw TimeoutException(
                'Sign-in request timed out after 12 seconds. Check your internet connection.',
              ),
            );
        final user = credential.user;
        if (user != null) {
          await fetchUserProfile(user.uid);
        }
        return credential;
      } on FirebaseAuthException catch (e) {
        debugPrint('[AuthService] FirebaseAuthException: ${e.code} - ${e.message}');
        _errorMessage = getFriendlyErrorMessage(e.code, e.message);
        rethrow;
      } catch (e, stack) {
        debugPrint('[AuthService] Sign-in error: $e\n$stack');
        _errorMessage = 'Sign-in failed: $e';
        rethrow;
      } finally {
        _setLoading(false);
      }
    }

    // Firebase Auth must be initialized in production
    _setLoading(false);
    const msg =
        'Authentication service is unavailable. Check your connection and try again.';
    _errorMessage = msg;
    throw StateError(msg);
  }

  /// Register new user with Email and Password with isolated step timeouts
  Future<UserCredential?> registerWithCampusEmail({
    required String fullName,
    required String email,
    required String password,
    required String studentOrStaffId,
    required String department,
    String photoUrl = '',
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final auth = _auth;
    final fs = _firestore;
    if (auth != null && fs != null) {
      try {
        debugPrint('[AuthService] 1/3: Creating Firebase Auth user for $email...');
        final credential = await auth
            .createUserWithEmailAndPassword(
              email: email.trim().toLowerCase(),
              password: password,
            )
            .timeout(
              const Duration(seconds: 12),
              onTimeout: () => throw TimeoutException(
                'Firebase Auth registration request timed out after 12s. Check your internet connection.',
              ),
            );

        final user = credential.user!;
        debugPrint('[AuthService] 1/3: Auth user created successfully. UID=${user.uid}');

        // Dispatch email verification to Gmail inbox
        try {
          debugPrint('[AuthService] Sending verification email to ${user.email}...');
          await user.sendEmailVerification().timeout(
            const Duration(seconds: 8),
            onTimeout: () {
              debugPrint('[AuthService] sendEmailVerification timed out after 8s (non-fatal).');
            },
          );
          debugPrint('[AuthService] Verification email dispatched.');
        } catch (mailErr) {
          debugPrint('[AuthService] Failed to send email verification: $mailErr (non-fatal)');
        }

        debugPrint('[AuthService] 2/3: Setting displayName to "$fullName"...');
        try {
          await user
              .updateDisplayName(fullName.trim())
              .timeout(const Duration(seconds: 5));
          debugPrint('[AuthService] 2/3: DisplayName successfully updated.');
        } catch (nameErr) {
          debugPrint('[AuthService] Display name update notice: $nameErr (non-fatal)');
        }

        final newUser = UserModel(
          uid: user.uid,
          fullName: fullName.trim(),
          email: email.trim().toLowerCase(),
          studentOrStaffId: studentOrStaffId.trim(),
          department: department.trim(),
          photoUrl: photoUrl.trim(),
          createdAt: DateTime.now(),
        );

        _currentUserProfile = newUser;

        // ONLY save profile document to Firestore if the user is verified
        if (user.emailVerified) {
          debugPrint('[AuthService] 3/3: Storing verified profile document in Firestore users/${user.uid}...');
          try {
            await fs
                .collection('users')
                .doc(user.uid)
                .set({
                  ...newUser.toMap(),
                  'createdAt': FieldValue.serverTimestamp(),
                })
                .timeout(
                  const Duration(seconds: 6),
                  onTimeout: () {
                    debugPrint(
                      '[AuthService] Firestore document write timed out after 6s. Proceeding with in-memory profile.',
                    );
                  },
                );
            debugPrint('[AuthService] 3/3: Firestore profile saved successfully.');
          } catch (fsError) {
            debugPrint(
              '[AuthService] Firestore profile save warning ($fsError). Proceeding with authenticated profile.',
            );
          }
        } else {
          debugPrint('[AuthService] 3/3: User is NOT verified yet. Skipping Firestore document creation until verified.');
        }

        notifyListeners();
        return credential;
      } on FirebaseAuthException catch (e) {
        debugPrint('[AuthService] FirebaseAuthException in registration: ${e.code} - ${e.message}');
        _errorMessage = getFriendlyErrorMessage(e.code, e.message);
        rethrow;
      } catch (e, stack) {
        debugPrint('[AuthService] Registration exception: $e\n$stack');
        _errorMessage = 'Registration encountered an error: $e';
        rethrow;
      } finally {
        _setLoading(false);
      }
    }

    _setLoading(false);
    const msg =
        'Registration service is unavailable. Check your connection and try again.';
    _errorMessage = msg;
    throw StateError(msg);
  }

  /// Sign in with Google (using signInWithPopup on web, google_sign_in 7.x on mobile)
  Future<UserCredential?> signInWithGoogle() async {
    _setLoading(true);
    _errorMessage = null;

    final auth = _auth;
    if (auth != null) {
      try {
        UserCredential userCredential;
        String? displayName;
        String? email;
        String? photoUrl;

        if (kIsWeb) {
          debugPrint('[AuthService] Web platform detected (kIsWeb=true): Using FirebaseAuth.signInWithPopup...');
          final googleProvider = GoogleAuthProvider();
          googleProvider.setCustomParameters({'prompt': 'select_account'});
          userCredential = await auth.signInWithPopup(googleProvider);
          displayName = userCredential.user?.displayName;
          email = userCredential.user?.email;
          photoUrl = userCredential.user?.photoURL;
        } else {
          debugPrint('[AuthService] Mobile platform detected: Using GoogleSignIn.instance.authenticate...');
          await _ensureGoogleSignInInitialized();

          final GoogleSignInAccount googleUser =
              await GoogleSignIn.instance.authenticate();

          final GoogleSignInAuthentication googleAuth = googleUser.authentication;
          final AuthCredential credential = GoogleAuthProvider.credential(
            idToken: googleAuth.idToken,
          );

          userCredential = await auth.signInWithCredential(credential);
          displayName = userCredential.user?.displayName ?? googleUser.displayName;
          email = userCredential.user?.email ?? googleUser.email;
          photoUrl = userCredential.user?.photoURL ?? googleUser.photoUrl;
        }

        final user = userCredential.user;

        if (user != null) {
          // Sync profile to Firestore collection 'users' if first time signing in
          final fs = _firestore;
          if (fs != null) {
            try {
              final doc = await fs
                  .collection('users')
                  .doc(user.uid)
                  .get()
                  .timeout(const Duration(seconds: 5));
              if (!doc.exists) {
                final newProfile = UserModel(
                  uid: user.uid,
                  fullName: displayName ?? user.displayName ?? 'Google Student',
                  email: email ?? user.email ?? '',
                  studentOrStaffId: 'STU-${user.uid.substring(0, user.uid.length.clamp(0, 6)).toUpperCase()}',
                  department: 'General Studies',
                  photoUrl: photoUrl ?? user.photoURL ?? '',
                  createdAt: DateTime.now(),
                );
                await fs.collection('users').doc(user.uid).set({
                  ...newProfile.toMap(),
                  'createdAt': FieldValue.serverTimestamp(),
                }).timeout(const Duration(seconds: 5));
                _currentUserProfile = newProfile;
              } else {
                _currentUserProfile = UserModel.fromFirestore(doc);
              }
            } catch (fsErr) {
              debugPrint('Firestore google user profile sync notice: $fsErr');
            }
          }
        }

        notifyListeners();
        return userCredential;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user') {
          debugPrint('[AuthService] Google Sign-in popup closed by user.');
          _setLoading(false);
          return null;
        }
        _errorMessage = getFriendlyErrorMessage(e.code, e.message);
        rethrow;
      } catch (e) {
        final errText = e.toString().toLowerCase();
        // Catch user cancellation or dismissed Google modal safely
        if (errText.contains('canceled') ||
            errText.contains('cancelled') ||
            errText.contains('popup_closed_by_user') ||
            errText.contains('popup-closed-by-user')) {
          debugPrint('[AuthService] Google Sign-in dismissed: $e');
          _setLoading(false);
          return null;
        }
        _errorMessage = 'Google sign-in encountered an error: $e';
        rethrow;
      } finally {
        _setLoading(false);
      }
    }

    _setLoading(false);
    const msg =
        'Google Sign-In is unavailable right now. Check your connection and try again.';
    _errorMessage = msg;
    throw StateError(msg);
  }

  /// Sign out from both Firebase and Google Sign-In
  Future<void> signOut() async {
    _setLoading(true);
    try {
      if (_auth != null) {
        await _auth!.signOut();
      }
      if (!kIsWeb) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (e) {
          debugPrint('GoogleSignIn.instance.signOut notice: $e');
        }
      }
      _currentUserProfile = null;
    } catch (e) {
      debugPrint('Error signing out: $e');
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
