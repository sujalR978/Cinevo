import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class EmailVerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. Service ID from your EmailJS Gmail service
  static const String _serviceId = 'service_rye06kd';
  // 2. Replace with Template ID from your template's Settings tab
  static const String _templateId = 'template_kme05fq';
  // 3. Replace with Public Key from EmailJS -> Account
  static const String _publicKey = 'a1--9E0K0SQmUMLf1';

  /// Generates a 6-digit OTP, saves it in Firestore (valid 15 min), and emails it.
  Future<void> sendOtp({
    required String uid,
    required String email,
    required String fullName,
  }) async {
    final otp = (100000 + Random.secure().nextInt(900000)).toString();
    final expiresAt = DateTime.now().add(const Duration(minutes: 15));

    // Format expiry time (e.g., "5:33 PM") for {{time}} in your EmailJS template
    final hour12 = expiresAt.hour % 12 == 0 ? 12 : expiresAt.hour % 12;
    final minute = expiresAt.minute.toString().padLeft(2, '0');
    final period = expiresAt.hour >= 12 ? 'PM' : 'AM';
    final formattedTime = '$hour12:$minute $period';

    // 1. Save OTP in Firestore
    await _firestore.collection('email_otps').doc(uid).set({
      'otp': otp,
      'email': email,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'verified': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 2. Send email via EmailJS REST API matching your template variables
    final response = await http.post(
      Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'service_id': _serviceId,
        'template_id': _templateId,
        'user_id': _publicKey,

        'accessToken': ' txzHzCAcbAPDksOhCsQLV',
        'template_params': {
          'email': email,
          'passcode': otp,
          'time': formattedTime,
        },
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to send OTP email: ${response.body}');
    }
  }

  /// Verifies the 6-digit OTP against Firestore and marks the user verified.
  Future<bool> verifyOtp({
    required String uid,
    required String enteredCode,
  }) async {
    final doc = await _firestore.collection('email_otps').doc(uid).get();
    if (!doc.exists) return false;

    final data = doc.data()!;
    final savedOtp = data['otp'] as String?;
    final expiresAt = (data['expiresAt'] as Timestamp?)?.toDate();

    if (savedOtp == null || expiresAt == null) return false;
    if (DateTime.now().isAfter(expiresAt)) return false;

    if (savedOtp == enteredCode.trim()) {
      final batch = _firestore.batch();
      batch.update(_firestore.collection('users').doc(uid), {
        'emailVerified': true,
      });
      batch.delete(_firestore.collection('email_otps').doc(uid));
      await batch.commit();
      return true;
    }

    return false;
  }
}
