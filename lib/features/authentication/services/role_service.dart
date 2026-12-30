import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cinevo/features/authentication/models/theatre_application_model.dart';
import 'package:cinevo/features/authentication/models/user_model.dart';

class RoleService {
  final FirebaseFirestore _firestore;

  static const String usersCollection = 'users';
  static const String theatreAppsCollection = 'theatre_applications';

  RoleService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  String generateApplicationId() {
    final year = DateTime.now().year;
    final code = 1000 + Random().nextInt(9000);
    return 'TH-$year-$code';
  }

  Future<void> createCustomerProfile(UserModel user) async {
    await _firestore
        .collection(usersCollection)
        .doc(user.uid)
        .set(user.toMap(isNew: true));
  }

  /// Atomically writes both the user profile (role: theatre_admin, approvalStatus: pending)
  /// and the theatre application document (status: pending).
  Future<void> createTheatrePartnerProfile({
    required UserModel user,
    required TheatreApplicationModel application,
  }) async {
    final batch = _firestore.batch();

    final userRef = _firestore.collection(usersCollection).doc(user.uid);
    final appRef = _firestore
        .collection(theatreAppsCollection)
        .doc(application.applicationId);

    batch.set(userRef, user.toMap(isNew: true));
    batch.set(appRef, application.toMap(isNew: true));

    await batch.commit();
  }

  Future<UserModel?> getUserById(String uid) async {
    final doc = await _firestore.collection(usersCollection).doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.data()!);
  }

  Future<TheatreApplicationModel?> getTheatreApplication(
    String applicationId,
  ) async {
    final doc = await _firestore
        .collection(theatreAppsCollection)
        .doc(applicationId)
        .get();
    if (!doc.exists || doc.data() == null) return null;
    return TheatreApplicationModel.fromMap(doc.data()!);
  }

  Future<void> markEmailVerified(String uid) async {
    await _firestore.collection(usersCollection).doc(uid).update({
      'emailVerified': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
