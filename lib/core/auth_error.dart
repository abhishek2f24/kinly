import 'package:supabase_flutter/supabase_flutter.dart';

/// Translates an auth error into a short, friendly message safe to show to
/// end users — never a raw exception string (e.g.
/// "AuthApiException(message: email_not_confirmed, ...)").
String friendlyAuthErrorMessage(Object error) {
  if (error is AuthException) {
    final code = error.code;
    switch (code) {
      case 'email_not_confirmed':
        return "Please verify your email first — we sent you a confirmation "
            "link. Check your inbox, then come back and sign in.";
      case 'invalid_credentials':
        return "That email or password doesn't match an account. Double-check "
            "and try again, or create a new account.";
      case 'user_already_exists':
      case 'user_already_registered':
        return 'An account with this email already exists. Try signing in instead.';
      case 'weak_password':
        return 'Please choose a stronger password (at least 6 characters).';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'signup_disabled':
        return 'New sign-ups are temporarily unavailable. Please try again later.';
    }
    // Fall back to matching on message text for older/uncoded exceptions.
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return "That email or password doesn't match an account. Double-check "
          "and try again, or create a new account.";
    }
    if (message.contains('email not confirmed')) {
      return "Please verify your email first — we sent you a confirmation "
          "link. Check your inbox, then come back and sign in.";
    }
    if (message.contains('already registered') ||
        message.contains('already exists')) {
      return 'An account with this email already exists. Try signing in instead.';
    }
  }
  return "Something went wrong. Please try again in a moment.";
}
