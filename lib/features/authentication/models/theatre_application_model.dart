import 'package:cloud_firestore/cloud_firestore.dart';

class TheatreApplicationModel {
  final String uid;
  final String applicationId;
  final String ownerName;
  final String businessEmail;
  final String ownerMobile;
  final String theatreName;
  final String theatreAddress;
  final double? latitude;
  final double? longitude;
  final int auditoriums;
  final String licenseOrTaxId;
  final String? verificationDocUrl;
  final String? verificationDocName;
  final String? verificationDocBase64;
  final String? verificationDocMimeType;
  final String status;
  final int currentStep;
  final DateTime? createdAt;

  const TheatreApplicationModel({
    required this.uid,
    required this.applicationId,
    required this.ownerName,
    required this.businessEmail,
    required this.ownerMobile,
    required this.theatreName,
    required this.theatreAddress,
    this.latitude,
    this.longitude,
    required this.auditoriums,
    required this.licenseOrTaxId,
    this.verificationDocUrl,
    this.verificationDocName,
    this.verificationDocBase64,
    this.verificationDocMimeType,
    this.status = 'pending_approval',
    this.currentStep = 2,
    this.createdAt,
  });

  bool get hasLocationCoordinates => latitude != null && longitude != null;

  bool get hasVerificationDoc =>
      (verificationDocBase64 != null && verificationDocBase64!.isNotEmpty) ||
      (verificationDocUrl != null && verificationDocUrl!.isNotEmpty);

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'applicationId': applicationId,
      'ownerName': ownerName.trim(),
      'businessEmail': businessEmail.trim().toLowerCase(),
      'ownerMobile': ownerMobile.trim(),
      'theatreName': theatreName.trim(),
      'theatreAddress': theatreAddress.trim(),
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'auditoriums': auditoriums,
      'licenseOrTaxId': licenseOrTaxId.trim().toUpperCase(),
      if (verificationDocUrl != null) 'verificationDocUrl': verificationDocUrl,
      if (verificationDocName != null)
        'verificationDocName': verificationDocName,
      if (verificationDocBase64 != null)
        'verificationDocBase64': verificationDocBase64,
      if (verificationDocMimeType != null)
        'verificationDocMimeType': verificationDocMimeType,
      'status': status,
      'currentStep': currentStep,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory TheatreApplicationModel.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['createdAt'];
    DateTime? parsedDate;
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedDate = rawCreatedAt;
    }

    return TheatreApplicationModel(
      uid: (map['uid'] ?? '').toString(),
      applicationId: (map['applicationId'] ?? '').toString(),
      ownerName: (map['ownerName'] ?? '').toString(),
      businessEmail: (map['businessEmail'] ?? '').toString(),
      ownerMobile: (map['ownerMobile'] ?? '').toString(),
      theatreName: (map['theatreName'] ?? '').toString(),
      theatreAddress: (map['theatreAddress'] ?? map['address'] ?? '')
          .toString(),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      auditoriums: (map['auditoriums'] as num?)?.toInt() ?? 1,
      licenseOrTaxId: (map['licenseOrTaxId'] ?? map['gstin'] ?? '').toString(),
      verificationDocUrl: map['verificationDocUrl'] as String?,
      verificationDocName: map['verificationDocName'] as String?,
      verificationDocBase64: map['verificationDocBase64'] as String?,
      verificationDocMimeType: map['verificationDocMimeType'] as String?,
      status: (map['status'] ?? 'pending_approval').toString(),
      currentStep: (map['currentStep'] as num?)?.toInt() ?? 2,
      createdAt: parsedDate,
    );
  }
}
