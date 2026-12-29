import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cinevo/features/authentication/models/user_role.dart';

class TheatreApplicationModel {
  final String applicationId;
  final String ownerUid;
  final String ownerName;
  final String businessEmail;
  final String ownerPhone;
  final String theatreName;
  final String theatrePhone;
  final String address;
  final String city;
  final String state;
  final String pinCode;
  final int auditoriums;
  final String? gstin;
  final TheatreApplicationStatus status;
  final String? rejectionReason;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TheatreApplicationModel({
    required this.applicationId,
    required this.ownerUid,
    required this.ownerName,
    required this.businessEmail,
    required this.ownerPhone,
    required this.theatreName,
    required this.theatrePhone,
    required this.address,
    required this.city,
    required this.state,
    required this.pinCode,
    required this.auditoriums,
    this.gstin,
    this.status = TheatreApplicationStatus.pending,
    this.rejectionReason,
    this.reviewedBy,
    this.reviewedAt,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap({bool isNew = false}) {
    final cleanedGstin = gstin?.trim();
    return {
      'applicationId': applicationId,
      'ownerUid': ownerUid,
      'ownerName': ownerName.trim(),
      'businessEmail': businessEmail.trim().toLowerCase(),
      'ownerPhone': ownerPhone.trim(),
      'theatreName': theatreName.trim(),
      'theatrePhone': theatrePhone.trim(),
      'address': address.trim(),
      'city': city.trim(),
      'state': state.trim(),
      'pinCode': pinCode.trim(),
      'auditoriums': auditoriums,
      'gstin': (cleanedGstin != null && cleanedGstin.isNotEmpty)
          ? cleanedGstin.toUpperCase()
          : null,
      'status': status.value, // Always 'pending' on initial submission
      'rejectionReason': rejectionReason,
      'reviewedBy': reviewedBy,
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory TheatreApplicationModel.fromMap(Map<String, dynamic> map) {
    return TheatreApplicationModel(
      applicationId: map['applicationId'] as String? ?? '',
      ownerUid: map['ownerUid'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      businessEmail: map['businessEmail'] as String? ?? '',
      ownerPhone: map['ownerPhone'] as String? ?? '',
      theatreName: map['theatreName'] as String? ?? '',
      theatrePhone: map['theatrePhone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      city: map['city'] as String? ?? '',
      state: map['state'] as String? ?? '',
      pinCode: map['pinCode'] as String? ?? '',
      auditoriums: (map['auditoriums'] as num?)?.toInt() ?? 0,
      gstin: map['gstin'] as String?,
      status: TheatreApplicationStatus.fromString(map['status'] as String?),
      rejectionReason: map['rejectionReason'] as String?,
      reviewedBy: map['reviewedBy'] as String?,
      reviewedAt: (map['reviewedAt'] as Timestamp?)?.toDate(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
