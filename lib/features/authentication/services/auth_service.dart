import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<UserModel> registerCustomer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      // 1. Create user in Firebase Authentication
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to create user account.');
      }

      // 2. Update display name in Firebase Auth
      await firebaseUser.updateDisplayName(fullName.trim());

      // 3. Build UserModel
      final UserModel newUser = UserModel(
        uid: firebaseUser.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: 'customer',
        status: 'active',
        emailVerified: false,
        createdAt: DateTime.now(),
      );

      // 4. Save to Cloud Firestore FIRST
      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(newUser.toMap());

      // 5. Send verification email separately so it doesn't block Firestore
      try {
        await firebaseUser.sendEmailVerification();
      } catch (e) {
        debugPrint('Email verification send error: $e');
      }

      return newUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      debugPrint('FIRESTORE ERROR: $e');
      throw Exception('Registration failed: $e');
    }
  }

  // Keep your existing registerTheatre(...) and _handleAuthException(...) below

  /// Registers a Customer, saves their profile to `users/{uid}`, and sends verification email.

  /// Registers a Theatre Admin and creates a pending document in `theatre_applications`.
  Future<void> registerTheatre({
    required String ownerName,
    required String theatreName,
    required String email,
    required String phone,
    required String city,
    required String address,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to create theatre account.');
      }

      await firebaseUser.updateDisplayName(ownerName.trim());
      await firebaseUser.sendEmailVerification();

      final UserModel theatreUser = UserModel(
        uid: firebaseUser.uid,
        fullName: ownerName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: 'theatre_admin',
        status: 'pending_approval',
        emailVerified: false,
        createdAt: DateTime.now(),
      );

      // Use a batch write so both documents succeed or fail together
      final WriteBatch batch = _firestore.batch();

      final userRef = _firestore.collection('users').doc(firebaseUser.uid);
      batch.set(userRef, theatreUser.toMap());

      final appRef = _firestore
          .collection('theatre_applications')
          .doc(firebaseUser.uid);
      batch.set(appRef, {
        'uid': firebaseUser.uid,
        'ownerName': ownerName.trim(),
        'theatreName': theatreName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'city': city.trim(),
        'address': address.trim(),
        'status': 'pending_approval',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Theatre registration failed: $e');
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

      default:
        return e.message ?? 'Authentication error occurred.';
    }
  }
}
