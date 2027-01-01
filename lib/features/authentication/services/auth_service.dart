import 'dart:convert';
import 'dart:core';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/theatre_application_model.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _googleInitialized = false;

  /// Checks whether an email exists in `users` or `theatre_applications`.
  Future<bool> isEmailRegistered(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    final userQuery = await _firestore
        .collection('users')
        .where('email', isEqualTo: normalized)
        .limit(1)
        .get();
    if (userQuery.docs.isNotEmpty) return true;

    final theatreQuery = await _firestore
        .collection('theatre_applications')
        .where('businessEmail', isEqualTo: normalized)
        .limit(1)
        .get();
    return theatreQuery.docs.isNotEmpty;
  }

  /// Sends a password reset email only if the email is registered.
  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final exists = await isEmailRegistered(normalizedEmail);
      if (!exists) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'This email is not registered. No reset email was sent.',
        );
      }
      await _auth.sendPasswordResetEmail(email: normalizedEmail);
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to send reset email: $e');
    }
  }

  /// Registers a Customer, saves their profile to `users/{uid}`, and sends verification email.
  Future<UserModel> registerCustomer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to create user account.');
      }

      await firebaseUser.updateDisplayName(fullName.trim());

      final UserModel newUser = UserModel(
        uid: firebaseUser.uid,
        fullName: fullName.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
        role: 'customer',
        status: 'active',
        emailVerified: true,
        createdAt: DateTime.now(),
      );

      try {
        await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .set(newUser.toMap());
      } catch (e) {
        // Saving failed, so remove the login to allow a retry
        await firebaseUser.delete();
        rethrow;
      }

      try {
        await firebaseUser.sendEmailVerification();
      } catch (e) {
        debugPrint('Email verification send error: $e');
      }

      return newUser;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      debugPrint('FIRESTORE ERROR: $e');
      if (e is Exception) rethrow;
      throw Exception('Registration failed: $e');
    }
  }

  /// Signs in with Email & Password, updates login metadata in Firestore,
  /// and returns the user's role.
  Future<Map<String, String>> signInWithEmail({
    required String email,
    required String password,
    required bool rememberSession,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        throw Exception('Sign in failed. Please try again.');
      }

      final docRef = _firestore.collection('users').doc(user.uid);
      final doc = await docRef.get();
      final data = doc.data() ?? <String, dynamic>{};

      final String role = (data['role'] as String? ?? 'customer').trim();
      final String status = (data['status'] as String? ?? 'active').trim();

      await docRef.set({
        'lastLoginAt': FieldValue.serverTimestamp(),
        'lastLoginMethod': 'email',
        'rememberSession': rememberSession,
      }, SetOptions(merge: true));

      return {'uid': user.uid, 'role': role, 'status': status};
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Sign in failed: $e');
    }
  }

  /// Signs in with Google (google_sign_in v7.x).
  /// Returns `null` if the user cancels the popup.
  Future<Map<String, dynamic>?> signInWithGoogle({
    required bool rememberSession,
  }) async {
    try {
      if (!_googleInitialized) {
        await _googleSignIn.initialize();
        _googleInitialized = true;
      }

      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );
      final User? user = userCredential.user;
      if (user == null) {
        throw Exception('Google sign in failed. Please try again.');
      }

      final docRef = _firestore.collection('users').doc(user.uid);
      final existingDoc = await docRef.get();
      final bool isNewUser =
          (userCredential.additionalUserInfo?.isNewUser ?? false) ||
          !existingDoc.exists;
      final String role = existingDoc.data()?['role'] as String? ?? 'customer';

      if (isNewUser) {
        await docRef.set({
          'uid': user.uid,
          'fullName': user.displayName ?? '',
          'email': (user.email ?? '').trim().toLowerCase(),
          'phone': user.phoneNumber ?? '',
          'photoUrl': user.photoURL ?? '',
          'role': 'customer',
          'emailVerified': true,
          'status': 'active',
          'authProvider': 'google',
          'accountAction': 'registered_with_google',
          'lastLoginMethod': 'google',
          'rememberSession': rememberSession,
          'createdAt': FieldValue.serverTimestamp(),
          'lastLoginAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        await docRef.set({
          'authProvider': existingDoc.data()?['authProvider'] ?? 'google',
          'accountAction': 'logged_in_with_google',
          'lastLoginMethod': 'google',
          'rememberSession': rememberSession,
          'lastLoginAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      return {'role': role, 'isNewUser': isNewUser};
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      throw Exception('Google sign in failed: ${e.description ?? e.code.name}');
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Google sign in failed: $e');
    }
  }

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'user-not-found':
        return 'This email is not registered. No reset email was sent.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return e.message ?? 'Authentication error occurred.';
    }
  }

  /// Signs out from both Firebase Auth and Google Sign-In.
  Future<void> signOut() async {
    try {
      if (_googleInitialized) {
        await _googleSignIn.signOut();
      }
      await _auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: $e');
    }
  }

  /// Registers a Theatre Admin, Base64-encodes the optional cinema license PDF
  /// (<= 700 KB raw so it fits within Firestore's 1 MiB document limit), and
  /// creates a pending document in `theatre_applications`.

  /// Fetches the theatre admin's current application status from Firestore.
  Future<Map<String, dynamic>?> getTheatreApplication(String uid) async {
    try {
      final doc = await _firestore
          .collection('theatre_applications')
          .doc(uid)
          .get();
      return doc.data();
    } catch (e) {
      debugPrint('Error fetching theatre application: $e');
      return null;
    }
  }

  /// Registers one Theatre Admin account with multiple theatres.
  ///
  /// Each theatre is saved as a separate document:
  /// theatre_applications/{uid}/theatres/{theatreId}
  ///
  /// Expected theatre map:
  /// {
  ///   'theatreName': 'Grand Cinema',
  ///   'theatreAddress': 'Ahmedabad, Gujarat',
  ///   'latitude': 23.0225,       // optional
  ///   'longitude': 72.5714,      // optional
  ///   'auditoriums': [
  ///     {'name': 'Screen 1', 'capacity': 150},
  ///     {'name': 'Screen 2', 'capacity': 100},
  ///   ],
  ///   'licenseOrTaxId': 'ABC123',
  ///   'licenseFileBytes': Uint8List(...), // optional
  ///   'licenseFileName': 'license.pdf',   // optional
  /// }
  Future<Map<String, dynamic>> registerTheatre({
    required String ownerName,
    required String businessEmail,
    required String ownerMobile,
    required String password,
    required List<Map<String, dynamic>> theatres,
  }) async {
    final normalizedEmail = businessEmail.trim().toLowerCase();

    if (theatres.isEmpty) {
      throw Exception('Please add at least one theatre.');
    }

    if (theatres.length > 490) {
      throw Exception('Too many theatres in one registration.');
    }

    User? newAdmin;

    try {
      // 1. Create only ONE Firebase account for the admin.
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          );

      final User? firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Failed to create theatre admin account.');
      }

      newAdmin = firebaseUser;

      await firebaseUser.updateDisplayName(ownerName.trim());

      try {
        await firebaseUser.sendEmailVerification();
      } catch (e) {
        debugPrint('Email verification send error: $e');
      }

      final String uid = firebaseUser.uid;
      final String applicationId = 'CIN-${uid.substring(0, 6).toUpperCase()}';

      // 2. Create the admin profile.
      final theatreUser = UserModel(
        uid: uid,
        fullName: ownerName.trim(),
        email: normalizedEmail,
        phone: ownerMobile.trim(),
        role: 'theatre_admin',
        status: 'pending_approval',
        emailVerified: true,
        createdAt: DateTime.now(),
      );

      final WriteBatch batch = _firestore.batch();

      final userRef = _firestore.collection('users').doc(uid);
      batch.set(userRef, theatreUser.toMap());

      // 3. Create the main application document.
      final applicationRef = _firestore
          .collection('theatre_applications')
          .doc(uid);

      batch.set(applicationRef, {
        'uid': uid,
        'applicationId': applicationId,
        'ownerName': ownerName.trim(),
        'businessEmail': normalizedEmail,
        'ownerMobile': ownerMobile.trim(),
        'totalTheatres': theatres.length,
        'status': 'pending_approval',
        'currentStep': 2,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Save every theatre as a separate document.
      final theatresCollection = applicationRef.collection('theatres');

      final List<String> registeredTheatreIds = [];

      for (int i = 0; i < theatres.length; i++) {
        final theatre = theatres[i];

        final String theatreName = (theatre['theatreName'] ?? '')
            .toString()
            .trim();

        final String theatreAddress = (theatre['theatreAddress'] ?? '')
            .toString()
            .trim();

        if (theatreName.isEmpty || theatreAddress.isEmpty) {
          throw Exception(
            'Please enter the name and address for Theatre ${i + 1}.',
          );
        }

        final auditoriumList = (theatre['auditoriums'] as List<dynamic>?) ?? [];

        final Uint8List? licenseBytes =
            theatre['licenseFileBytes'] as Uint8List?;

        final String? licenseName = theatre['licenseFileName'] as String?;

        if (licenseBytes != null && licenseBytes.length > 700 * 1024) {
          throw Exception('The license PDF for $theatreName exceeds 700 KB.');
        }

        final String? encodedLicense = licenseBytes == null
            ? null
            : base64Encode(licenseBytes);

        final String theatreId = theatresCollection.doc().id;
        registeredTheatreIds.add(theatreId);

        final theatreRef = theatresCollection.doc(theatreId);

        batch.set(theatreRef, {
          'theatreId': theatreId,
          'uid': uid,
          'theatreName': theatreName,
          'theatreAddress': theatreAddress,
          'latitude': theatre['latitude'],
          'longitude': theatre['longitude'],
          'auditoriums': auditoriumList,
          'licenseOrTaxId': (theatre['licenseOrTaxId'] ?? '')
              .toString()
              .trim()
              .toUpperCase(),
          'verificationDocBase64': encodedLicense,
          'verificationDocName': licenseName,
          'verificationDocMimeType': encodedLicense == null
              ? null
              : 'application/pdf',
          'status': 'pending_approval',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // 5. Save all documents together.
      await batch.commit();

      return {
        'uid': uid,
        'applicationId': applicationId,
        'ownerName': ownerName.trim(),
        'totalTheatres': theatres.length,
        'theatreIds': registeredTheatreIds,
        'status': 'pending_approval',
        'currentStep': 2,
      };
    } on FirebaseAuthException catch (e) {
      await newAdmin?.delete();
      throw Exception(_handleAuthException(e));
    } catch (e) {
      // Saving failed, so remove the login to allow a retry
      await newAdmin?.delete();
      if (e is Exception) rethrow;
      throw Exception('Theatre registration failed: $e');
    }
  }
}
