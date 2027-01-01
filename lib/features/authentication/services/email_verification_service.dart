import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

class EmailVerificationService {
  static String? _otp;
  static String? _mail;
  static DateTime? _exp;

  // 1. Service ID from your EmailJS Gmail service
  static const String _serviceId = 'service_rye06kd';
  // 2. Replace with Template ID from your template's Settings tab
  static const String _templateId = 'template_kme05fq';
  // 3. Replace with Public Key from EmailJS -> Account
  static const String _publicKey = 'a1--9E0K0SQmUMLf1';

  /// Generates a 6-digit OTP (valid 15 min) and emails it.
  Future<void> sendOtp({required String email}) async {
    final otp = (100000 + Random.secure().nextInt(900000)).toString();
    final expiresAt = DateTime.now().add(const Duration(minutes: 15));

    // Format expiry time (e.g., "5:33 PM") for {{time}} in your EmailJS template
    final hour12 = expiresAt.hour % 12 == 0 ? 12 : expiresAt.hour % 12;
    final minute = expiresAt.minute.toString().padLeft(2, '0');
    final period = expiresAt.hour >= 12 ? 'PM' : 'AM';
    final formattedTime = '$hour12:$minute $period';

    // Send email via EmailJS REST API matching your template variables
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

    _otp = otp;
    _mail = email;
    _exp = expiresAt;
  }

  /// Returns true if the code matches this email and has not expired.
  bool verifyOtp({required String email, required String code}) {
    if (_otp == null || _mail != email) return false;
    if (DateTime.now().isAfter(_exp!)) return false;
    return _otp == code.trim();
  }

  /// Removes the OTP after the account is created.
  void clearOtp() {
    _otp = null;
    _mail = null;
    _exp = null;
  }
}
