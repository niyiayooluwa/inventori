/// {@template auth_usecases}
/// A collection of use cases related to user authentication and account management.
///
/// Layer: **Domain** — Encapsulates the core business rules for user management.
///
/// Responsibilities:
///   - Handle the initial onboarding of the shop owner.
///   - Verify login credentials and update session metadata (last login time).
///   - Handle secure generation of recovery codes.
///   - Authorize PIN resets using recovery codes.
///
/// What it does NOT do:
///   - Does not store persistent login state/session tokens across app restarts.
///     (That is typically handled by a persistent session service).
///   - Does not manage the UI logic for switching between login and setup screens.
///
/// Dependencies:
///   - [UserRepository] — The abstract/concrete interface to fetch and save user data.
/// {@endtemplate}
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inventori/data/models/user_model.dart';
import 'package:inventori/data/repositories/user_repository.dart';
import 'package:inventori/core/constants/app_constants.dart';

class AuthUseCases {
  /// The repository responsible for user data operations.
  /// 
  /// Injected via the constructor to allow mocking during unit tests.
  final UserRepository userRepository;

  /// Creates a new [AuthUseCases] instance requiring a [userRepository].
  AuthUseCases({required this.userRepository});

  /// Generates a random 8-character alphanumeric recovery code.
  ///
  /// This is used internally when creating new accounts to give users a fallback
  /// if they forget their PIN.
  ///
  /// Returns: A plaintext 8-character string consisting of uppercase letters
  /// and digits.
  String _generateRecoveryCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rnd = Random();
    return String.fromCharCodes(Iterable.generate(
        8, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
  }

  /// Sets up the initial owner account for the application.
  ///
  /// This method is only meant to be called once, during the app's initial setup.
  /// It creates the owner user with the provided [name] and [pin]. It also generates 
  /// a recovery code, hashes both the PIN and the recovery code for security,
  /// and writes the user to the database.
  /// Finally, it marks the app as no longer on its "first launch" using [SharedPreferences].
  ///
  /// [param] name The display name of the owner.
  /// [param] pin The plaintext PIN entered by the user.
  ///
  /// Returns: The unhashed, plaintext recovery code so it can be presented to the 
  ///          owner once before being discarded from memory.
  Future<String> setupOwnerAccount(String name, String pin) async {
    final recoveryCode = _generateRecoveryCode();
    // Hash both the PIN and the recovery code before storage to prevent exposing
    // sensitive data in the event of a database dump.
    final hashedPin = userRepository.hashPin(pin);
    final hashedRecoveryCode = userRepository.hashPin(recoveryCode);

    final owner = UserModel(
      name: name,
      pinHash: hashedPin,
      role: AppConstants.roleOwner,
      recoveryCode: hashedRecoveryCode,
      createdAt: DateTime.now().toIso8601String(),
    );

    await userRepository.createUser(owner);

    // Mark that it's no longer the first launch so subsequent app starts bypass onboarding.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_first_launch', false);

    // Return the plain recovery code so it can be shown to the user once.
    return recoveryCode;
  }

  /// Authenticates a user with their [userId] and [pin].
  ///
  /// If the authentication is successful (the hashes match), the user's 
  /// `lastLoginAt` timestamp is updated in the database to reflect active usage.
  ///
  /// [param] userId The primary key ID of the user attempting to log in.
  /// [param] pin The plaintext PIN entered by the user.
  ///
  /// Returns: The authenticated [UserModel] with the updated login timestamp,
  ///          or `null` if the user is not found or the credentials do not match.
  Future<UserModel?> login(int userId, String pin) async {
    // Delegate the actual hash comparison to the repository.
    final user = await userRepository.authenticate(userId, pin);
    if (user != null) {
      // Update last login time so admins can monitor activity.
      final updatedUser = user.copyWith(lastLoginAt: DateTime.now().toIso8601String());
      await userRepository.updateUser(updatedUser);
      return updatedUser;
    }
    return null;
  }

  /// Adds a new attendant account.
  ///
  /// Creates a user with the `attendant` role using the given [name] and [pin].
  /// It follows the same hashing rules as the owner setup but does not manipulate
  /// the 'is_first_launch' flag.
  ///
  /// [param] name The display name of the attendant.
  /// [param] pin The plaintext PIN entered for the new attendant.
  ///
  /// Returns: The unhashed recovery code generated for the new attendant.
  Future<String> addAttendant(String name, String pin) async {
    final recoveryCode = _generateRecoveryCode();
    final hashedPin = userRepository.hashPin(pin);
    final hashedRecoveryCode = userRepository.hashPin(recoveryCode);

    final attendant = UserModel(
      name: name,
      pinHash: hashedPin,
      role: AppConstants.roleAttendant,
      recoveryCode: hashedRecoveryCode,
      createdAt: DateTime.now().toIso8601String(),
    );

    await userRepository.createUser(attendant);
    return recoveryCode;
  }

  /// Resets a user's PIN using their recovery code.
  ///
  /// Verifies the provided plaintext [recoveryCode] against the user's stored 
  /// recovery code hash. If they match, the user's PIN is overwritten with 
  /// the hash of the [newPin].
  ///
  /// [param] userId The ID of the user requesting a PIN reset.
  /// [param] recoveryCode The plaintext recovery code provided by the user.
  /// [param] newPin The new plaintext PIN the user wishes to use.
  ///
  /// Returns: `true` if the recovery code matches and the PIN is reset successfully; 
  ///          otherwise, `false`.
  Future<bool> resetPinWithRecoveryCode(int userId, String recoveryCode, String newPin) async {
    final user = await userRepository.getUserById(userId);
    if (user == null) return false;

    // We hash the incoming attempt to safely compare it against the stored hash.
    final hashedAttempt = userRepository.hashPin(recoveryCode);
    if (user.recoveryCode == hashedAttempt) {
      final newHashedPin = userRepository.hashPin(newPin);
      final updatedUser = user.copyWith(pinHash: newHashedPin);
      await userRepository.updateUser(updatedUser);
      return true;
    }
    return false;
  }
}
