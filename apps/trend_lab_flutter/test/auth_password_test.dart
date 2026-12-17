import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:trend_lab/app_theme.dart';
import 'package:trend_lab/auth_gate.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  testWidgets('validates minimum length, byte limit, and confirmation match', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      wrap(
        PasswordChangeForm(
          email: 'owner@example.com',
          onSubmit: (_, _) async => calls++,
          onSuccess: () {},
          onCancel: () {},
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, '새 비밀번호'),
      'short1',
    );
    await tester.enterText(
      find.widgetWithText(TextField, '새 비밀번호 확인'),
      'short1',
    );
    await tester.tap(find.text('비밀번호 저장'));
    await tester.pump();
    expect(find.text('새 비밀번호는 8자 이상 입력하세요.'), findsOneWidget);
    expect(calls, 0);

    await tester.enterText(
      find.widgetWithText(TextField, '새 비밀번호'),
      'password123',
    );
    await tester.enterText(
      find.widgetWithText(TextField, '새 비밀번호 확인'),
      'different123',
    );
    await tester.tap(find.text('비밀번호 저장'));
    await tester.pump();
    expect(find.text('새 비밀번호가 서로 다릅니다.'), findsOneWidget);
    expect(calls, 0);

    final tooLong = 'a' * 73;
    await tester.enterText(find.widgetWithText(TextField, '새 비밀번호'), tooLong);
    await tester.enterText(
      find.widgetWithText(TextField, '새 비밀번호 확인'),
      tooLong,
    );
    await tester.tap(find.text('비밀번호 저장'));
    await tester.pump();
    expect(find.text('비밀번호는 72바이트 이하로 입력하세요.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('updates password directly when reauthentication is not needed', (
    tester,
  ) async {
    String? submittedPassword;
    String? submittedNonce = 'sentinel';
    var succeeded = false;
    await tester.pumpWidget(
      wrap(
        PasswordChangeForm(
          email: 'owner@example.com',
          onSubmit: (pw, nonce) async {
            submittedPassword = pw;
            submittedNonce = nonce;
          },
          onReauthenticate: () async => fail('should not reauthenticate'),
          onSuccess: () => succeeded = true,
          onCancel: () {},
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, '새 비밀번호'),
      'new-pass-2026',
    );
    await tester.enterText(
      find.widgetWithText(TextField, '새 비밀번호 확인'),
      'new-pass-2026',
    );
    await tester.tap(find.text('비밀번호 저장'));
    await tester.pumpAndSettle();
    expect(submittedPassword, 'new-pass-2026');
    expect(submittedNonce, isNull);
    expect(succeeded, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'requests email nonce on reauthentication_needed and retries cleanly on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var reauthCalls = 0;
      String? lastNonce;
      var attempts = 0;
      bool? dialogResult;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  dialogResult = await showDialog<bool>(
                    context: context,
                    builder: (_) => PasswordChangeDialog(
                      email: 'owner@example.com',
                      onReauthenticate: () async => reauthCalls++,
                      onSubmit: (pw, nonce) async {
                        attempts++;
                        lastNonce = nonce;
                        if (attempts == 1) {
                          throw const AuthException(
                            'Password update requires reauthentication',
                            code: 'reauthentication_needed',
                          );
                        }
                        if (nonce != '654321') {
                          throw const AuthException(
                            'Invalid nonce',
                            code: 'reauthentication_not_valid',
                          );
                        }
                      },
                    ),
                  );
                },
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, '새 비밀번호'),
        'safe-pass-99',
      );
      await tester.enterText(
        find.widgetWithText(TextField, '새 비밀번호 확인'),
        'safe-pass-99',
      );
      await tester.ensureVisible(find.text('비밀번호 저장'));
      await tester.tap(find.text('비밀번호 저장'));
      await tester.pumpAndSettle();

      expect(reauthCalls, 1);
      expect(find.widgetWithText(TextField, '이메일 인증코드'), findsOneWidget);
      expect(find.textContaining('owner@example.com'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Wrong nonce stays open and shows an actionable message.
      await tester.enterText(
        find.widgetWithText(TextField, '이메일 인증코드'),
        '000000',
      );
      await tester.ensureVisible(find.text('비밀번호 저장'));
      await tester.tap(find.text('비밀번호 저장'));
      await tester.pumpAndSettle();
      expect(find.textContaining('인증코드가 올바르지 않거나 만료되었습니다'), findsOneWidget);
      expect(dialogResult, isNull);

      // Correct nonce succeeds and closes dialog with true.
      await tester.enterText(
        find.widgetWithText(TextField, '이메일 인증코드'),
        '654321',
      );
      await tester.ensureVisible(find.text('비밀번호 저장'));
      await tester.tap(find.text('비밀번호 저장'));
      await tester.pumpAndSettle();
      expect(lastNonce, '654321');
      expect(dialogResult, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('recovery mode renders distinct title and cancel label', (
    tester,
  ) async {
    var cancelled = false;
    await tester.pumpWidget(
      wrap(
        PasswordChangeForm(
          recovery: true,
          onSubmit: (_, _) async {},
          onSuccess: () {},
          onCancel: () => cancelled = true,
        ),
      ),
    );
    expect(find.text('새 비밀번호 설정'), findsOneWidget);
    await tester.tap(find.text('나중에 변경'));
    expect(cancelled, isTrue);
  });

  test('maps same_password and reauthentication helpers accurately', () {
    const reauth = AuthException('reauth needed', code: 'reauthentication_needed');
    const invalid = AuthException('bad', code: 'reauthentication_not_valid');
    const same = AuthException('same', code: 'same_password');
    expect(needsPasswordReauthentication(reauth), isTrue);
    expect(needsPasswordReauthentication(invalid), isFalse);
    expect(mapPasswordUpdateError(same), '이전과 다른 새 비밀번호를 입력하세요.');
  });
}
