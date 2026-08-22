import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

class AppErrorHandler {
  static String getUserFriendlyMessage(dynamic error) {
    if (error is AuthException) {
      switch (error.message.toLowerCase()) {
        case 'invalid login credentials':
          return 'The email or password you entered is incorrect.';
        case 'user already registered':
          return 'An account with this email already exists. Try logging in.';
        case 'email link is invalid or has expired':
          return 'The verification link is invalid or has expired. Please request a new one.';
        default:
          return error.message; // Supabase usually gives okay messages for auth
      }
    } else if (error is PostgrestException) {
      if (error.code == '23505') {
        return 'This record already exists (duplicate entry).';
      } else if (error.code == '23503') {
        return 'Referenced record not found. Please check your input.';
      } else if (error.code == '42501') {
        return 'You do not have permission to perform this action.';
      }
      return 'Database error: ${error.message}';
    } else if (error is SocketException) {
      return 'No internet connection. Please check your network and try again.';
    } else if (error is FormatException) {
      return 'Data format error. Please contact support.';
    }
    
    // Ultimate fallback
    return 'An unexpected error occurred. Please try again later.';
  }
}
