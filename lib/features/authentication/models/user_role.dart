enum UserRole {
  customer,
  theatreAdmin,
  superAdmin;

  String get value {
    switch (this) {
      case UserRole.customer:
        return 'customer';
      case UserRole.theatreAdmin:
        return 'theatre_admin';
      case UserRole.superAdmin:
        return 'super_admin';
    }
  }

  String get displayName {
    switch (this) {
      case UserRole.customer:
        return 'Customer';
      case UserRole.theatreAdmin:
        return 'Theatre Admin';
      case UserRole.superAdmin:
        return 'Super Admin';
    }
  }

  static UserRole fromString(String? value) {
    switch (value) {
      case 'theatre_admin':
        return UserRole.theatreAdmin;
      case 'super_admin':
        return UserRole.superAdmin;
      case 'customer':
      default:
        return UserRole.customer;
    }
  }
}

enum TheatreApplicationStatus {
  pending,
  approved,
  rejected;

  String get value => name; // 'pending' | 'approved' | 'rejected'

  static TheatreApplicationStatus fromString(String? value) {
    switch (value) {
      case 'approved':
        return TheatreApplicationStatus.approved;
      case 'rejected':
        return TheatreApplicationStatus.rejected;
      case 'pending':
      default:
        return TheatreApplicationStatus.pending;
    }
  }
}
