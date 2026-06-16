/// {@template user_repository}
/// Handles local database operations for users.
///
/// Layer: **Data** (Repository)
/// 
/// Responsibilities:
///   - Persist user accounts to the local SQLite database.
///   - Securely hash PINs and handle local user authentication.
///   - Retrieve and update user details.
///
/// Relationships:
///   - Depends on `DatabaseHelper` to interact with SQLite.
///   - Returns `UserModel` objects for use by domain UseCases.
/// {@endtemplate}

import 'package:sqflite/sqflite.dart';
import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/user_model.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

/// A repository class that handles data operations related to users.
///
/// Pattern: **Repository**
///
/// What it manages:
///   - CRUD operations exclusively for the `users` table.
///   - Core cryptographic hashing for local auth.
///
/// What it does NOT do:
///   - Maintain the active logged-in user session state (that is usually handled by an AuthNotifier).
///
/// Gotchas:
///   - PIN hashing is handled natively using `crypto`. Ensure plain-text PINs are never saved.
class UserRepository {
  /// The local database instance used for executing queries.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Hashes the given PIN using SHA-256.
  ///
  /// Used to ensure that raw PINs are not stored in plaintext in the database.
  ///
  /// [param] pin The raw plain-text string to hash.
  ///
  /// Returns:
  ///   A [String] containing the hexadecimal representation of the SHA-256 digest.
  ///
  /// Throws:
  ///   Nothing directly.
  ///
  /// NOTE: For tighter security, a salt could be appended. For simple POS systems, a bare SHA-256 often suffices locally.
  ///
  /// Example:
  /// ```dart
  /// final hashed = repo.hashPin("1234");
  /// ```
  String hashPin(String pin) {
    // Convert the string to UTF-8 bytes before hashing.
    var bytes = utf8.encode(pin);
    // Apply SHA-256 algorithm.
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Creates a new user in the database.
  ///
  /// [param] user The user data model to persist. The `pin_hash` field should already be hashed, or will be assumed so.
  ///
  /// Returns:
  ///   A [Future] completing with the newly inserted row ID.
  ///
  /// Throws:
  ///   Platform exceptions on database failure (e.g. unique constraint failure if added later).
  Future<int> createUser(UserModel user) async {
    final db = await _dbHelper.database;
    return await db.insert('users', user.toMap());
  }

  /// Retrieves a user by their unique ID.
  ///
  /// [param] id The integer ID of the user to fetch.
  ///
  /// Returns:
  ///   A [Future] completing with a [UserModel] if found, or `null` if no user exists with the given ID.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<UserModel?> getUserById(int id) async {
    final db = await _dbHelper.database;
    // Execute query targeting a specific ID.
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );

    // Check if the result set is non-empty before attempting to parse.
    if (maps.isNotEmpty) {
      return UserModel.fromMap(maps.first);
    }
    return null;
  }

  /// Retrieves a list of all active users.
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [UserModel]s representing
  ///   users whose `is_active` status is 1. Returns an empty list if none exist.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<UserModel>> getActiveUsers() async {
    final db = await _dbHelper.database;
    // Filter out users marked as inactive (soft-deleted).
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'is_active = ?',
      whereArgs: [1],
    );

    return List.generate(maps.length, (i) {
      return UserModel.fromMap(maps[i]);
    });
  }

  /// Updates an existing user in the database.
  ///
  /// [param] user The user model containing the updated details. Must have a valid `id`.
  ///
  /// Returns:
  ///   A [Future] completing with the number of rows affected.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<int> updateUser(UserModel user) async {
    final db = await _dbHelper.database;
    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  /// Authenticates a user by their ID and PIN.
  ///
  /// Used for the login workflow. Takes the raw PIN, hashes it, and verifies it against the DB.
  ///
  /// [param] userId The integer ID of the user attempting to log in.
  /// [param] pin The plain-text PIN entered by the user.
  ///
  /// Returns:
  ///   A [Future] completing with a [UserModel] if authentication is successful,
  ///   or `null` if the credentials are invalid or the user is inactive.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// NOTE: It specifically checks `is_active = 1` so that suspended or deleted users cannot log in.
  Future<UserModel?> authenticate(int userId, String pin) async {
    final db = await _dbHelper.database;
    // Hash the input pin to safely compare against the stored hash.
    final hashedPin = hashPin(pin);

    // Query for a matching active user with the given ID and hashed PIN.
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'id = ? AND pin_hash = ? AND is_active = 1',
      whereArgs: [userId, hashedPin],
    );

    if (maps.isNotEmpty) {
      return UserModel.fromMap(maps.first);
    }
    return null;
  }

  /// Gets the total number of users in the database.
  ///
  /// Can be used to check if the system needs initial setup (if count is 0).
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with an [int] representing the total user count (active and inactive).
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<int> getUsersCount() async {
    final db = await _dbHelper.database;
    // Using rawQuery to efficiently count rows without loading their data.
    final result = await db.rawQuery('SELECT COUNT(*) FROM users');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
