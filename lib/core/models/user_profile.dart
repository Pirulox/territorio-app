import 'dart:convert';
import 'package:crypto/crypto.dart';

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
  /// Stored as a SHA-256 hash, never in plaintext.
  final String password;
  final int age;
  final bool isRegistered;

  /// Hash a plaintext password using SHA-256.
  static String hashPassword(String plaintext) {
    final bytes = utf8.encode(plaintext);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Create a profile with auto-hashed password from plaintext.
  factory UserProfile.withHashedPassword({
    required String name,
    required String email,
    required String plaintextPassword,
    required int age,
    bool isRegistered = false,
  }) {
    return UserProfile(
      name: name,
      email: email,
      password: hashPassword(plaintextPassword),
      age: age,
      isRegistered: isRegistered,
    );
  }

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
