import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:gymora/features/auth/data/supabase_auth_repository.dart';
import 'package:gymora/features/auth/domain/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final cases = <Exception, AuthFailure>{
    AuthApiException('', statusCode: '403', code: 'otp_expired'):
        AuthFailure.invalidCode,
    AuthApiException('', statusCode: '429', code: 'over_email_send_rate_limit'):
        AuthFailure.tooManyRequests,
    AuthApiException('', statusCode: '400', code: 'email_address_invalid'):
        AuthFailure.invalidEmail,
    AuthApiException('', statusCode: '422', code: 'signup_disabled'):
        AuthFailure.notAllowed,
    AuthRetryableFetchException(): AuthFailure.offline,
    AuthRetryableFetchException(statusCode: '503'): AuthFailure.unknown,
    const GoogleSignInException(code: GoogleSignInExceptionCode.canceled):
        AuthFailure.canceled,
    const GoogleSignInException(
      code: GoogleSignInExceptionCode.clientConfigurationError,
    ): AuthFailure.unknown,
    Exception('other'): AuthFailure.unknown,
  };

  cases.forEach((error, failure) {
    test('$error is reported as ${failure.name}', () {
      expect(toAuthFailure(error), failure);
    });
  });
}
