class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final bool isGuest;
  final bool isAdmin;
  final String status;
  final DateTime? createdAt;

  const UserModel({
    required this.id,
    required this.name,
    this.email = '',
    required this.phone,
    this.isGuest = false,
    this.isAdmin = false,
    this.status = 'active',
    this.createdAt,
  });

  bool get isActive => status.toLowerCase() == 'active';

  factory UserModel.guest() {
    return const UserModel(
      id: 'guest_user',
      name: 'Guest Customer',
      email: '',
      phone: '',
      isGuest: true,
      isAdmin: false,
      status: 'active',
    );
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    final rawCreatedAt = map['createdAt'];
    DateTime? createdAt;
    if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    } else if (rawCreatedAt is num) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(rawCreatedAt.toInt());
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt);
    }

    return UserModel(
      id: id,
      name: map['name']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      isGuest: map['isGuest'] as bool? ?? false,
      isAdmin: map['isAdmin'] as bool? ?? false,
      status: map['status']?.toString() ?? 'active',
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'isGuest': isGuest,
      'isAdmin': isAdmin,
      'status': status,
      if (createdAt != null) 'createdAt': createdAt!.millisecondsSinceEpoch,
    };
  }
}
