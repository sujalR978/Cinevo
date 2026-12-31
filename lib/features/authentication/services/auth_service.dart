import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _googleInitialized = false;

  /// Registers a Customer, saves their profile to `users/{uid}`, and sends verification email.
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

  /// Signs in with Email & Password, updates login metadata in Firestore,
  /// and returns the user's role.
  Future<Map<String, String>> signInWithEmail({
    required String email,
    required String password,
    required bool rememberSession,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        throw Exception('Sign in failed. Please try again.');
      }

      final docRef = _firestore.collection('users').doc(user.uid);
      final doc = await docRef.get();
      final data = doc.data() ?? {};

      final String role = (data['role'] as String? ?? 'customer').trim();
      final String status = (data['status'] as String? ?? 'active').trim();

      await docRef.set({
        'lastLoginAt': FieldValue.serverTimestamp(),
        'lastLoginMethod': 'email',
        'rememberSession': rememberSession,
      }, SetOptions(merge: true));

      return {'uid': user.uid, 'role': role, 'status': status};
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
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
          'email': user.email ?? '',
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
        return null; // User closed the Google popup
      }
      throw Exception('Google sign in failed: ${e.description ?? e.code.name}');
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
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
        return 'No account found with this email.';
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

  /// Registers a Theatre Admin and creates a pending document in `theatre_applications`.
  /// Returns the generated application summary for `ApplicationUnderReviewScreen`.
  Future<Map<String, dynamic>?> registerTheatre({
    required String ownerName,
    required String businessEmail,
    required String ownerMobile,
    required String password,
    required String theatreName,
    required String theatreContact,
    required String address,
    required String city,
    required String state,
    required String pinCode,
    required int auditoriums,
    required String gstin,
  }) async {
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: businessEmail.trim(),
            password: password,
          );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to create theatre account.');
      }

      await firebaseUser.updateDisplayName(ownerName.trim());

      try {
        await firebaseUser.sendEmailVerification();
      } catch (e) {
        debugPrint('Email verification send error: $e');
      }

      final String applicationId =
          'CIN-${firebaseUser.uid.substring(0, 6).toUpperCase()}';

      final UserModel theatreUser = UserModel(
        uid: firebaseUser.uid,
        fullName: ownerName.trim(),
        email: businessEmail.trim(),
        phone: ownerMobile.trim(),

        role: 'theatre_admin',
        status: 'pending_approval',
        emailVerified: true,
        createdAt: DateTime.now(),
      );

      final WriteBatch batch = _firestore.batch();

      final userRef = _firestore.collection('users').doc(firebaseUser.uid);
      batch.set(userRef, theatreUser.toMap());

      final appRef = _firestore
          .collection('theatre_applications')
          .doc(firebaseUser.uid);
      batch.set(appRef, {
        'uid': firebaseUser.uid,
        'applicationId': applicationId,
        'ownerName': ownerName.trim(),
        'businessEmail': businessEmail.trim(),
        'ownerMobile': ownerMobile.trim(),
        'theatreName': theatreName.trim(),
        'theatreContact': theatreContact.trim(),
        'address': address.trim(),
        'city': city.trim(),
        'state': state.trim(),
        'pinCode': pinCode.trim(),
        'auditoriums': auditoriums,
        'gstin': gstin.trim().toUpperCase(),
        'status': 'pending_approval',
        'currentStep': 2,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      return {
        'uid': firebaseUser.uid,
        'applicationId': applicationId,
        'theatreName': theatreName.trim(),
        'ownerName': ownerName.trim(),
        'location': '${city.trim()}, ${state.trim()}',
        'status': 'pending_approval',
        'currentStep': 2,
      };
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Theatre registration failed: $e');
    }
  }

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
}
