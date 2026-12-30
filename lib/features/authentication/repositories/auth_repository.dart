import 'package:cinevo/features/authentication/models/theatre_application_model.dart';
import 'package:cinevo/features/authentication/models/user_model.dart';
import 'package:cinevo/features/authentication/models/user_role.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:cinevo/features/authentication/services/email_verification_service.dart';
import 'package:cinevo/features/authentication/services/role_service.dart';
import 'package:flutter/foundation.dart';

class AuthRepository {
  final AuthService _authService;
  final EmailVerificationService _emailVerificationService;
  final RoleService _roleService;

  AuthRepository({
    AuthService? authService,
    EmailVerificationService? emailVerificationService,
    RoleService? roleService,
  }) : _authService = authService ?? AuthService(),
       _emailVerificationService =
           emailVerificationService ?? EmailVerificationService(),
       _roleService = roleService ?? RoleService();

  /// Registers a Partner Theatre Admin account with status = 'pending'.
  Future<({UserModel user, TheatreApplicationModel application})>
  registerTheatrePartner({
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
    final credential = await _authService.createUserWithEmail(
      email: businessEmail,
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Failed to create partner account.');
    }

    await _authService.updateDisplayName(ownerName);

    final applicationId = _roleService.generateApplicationId();

    final userModel = UserModel(
      uid: firebaseUser.uid,
      fullName: ownerName,
      email: businessEmail,
      phone: ownerPhone,
      role: UserRole.theatreAdmin,
      emailVerified: false,
      approvalStatus: TheatreApplicationStatus.pending,
      applicationId: applicationId,
    );

    final application = TheatreApplicationModel(
      applicationId: applicationId,
      ownerUid: firebaseUser.uid,
      ownerName: ownerName,
      businessEmail: businessEmail,
      ownerPhone: ownerPhone,
      theatreName: theatreName,
      theatrePhone: theatrePhone,
      address: address,
      city: city,
      state: state,
      pinCode: pinCode,
      auditoriums: auditoriums,
      gstin: gstin,
      status: TheatreApplicationStatus.pending,
    );

    await _roleService.createTheatrePartnerProfile(
      user: userModel,
      application: application,
    );
    await _emailVerificationService.sendVerificationEmail();

    return (user: userModel, application: application);
  }

  Future<({UserModel user, TheatreApplicationModel? application})> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _authService.signInWithEmail(
      email: email,
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Sign-in failed. Please try again.');
    }

    await firebaseUser.reload();
    final isVerified = _authService.currentUser?.emailVerified ?? false;

    var userModel = await _roleService.getUserById(firebaseUser.uid);
    if (userModel == null) {
      throw Exception('Account profile not found in database.');
    }

    // Sync emailVerified flag to Firestore once the user clicks the link
    if (isVerified && !userModel.emailVerified) {
      await _roleService.markEmailVerified(firebaseUser.uid);
      userModel = userModel.copyWith(emailVerified: true);
    }

    TheatreApplicationModel? application;
    if (userModel.applicationId != null) {
      application = await _roleService.getTheatreApplication(
        userModel.applicationId!,
      );
      if (application != null) {
        userModel = userModel.copyWith(approvalStatus: application.status);
      }
    }

    return (user: userModel, application: application);
  }

  Future<bool> refreshEmailVerification() async {
    final verified = await _emailVerificationService.checkEmailVerified();
    final uid = _authService.currentUser?.uid;
    if (verified && uid != null) {
      await _roleService.markEmailVerified(uid);
    }
    return verified;
  }

  Future<void> resendVerificationEmail() =>
      _emailVerificationService.sendVerificationEmail();

  Future<void> sendPasswordResetEmail(String email) =>
      _authService.sendPasswordResetEmail(email);

  Future<void> updatePassword(String newPassword) =>
      _authService.updatePassword(newPassword);

  Future<void> signOut() => _authService.signOut();

  Future<UserModel> registerCustomer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    debugPrint('REGISTER 1/4: Creating Firebase Auth user...');
    final credential = await _authService
        .createUserWithEmail(email: email, password: password)
        .timeout(const Duration(seconds: 15));

    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Failed to create user account.');
    }
    debugPrint('REGISTER 2/4: Auth user created (${firebaseUser.uid})');

    await _authService
        .updateDisplayName(fullName)
        .timeout(const Duration(seconds: 10));

    // Send verification email right after Auth user is created
    debugPrint('REGISTER 3/4: Sending verification email to $email...');
    try {
      await _emailVerificationService.sendVerificationEmail().timeout(
        const Duration(seconds: 15),
      );
      debugPrint('REGISTER 3/4: Verification email sent!');
    } catch (e) {
      debugPrint('REGISTER 3/4 WARNING (email): $e');
    }

    // Save user document to Firestore users/{uid}
    final userModel = UserModel(
      uid: firebaseUser.uid,
      fullName: fullName,
      email: email,
      phone: phone,
      role: UserRole.customer,
      emailVerified: false,
      approvalStatus: null,
    );

    debugPrint(
      'REGISTER 4/4: Saving to Firestore users/${firebaseUser.uid}...',
    );
    await _roleService
        .createCustomerProfile(userModel)
        .timeout(const Duration(seconds: 15));
    debugPrint('REGISTER DONE: Saved in Firestore!');

    return userModel;
  }
}
