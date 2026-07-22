class ProfileModel {
  final String id;
  final String name;
  final String? avatarUrl;
  final String? email;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProfileModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.email,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? 'New User',
      avatarUrl: map['avatar_url'] as String?,
      email: map['email'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  ProfileModel copyWith({String? name, String? avatarUrl}) {
    return ProfileModel(
      id: id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      email: email,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  String get initial => name.isNotEmpty ? name[0].toUpperCase() : '?';
}
