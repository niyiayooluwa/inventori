/// {@template user_model}
/// A model class representing a user in the application.
///
/// Layer: **Data** — Maps to the `users` table in the SQLite database.
///
/// Responsibilities:
///   - Hold credential and identity details for authenticated access.
///   - Provide methods to translate between object instances and database maps.
///
/// What it does NOT do:
///   - It does not contain plaintext passwords/PINs (only [pinHash]).
///   - Does not perform authentication directly (that is handled by auth usecases).
/// {@endtemplate}
class UserModel {
  /// The unique identifier of the user.
  /// 
  /// Null if not yet saved to the database.
  final int? id;
  
  /// The display name of the user.
  final String name;
  
  /// The hashed PIN of the user used for authentication.
  /// 
  /// Never store plaintext PINs.
  final String pinHash;
  
  /// The role of the user (e.g., 'owner', 'attendant').
  /// 
  /// Determines authorization access in the app.
  final String role;
  
  /// The hashed recovery code used for resetting the PIN.
  final String recoveryCode;
  
  /// Flag indicating if the user account is active.
  /// 
  /// Uses integer representation (1 for active, 0 for inactive).
  final int isActive;
  
  /// The ISO 8601 timestamp when the user account was created.
  final String createdAt;
  
  /// The ISO 8601 timestamp when the user last logged in.
  /// 
  /// Nullable because a newly created user hasn't logged in yet.
  final String? lastLoginAt;

  /// Creates a new [UserModel] instance.
  ///
  /// Requires all fields except [id] and [lastLoginAt], which are optional.
  /// Defaults [isActive] to 1.
  UserModel({
    this.id,
    required this.name,
    required this.pinHash,
    required this.role,
    required this.recoveryCode,
    this.isActive = 1,
    required this.createdAt,
    this.lastLoginAt,
  });

  /// Converts this [UserModel] to a [Map] representation.
  ///
  /// Returns: A [Map<String, dynamic>] mapping properties to `users` table columns.
  ///
  /// NOTE: [id] is excluded if null to permit SQLite's auto-increment behavior.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'pin_hash': pinHash,
      'role': role,
      'recovery_code': recoveryCode,
      'is_active': isActive,
      'created_at': createdAt,
      'last_login_at': lastLoginAt,
    };
  }

  /// Creates a [UserModel] from a [Map] representation.
  ///
  /// [param] map A map matching the database schema.
  ///
  /// Returns: A populated [UserModel].
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      pinHash: map['pin_hash'],
      role: map['role'],
      recoveryCode: map['recovery_code'],
      isActive: map['is_active'],
      createdAt: map['created_at'],
      lastLoginAt: map['last_login_at'],
    );
  }

  /// Returns a new [UserModel] with the specified fields replaced
  /// by the new values.
  ///
  /// Parameters reflect class fields. Omitted fields default to current values.
  ///
  /// Returns: A new [UserModel] carrying the updated values.
  UserModel copyWith({
    int? id,
    String? name,
    String? pinHash,
    String? role,
    String? recoveryCode,
    int? isActive,
    String? createdAt,
    String? lastLoginAt,
  }) {
    // If a new value isn't provided, fall back to the existing one
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      pinHash: pinHash ?? this.pinHash,
      role: role ?? this.role,
      recoveryCode: recoveryCode ?? this.recoveryCode,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }
}
