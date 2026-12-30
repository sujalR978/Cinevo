import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:cinevo/features/authentication/models/theatre_application_model.dart';
import 'package:cinevo/features/authentication/models/user_model.dart';
import 'package:cinevo/features/authentication/repositories/auth_repository.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;

  AuthProvider({AuthRepository? repository})
    : _repository = repository ?? AuthRepository();

  bool _isLoading = false;
  String? _errorMessage;
  UserModel? _currentUser;
  TheatreApplicationModel? _currentApplication;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel? get currentUser => _currentUser;
  TheatreApplicationModel? get currentApplication => _currentApplication;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> registerCustomer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _currentUser = await _repository.registerCustomer(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
      );
      _currentApplication = null;
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('REGISTER AUTH ERROR [${e.code}]: ${e.message}');
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } on FirebaseException catch (e) {
      debugPrint('REGISTER FIRESTORE ERROR [${e.code}]: ${e.message}');
      _errorMessage = 'Firestore (${e.code}): ${e.message}';
      return false;
    } catch (e) {
      debugPrint('REGISTER ERROR: $e');
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> registerTheatrePartner({
    required String ownerName,
    required String businessEmail,
    required String ownerPhone,
    required String password,
    required String theatreName,
    required String theatrePhone,
    required String address,
    required String city,
    required String state,
    required String pinCode,
    required int auditoriums,
    String? gstin,
  }) async {
    _setLoading(true);
    try {
      final result = await _repository.registerTheatrePartner(
        ownerName: ownerName,
        businessEmail: businessEmail,
        ownerPhone: ownerPhone,
        password: password,
        theatreName: theatreName,
        theatrePhone: theatrePhone,
        address: address,
        city: city,
        state: state,
        pinCode: pinCode,
        auditoriums: auditoriums,
        gstin: gstin,
      );
      _currentUser = result.user;
      _currentApplication = result.application;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } catch (e) {
      _errorMessage = 'Application submission failed. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    _setLoading(true);
    try {
      final result = await _repository.signIn(email: email, password: password);
      _currentUser = result.user;
      _currentApplication = result.application;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> refreshEmailVerification() async {
    try {
      final verified = await _repository.refreshEmailVerification();
      if (verified && _currentUser != null) {
        _currentUser = _currentUser!.copyWith(emailVerified: true);
        notifyListeners();
      }
      return verified;
    } catch (_) {
      return false;
    }
  }

  Future<void> resendVerificationEmail() async {
    try {
      await _repository.resendVerificationEmail();
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.mapAuthError(e);
      notifyListeners();
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    _setLoading(true);
    try {
      await _repository.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } catch (_) {
      _errorMessage = 'Could not send reset email. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updatePassword(String newPassword) async {
    _setLoading(true);
    try {
      await _repository.updatePassword(newPassword);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    _currentUser = null;
    _currentApplication = null;
    _errorMessage = null;
    notifyListeners();
  }
}
