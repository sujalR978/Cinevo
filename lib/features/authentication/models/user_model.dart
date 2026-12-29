import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cinevo/features/authentication/models/user_role.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final UserRole role;
  final bool emailVerified;
  final TheatreApplicationStatus? approvalStatus;
  final String? applicationId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    this.emailVerified = false,
    this.approvalStatus,
    this.applicationId,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'uid': uid,
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'role': role.value,
      'emailVerified': emailVerified,
      'approvalStatus': approvalStatus?.value,
      'applicationId': applicationId,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      role: UserRole.fromString(map['role'] as String?),
      emailVerified: map['emailVerified'] as bool? ?? false,
      approvalStatus: map['approvalStatus'] != null
          ? TheatreApplicationStatus.fromString(map['approvalStatus'] as String)
          : null,
      applicationId: map['applicationId'] as String?,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  UserModel copyWith({
    bool? emailVerified,
    TheatreApplicationStatus? approvalStatus,
    String? applicationId,
  }) {
    return UserModel(
      uid: uid,
      fullName: fullName,
      email: email,
      phone: phone,
      role: role,
      emailVerified: emailVerified ?? this.emailVerified,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      applicationId: applicationId ?? this.applicationId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
