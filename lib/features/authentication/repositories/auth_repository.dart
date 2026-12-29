import 'package:cinevo/features/authentication/models/theatre_application_model.dart';
import 'package:cinevo/features/authentication/models/user_model.dart';
import 'package:cinevo/features/authentication/models/user_role.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:cinevo/features/authentication/services/email_verification_service.dart';
import 'package:cinevo/features/authentication/services/role_service.dart';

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

  /// Registers a standard Customer account.
  Future<UserModel> registerCustomer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final credential = await _authService.createUserWithEmail(
      email: email,
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Failed to create user account.');
    }

    await _authService.updateDisplayName(fullName);

    final userModel = UserModel(
      uid: firebaseUser.uid,
      fullName: fullName,
      email: email,
      phone: phone,
      role: UserRole.customer,
      emailVerified: false,
      approvalStatus: null,
    );

    await _roleService.createCustomerProfile(userModel);
    await _emailVerificationService.sendVerificationEmail();

    return userModel;
  }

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
}
