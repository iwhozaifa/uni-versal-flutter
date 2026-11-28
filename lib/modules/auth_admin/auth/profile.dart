enum Role {
  student,
  admin;

  static Role parse(String? v) => v == 'admin' ? admin : student;
}

class Profile {
  const Profile({required this.id, required this.email, this.fullName, this.role = Role.student});

  final String id;
  final String email;
  final String? fullName;
  final Role role;

  bool get isAdmin => role == Role.admin;

  String get displayName {
    final n = fullName?.trim();
    if (n != null && n.isNotEmpty) return n;
    return email.split('@').first;
  }

  String get firstName => displayName.split(' ').first;
}
