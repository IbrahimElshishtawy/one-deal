import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/features/auth/domain/validators/auth_validators.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_password_field.dart';

void main() {
  group('Phase 4 Input Validation & Security', () {
    test('InternationalPhoneValidator normalizes Egyptian & E.164 numbers', () {
      expect(
        InternationalPhoneValidator.normalize('01012345678'),
        '+201012345678',
      );
      expect(
        InternationalPhoneValidator.normalize('٠١٠١٢٣٤٥٦٧٨'),
        '+201012345678',
      );
      expect(
        InternationalPhoneValidator.normalize('+966 50 123 4567'),
        '+966501234567',
      );
      expect(
        InternationalPhoneValidator.normalize('00971501234567'),
        '+971501234567',
      );
      expect(InternationalPhoneValidator.isValid('invalid'), isFalse);
      expect(InternationalPhoneValidator.isValid(''), isFalse);
    });

    test('EmailValidator enforces RFC max length (254) and whitespace trim', () {
      expect(EmailValidator.validateCode('  user@dealone.eg  '), isNull);
      expect(
        EmailValidator.validateCode(''),
        EmailValidationError.required,
      );
      final overLimit = '${'a' * 245}@dealone.eg';
      expect(overLimit.length, greaterThan(EmailValidator.maxLength));
      expect(
        EmailValidator.validateCode(overLimit),
        EmailValidationError.invalidFormat,
      );
    });

    test('PasswordValidator enforces min/max length, letter, and digit', () {
      expect(
        PasswordValidator.validateCode('   '),
        PasswordValidationError.required,
      );
      expect(
        PasswordValidator.validateCode('abc123'),
        PasswordValidationError.tooShort,
      );
      expect(
        PasswordValidator.validateCode('a1' * 70),
        PasswordValidationError.tooLong,
      );
      expect(
        PasswordValidator.validateCode('12345678'),
        PasswordValidationError.missingLetter,
      );
      expect(
        PasswordValidator.validateCode('abcdefgh'),
        PasswordValidationError.missingNumber,
      );
      expect(PasswordValidator.validateCode('DealOne2026!'), isNull);
    });

    test('FullNameValidator supports Arabic and English names safely', () {
      expect(FullNameValidator.validateCode('إبراهيم الششتاوي'), isNull);
      expect(FullNameValidator.validateCode('Ibrahim Elshishtawy'), isNull);
      expect(
        FullNameValidator.validateCode('123456'),
        FullNameValidationError.mustContainLetters,
      );
    });

    testWidgets('AuthPasswordField toggles password visibility cleanly', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Secret123');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuthPasswordField(
              controller: controller,
              label: 'Password',
              errorText: 'Too short',
            ),
          ),
        ),
      );

      final textFieldBefore = tester.widget<TextField>(find.byType(TextField));
      expect(textFieldBefore.obscureText, isTrue);
      expect(find.text('Too short'), findsOneWidget);

      await tester.tap(find.byType(IconButton));
      await tester.pump();

      final textFieldAfter = tester.widget<TextField>(find.byType(TextField));
      expect(textFieldAfter.obscureText, isFalse);
    });
  });
}
