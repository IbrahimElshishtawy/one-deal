import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/features/auth/data/mappers/auth_error_mapper.dart';
import 'package:market_space/features/auth/domain/entities/auth_session.dart';
import 'package:market_space/features/auth/domain/usecases/auth_usecases.dart';
import 'package:market_space/features/auth/domain/validators/auth_validators.dart';
import 'package:market_space/features/auth/presentation/providers/auth_providers.dart';
import 'package:market_space/features/auth/application/state/auth_states.dart';

/// Handles Login phone validation, normalization, and OTP dispatch.
class LoginController extends AutoDisposeNotifier<LoginState> {
  @override
  LoginState build() {
    return const LoginState();
  }

  void updatePhone(String value) {
    state = state.copyWith(
      phone: value,
      clearPhoneError: true,
      clearSubmitError: true,
      clearErrorKind: true,
      clearDeliveryFailure: true,
    );
  }

  Future<PendingAuthContext?> submit({String? redirectTo}) async {
    if (state.isSubmitting) return null;

    final phoneErrorCode = EgyptianPhoneValidator.validateCode(state.phone);
    final phoneError = EgyptianPhoneValidator.validate(state.phone);
    if (phoneErrorCode != null) {
      state = state.copyWith(
        phoneError: phoneError,
        phoneErrorCode: phoneErrorCode,
        clearSubmitError: true,
        clearErrorKind: true,
        clearDeliveryFailure: true,
      );
      return null;
    }

    final normalizedPhone = EgyptianPhoneValidator.normalize(state.phone);
    if (normalizedPhone == null) {
      state = state.copyWith(
        phoneError: 'أدخل رقم موبايل مصري صحيح (مثال: 01012345678)',
        phoneErrorCode: PhoneValidationError.invalidEgyptianMobile,
      );
      return null;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearPhoneError: true,
      clearSubmitError: true,
      clearErrorKind: true,
      clearDeliveryFailure: true,
    );

    try {
      final sendOtp = SendOtpUseCase(ref.read(authRepositoryProvider));
      final dispatchResult = await sendOtp(normalizedPhone);
      final pending = PendingAuthContext(
        normalizedPhone: normalizedPhone,
        displayPhone: EgyptianPhoneValidator.formatForDisplay(normalizedPhone),
        flowMode: AuthFlowMode.login,
        cooldownSeconds: dispatchResult.cooldownSeconds,
        otpExpirySeconds: dispatchResult.otpExpirySeconds,
        deliveryChannel: dispatchResult.deliveryChannel,
        redirectTo: redirectTo,
        devOtp: dispatchResult.devOtp,
      );
      state = state.copyWith(isSubmitting: false, pendingContext: pending);
      return pending;
    } catch (error) {
      final feedback = AuthErrorMapper.map(error);
      state = state.copyWith(
        isSubmitting: false,
        submitError: feedback.message,
        errorKind: feedback.kind,
        deliveryFailurePhone: feedback.isDeliveryFailure
            ? EgyptianPhoneValidator.formatForDisplay(normalizedPhone)
            : null,
      );
      return null;
    }
  }

  void clearDeliveryFailure() {
    if (state.hasDeliveryFailure) {
      state = state.copyWith(clearDeliveryFailure: true, clearErrorKind: true);
    }
  }

  void consumePendingContext() {
    if (state.pendingContext != null) {
      state = state.copyWith(clearPendingContext: true);
    }
  }
}
