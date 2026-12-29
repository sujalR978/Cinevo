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
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } catch (e) {
      _errorMessage = 'Registration failed. Please try again.';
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
}
