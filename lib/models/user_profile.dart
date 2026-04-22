class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.department,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String department;
  final String role;

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'DeskDine Staff',
      email: map['email'] as String? ?? '',
      department: map['department'] as String? ?? '',
      role: map['role'] as String? ?? 'staff',
    );
  }
}
