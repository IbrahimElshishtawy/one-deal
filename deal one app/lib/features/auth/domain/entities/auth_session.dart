/// Represents whether an OTP verification session originated from Sign Up or Login.
enum AuthFlowMode { signUp, login }

/// External social providers shown in the UI.
enum SocialAuthProviderType { google, apple }

/// Legal document screens accessible from Sign Up.
enum LegalDocumentType { termsOfService, privacyPolicy }

/// Authenticated user domain entity.
class AuthUser {
  final String id;
  final String phone;
  final String fullName;
  final String? email;
  final String? avatarUrl;
  final bool isPhoneVerified;
  final bool isEmailVerified;
  final String? preferredLanguage;
  final String? role;
  final List<String> roles;
  final String? sellerStatus;
  final bool? canSell;

  const AuthUser({
    required this.id,
    required this.phone,
    required this.fullName,
    this.email,
    this.avatarUrl,
    required this.isPhoneVerified,
    this.isEmailVerified = false,
    this.preferredLanguage,
    this.role,
    this.roles = const [],
    this.sellerStatus,
    this.canSell,
  });

  bool get isApprovedSeller =>
      canSell == true ||
      sellerStatus?.toUpperCase() == 'APPROVED' ||
      roles.contains('SELLER');

  AuthUser copyWith({
    String? id,
    String? phone,
    String? fullName,
    String? email,
    String? avatarUrl,
    bool? isPhoneVerified,
    bool? isEmailVerified,
    String? preferredLanguage,
    String? role,
    List<String>? roles,
    String? sellerStatus,
    bool? canSell,
  }) {
    return AuthUser(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      role: role ?? this.role,
      roles: roles ?? this.roles,
      sellerStatus: sellerStatus ?? this.sellerStatus,
      canSell: canSell ?? this.canSell,
    );
  }
}

/// Active workspace/account summary returned alongside authentication.
class ActiveAccountSummary {
  final String id;
  final String accountType;
  final String displayName;
  final String verificationStatus;
  final String role;

  const ActiveAccountSummary({
    required this.id,
    required this.accountType,
    required this.displayName,
    required this.verificationStatus,
    required this.role,
  });
}

/// Authenticated session including JWT pair, user, and optional active account.
class AuthSession {
  final String accessToken;
  final String refreshToken;
  final AuthUser user;
  final ActiveAccountSummary? activeAccount;
  final int? expiresIn;
  final String? sessionId;

  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    this.activeAccount,
    this.expiresIn,
    this.sessionId,
  });

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    AuthUser? user,
    ActiveAccountSummary? activeAccount,
    int? expiresIn,
    String? sessionId,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      user: user ?? this.user,
      activeAccount: activeAccount ?? this.activeAccount,
      expiresIn: expiresIn ?? this.expiresIn,
      sessionId: sessionId ?? this.sessionId,
    );
  }
}

/// Backend response metadata for `POST /auth/otp/send` and `POST /auth/otp/resend`.
class OtpDispatchResult {
  final bool success;
  final String message;
  final int cooldownSeconds;
  final int otpExpirySeconds;
  final String? deliveryChannel;
  final bool? whatsappAvailable;
  final String? errorCode;
  final String? devOtp;

  const OtpDispatchResult({
    this.success = true,
    this.message = 'تم إرسال رمز التحقق بنجاح',
    this.cooldownSeconds = 60,
    this.otpExpirySeconds = 300,
    this.deliveryChannel,
    this.whatsappAvailable,
    this.errorCode,
    this.devOtp,
  });
}

/// Carries flow context when navigating into the OTP Verification screen.
class PendingAuthContext {
  final String normalizedPhone;
  final String displayPhone;
  final String? pendingFullName;
  final String? pendingEmail;
  final AuthFlowMode flowMode;
  final int cooldownSeconds;
  final int otpExpirySeconds;
  final String? deliveryChannel;
  final String? redirectTo;
  final String? devOtp;

  const PendingAuthContext({
    required this.normalizedPhone,
    required this.displayPhone,
    this.pendingFullName,
    this.pendingEmail,
    required this.flowMode,
    this.cooldownSeconds = 60,
    this.otpExpirySeconds = 300,
    this.deliveryChannel,
    this.redirectTo,
    this.devOtp,
  });

  PendingAuthContext copyWith({
    String? normalizedPhone,
    String? displayPhone,
    String? pendingFullName,
    String? pendingEmail,
    AuthFlowMode? flowMode,
    int? cooldownSeconds,
    int? otpExpirySeconds,
    String? deliveryChannel,
    String? redirectTo,
    String? devOtp,
  }) {
    return PendingAuthContext(
      normalizedPhone: normalizedPhone ?? this.normalizedPhone,
      displayPhone: displayPhone ?? this.displayPhone,
      pendingFullName: pendingFullName ?? this.pendingFullName,
      pendingEmail: pendingEmail ?? this.pendingEmail,
      flowMode: flowMode ?? this.flowMode,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      otpExpirySeconds: otpExpirySeconds ?? this.otpExpirySeconds,
      deliveryChannel: deliveryChannel ?? this.deliveryChannel,
      redirectTo: redirectTo ?? this.redirectTo,
      devOtp: devOtp ?? this.devOtp,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PendingAuthContext &&
        other.normalizedPhone == normalizedPhone &&
        other.displayPhone == displayPhone &&
        other.pendingFullName == pendingFullName &&
        other.pendingEmail == pendingEmail &&
        other.flowMode == flowMode &&
        other.cooldownSeconds == cooldownSeconds &&
        other.otpExpirySeconds == otpExpirySeconds &&
        other.deliveryChannel == deliveryChannel &&
        other.redirectTo == redirectTo &&
        other.devOtp == devOtp;
  }

  @override
  int get hashCode => Object.hash(
    normalizedPhone,
    displayPhone,
    pendingFullName,
    pendingEmail,
    flowMode,
    cooldownSeconds,
    otpExpirySeconds,
    deliveryChannel,
    redirectTo,
    devOtp,
  );
}
