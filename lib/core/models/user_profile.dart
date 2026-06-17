class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.password,
    required this.age,
    this.isRegistered = false,
  });

  final String name;
  final String email;
  final String password;
  final int age;
  final bool isRegistered;

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'password': password,
        'age': age,
        'isRegistered': isRegistered,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        password: json['password'] as String? ?? '',
        age: json['age'] as int? ?? 0,
        isRegistered: json['isRegistered'] as bool? ?? false,
      );

  UserProfile copyWith({
    String? name,
    String? email,
    String? password,
    int? age,
    bool? isRegistered,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      age: age ?? this.age,
      isRegistered: isRegistered ?? this.isRegistered,
    );
  }
}
