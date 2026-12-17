import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api.dart';
import 'app_theme.dart';

class AuthGate extends StatefulWidget {
  final Widget Function(TradingApi? api) child;
  const AuthGate({super.key, required this.child});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final server = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  bool loading = true,
      busy = false,
      local = false,
      allowed = false,
      resetMode = false,
      recovering = false;
  String? error, notice;
  SupabaseClient? client;
  StreamSubscription<AuthState>? subscription;
  int sequence = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    subscription?.cancel();
    server.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (server.text.isEmpty) {
        server.text =
            prefs.getString('api_url') ??
            (kIsWeb
                ? Uri.base.origin
                : const String.fromEnvironment(
                    'API_BASE_URL',
                    defaultValue: 'http://10.0.2.2:8787',
                  ));
      }
      final uri = Uri.tryParse(server.text.trim());
      if (uri == null ||
          !['https', 'http'].contains(uri.scheme) ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.query.isNotEmpty ||
          uri.fragment.isNotEmpty) {
        throw Exception('서버 주소를 확인하세요.');
      }
      final response = await http
          .get(
            Uri.parse(
              '${server.text.trim().replaceAll(RegExp(r'/+$'), '')}/api/config',
            ),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('서버 연결 설정을 확인하세요.');
      final config = jsonDecode(response.body) as Map<String, dynamic>;
      if (config['mode'] == 'local') {
        if (!mounted) return;
        setState(() => local = true);
        return;
      }
      if (config['mode'] != 'supabase') throw Exception('로그인 설정을 확인하세요.');
      if (client == null) {
        final initialRecovery =
            kIsWeb &&
            (Uri.base.fragment.contains('type=recovery') ||
                Uri.base.queryParameters['type'] == 'recovery');
        await Supabase.initialize(
          url: config['url'] as String,
          publishableKey: config['publishableKey'] as String,
        );
        client = Supabase.instance.client;
        if (initialRecovery && mounted) {
          setState(() => recovering = true);
        }
        subscription = client!.auth.onAuthStateChange.listen((data) {
          if (mounted && data.event == AuthChangeEvent.passwordRecovery) {
            setState(() {
              recovering = true;
              resetMode = false;
              error = null;
              notice = null;
            });
          } else if (mounted && data.event == AuthChangeEvent.signedOut) {
            setState(() {
              recovering = false;
              allowed = false;
            });
          }
          authorize();
        });
      }
      await prefs.setString(
        'api_url',
        server.text.trim().replaceAll(RegExp(r'/+$'), ''),
      );
      await authorize();
    } catch (e) {
      if (mounted) {
        setState(() => error = '서버 또는 로그인 설정을 연결하지 못했습니다. 주소와 네트워크를 확인하세요.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> authorize() async {
    final id = ++sequence;
    final session = client?.auth.currentSession;
    if (session == null) {
      if (mounted) setState(() => allowed = false);
      return;
    }
    try {
      final value = await client!.rpc('is_app_owner');
      if (mounted && id == sequence) {
        setState(() {
          allowed = value == true;
          error = allowed ? null : '이 앱에 허용된 본인 계정이 아닙니다.';
        });
      }
    } catch (e) {
      if (mounted && id == sequence) {
        setState(() {
          allowed = false;
          error = '계정 접근 권한을 확인하지 못했습니다. 다시 로그인해주세요.';
        });
      }
    }
  }

  Future<void> login() async {
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await client!.auth.signInWithPassword(
        email: email.text.trim(),
        password: password.text,
      );
      password.clear();
      await authorize();
    } on AuthException {
      if (mounted) {
        setState(() => error = '이메일과 비밀번호를 확인하세요. 본인에게 허용된 계정만 로그인할 수 있습니다.');
      }
    } catch (e) {
      if (mounted) setState(() => error = '로그인 연결에 실패했습니다. 다시 시도해주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sendResetEmail() async {
    final address = email.text.trim();
    if (address.isEmpty || !address.contains('@') || !address.contains('.')) {
      setState(() {
        error = '올바른 이메일 주소를 입력하세요.';
        notice = null;
      });
      return;
    }
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await client!.auth.resetPasswordForEmail(
        address,
        redirectTo: kIsWeb ? Uri.base.origin : null,
      );
      if (mounted) {
        setState(() => notice = '등록된 이메일이라면 비밀번호 재설정 링크를 보냈습니다. 메일함을 확인하세요.');
      }
    } on AuthException catch (e) {
      if (mounted) {
        final lower = '${e.code ?? ''} ${e.message}'.toLowerCase();
        if (lower.contains('rate') || lower.contains('security purposes')) {
          setState(() => error = '잠시 후 다시 시도하세요. (이메일 발송 횟수 제한)');
        } else {
          setState(
            () => notice = '등록된 이메일이라면 비밀번호 재설정 링크를 보냈습니다. 메일함을 확인하세요.',
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = '재설정 링크를 보내지 못했습니다. 네트워크를 확인한 뒤 다시 시도하세요.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> updatePassword(String nextPassword, String? nonce) async {
    await client!.auth.updateUser(
      UserAttributes(
        password: nextPassword,
        nonce: nonce == null || nonce.isEmpty ? null : nonce,
      ),
    );
  }

  Future<void> openChangePassword() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => PasswordChangeDialog(
        email: client?.auth.currentUser?.email,
        onSubmit: updatePassword,
        onReauthenticate: () => client!.auth.reauthenticate(),
      ),
    );
    if (changed == true && mounted) {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('비밀번호를 변경했습니다. 다른 기기에서는 새 비밀번호로 로그인하세요.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (local) return widget.child(null);
    if (allowed && client?.auth.currentSession != null) {
      if (recovering) {
        return Scaffold(
          backgroundColor: bgCanvas,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: bgSurface,
                      border: Border.all(color: borderHairline),
                      borderRadius: BorderRadius.circular(rDialog),
                    ),
                    child: PasswordChangeForm(
                      email: client?.auth.currentUser?.email,
                      recovery: true,
                      onSubmit: updatePassword,
                      onReauthenticate: () => client!.auth.reauthenticate(),
                      onSuccess: () {
                        if (!mounted) return;
                        setState(() => recovering = false);
                        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                          const SnackBar(
                            content: Text('새 비밀번호를 저장했습니다.'),
                          ),
                        );
                      },
                      onCancel: () => setState(() => recovering = false),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      final stripActionStyle = TextButton.styleFrom(
        foregroundColor: textSecondary,
        minimumSize: const Size(0, 28),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      );
      return Column(
        children: [
          Material(
            color: bgDeepest,
            child: Container(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: borderHairline)),
              ),
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 36,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: semanticPos,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            '개인 계정 연결됨',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: textMuted),
                          ),
                        ),
                        TextButton(
                          onPressed: openChangePassword,
                          style: stripActionStyle,
                          child: const Text('비밀번호 변경'),
                        ),
                        const SizedBox(width: 4),
                        TextButton(
                          onPressed: () async {
                            await client!.auth.signOut();
                          },
                          style: stripActionStyle,
                          child: const Text('로그아웃'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: widget.child(
              TradingApi(
                server.text.trim().replaceAll(RegExp(r'/+$'), ''),
                '',
                tokenProvider: () =>
                    client!.auth.currentSession?.accessToken ?? '',
              ),
            ),
          ),
        ],
      );
    }
    final submit = SizedBox(
      height: 44,
      width: double.infinity,
      child: client == null
          ? FilledButton(
              onPressed: loading ? null : load,
              child: const Text('서버 연결'),
            )
          : resetMode
          ? FilledButton(
              onPressed: busy ? null : sendResetEmail,
              child: Text(busy ? '전송 중…' : '재설정 링크 보내기'),
            )
          : FilledButton(
              onPressed: busy ? null : login,
              child: Text(busy ? '로그인 중…' : '로그인'),
            ),
    );
    return Scaffold(
      backgroundColor: bgCanvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: bgSurface,
                  border: Border.all(color: borderHairline),
                  borderRadius: BorderRadius.circular(rDialog),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(rCard),
                        child: Image.asset(
                          'assets/branding/tm-icon.png',
                          width: 48,
                          height: 48,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Trading Master',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      resetMode
                          ? '가입한 이메일을 입력하면 비밀번호 재설정 링크를 보내드립니다.'
                          : '본인 계정으로 로그인하면 폰과 PC에서 같은 거래기록을 사용할 수 있습니다.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (loading)
                      const LinearProgressIndicator()
                    else if (client == null) ...[
                      TextField(
                        controller: server,
                        decoration: const InputDecoration(
                          labelText: '앱 서버 주소',
                        ),
                      ),
                      const SizedBox(height: 20),
                      submit,
                    ] else if (resetMode) ...[
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(
                          labelText: '본인 이메일',
                        ),
                        onSubmitted: (_) {
                          if (!busy) sendResetEmail();
                        },
                      ),
                      const SizedBox(height: 20),
                      submit,
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  resetMode = false;
                                  error = null;
                                  notice = null;
                                }),
                          child: const Text('로그인으로 돌아가기'),
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(
                          labelText: '본인 이메일',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: password,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        decoration: const InputDecoration(labelText: '비밀번호'),
                        onSubmitted: (_) {
                          if (!busy) login();
                        },
                      ),
                      const SizedBox(height: 20),
                      submit,
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  resetMode = true;
                                  error = null;
                                  notice = null;
                                }),
                          style: TextButton.styleFrom(
                            foregroundColor: textMuted,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: const Text('비밀번호 재설정'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '개인용 앱으로 회원가입은 제공하지 않습니다.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: textMuted),
                      ),
                    ],
                    if (notice != null)
                      _AuthBanner(message: notice!, color: semanticPos),
                    if (error != null)
                      _AuthBanner(message: error!, color: semanticNeg),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthBanner extends StatelessWidget {
  final String message;
  final Color color;
  const _AuthBanner({required this.message, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      border: Border.all(color: color.withValues(alpha: .3)),
      borderRadius: BorderRadius.circular(rControl),
    ),
    child: Text(
      message,
      style: TextStyle(color: color, fontSize: 13, height: 1.5),
    ),
  );
}

bool needsPasswordReauthentication(Object error) {
  if (error is! AuthException) return false;
  final code = (error.code ?? '').toLowerCase();
  final msg = error.message.toLowerCase();
  return code == 'reauthentication_needed' ||
      (msg.contains('reauth') &&
          code != 'reauthentication_not_valid' &&
          !msg.contains('not valid') &&
          !msg.contains('expired') &&
          !msg.contains('invalid'));
}

String mapPasswordUpdateError(Object error) {
  if (error is AuthException) {
    final code = (error.code ?? '').toLowerCase();
    final msg = error.message.toLowerCase();
    if (code == 'reauthentication_not_valid' ||
        msg.contains('nonce') ||
        (msg.contains('reauth') &&
            (msg.contains('invalid') ||
                msg.contains('expired') ||
                msg.contains('not valid')))) {
      return '인증코드가 올바르지 않거나 만료되었습니다. 코드를 다시 받아 입력하세요.';
    }
    if (code == 'same_password' ||
        msg.contains('same password') ||
        msg.contains('different from the old password')) {
      return '이전과 다른 새 비밀번호를 입력하세요.';
    }
    if (code == 'weak_password' || msg.contains('weak')) {
      return '조금 더 안전한 비밀번호를 입력하세요. (영문·숫자 조합 권장)';
    }
    if (code == 'reauthentication_needed') {
      return '이메일 인증코드를 다시 받아 입력하세요.';
    }
    if (code == 'over_email_send_rate_limit' ||
        msg.contains('rate limit') ||
        msg.contains('security purposes')) {
      return '잠시 후 다시 시도하세요. (이메일 발송 횟수 제한)';
    }
  }
  return '비밀번호를 변경하지 못했습니다. 잠시 후 다시 시도하세요.';
}

class PasswordChangeDialog extends StatelessWidget {
  final String? email;
  final Future<void> Function(String password, String? nonce) onSubmit;
  final Future<void> Function()? onReauthenticate;
  const PasswordChangeDialog({
    super.key,
    this.email,
    required this.onSubmit,
    this.onReauthenticate,
  });

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PasswordChangeForm(
          email: email,
          onSubmit: onSubmit,
          onReauthenticate: onReauthenticate,
          onSuccess: () => Navigator.of(context).pop(true),
          onCancel: () => Navigator.of(context).pop(false),
        ),
      ),
    ),
  );
}

class PasswordChangeForm extends StatefulWidget {
  final String? email;
  final bool recovery;
  final Future<void> Function(String password, String? nonce) onSubmit;
  final Future<void> Function()? onReauthenticate;
  final VoidCallback onSuccess;
  final VoidCallback onCancel;
  const PasswordChangeForm({
    super.key,
    this.email,
    this.recovery = false,
    required this.onSubmit,
    this.onReauthenticate,
    required this.onSuccess,
    required this.onCancel,
  });

  @override
  State<PasswordChangeForm> createState() => _PasswordChangeFormState();
}

class _PasswordChangeFormState extends State<PasswordChangeForm> {
  final next = TextEditingController(),
      confirm = TextEditingController(),
      nonce = TextEditingController();
  bool obscure = true, busy = false, sendingCode = false, needsNonce = false;
  String? error, notice;

  @override
  void dispose() {
    next.clear();
    confirm.clear();
    nonce.clear();
    next.dispose();
    confirm.dispose();
    nonce.dispose();
    super.dispose();
  }

  Future<void> requestCode() async {
    final send = widget.onReauthenticate;
    if (send == null || sendingCode) return;
    setState(() {
      sendingCode = true;
      error = null;
      notice = null;
    });
    try {
      await send();
      if (mounted) {
        final target = widget.email?.isNotEmpty == true
            ? '${widget.email} 메일로'
            : '등록된 이메일로';
        setState(() => notice = '$target 인증코드를 보냈습니다. 코드를 입력한 뒤 다시 저장하세요.');
      }
    } catch (e) {
      if (mounted) setState(() => error = mapPasswordUpdateError(e));
    } finally {
      if (mounted) setState(() => sendingCode = false);
    }
  }

  Future<void> submit() async {
    final value = next.text;
    if (value.length < 8) {
      setState(() {
        error = '새 비밀번호는 8자 이상 입력하세요.';
        notice = null;
      });
      return;
    }
    if (utf8.encode(value).length > 72) {
      setState(() {
        error = '비밀번호는 72바이트 이하로 입력하세요.';
        notice = null;
      });
      return;
    }
    if (value != confirm.text) {
      setState(() {
        error = '새 비밀번호가 서로 다릅니다.';
        notice = null;
      });
      return;
    }
    final code = nonce.text.trim();
    if (needsNonce && code.isEmpty) {
      setState(() {
        error = '이메일로 받은 인증코드를 입력하세요.';
        notice = null;
      });
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    var triggerCode = false;
    try {
      await widget.onSubmit(value, needsNonce ? code : null);
      if (mounted) {
        next.clear();
        confirm.clear();
        nonce.clear();
        widget.onSuccess();
      }
    } catch (e) {
      if (mounted) {
        if (!needsNonce &&
            widget.onReauthenticate != null &&
            needsPasswordReauthentication(e)) {
          setState(() {
            needsNonce = true;
            error = null;
            notice = '보안 확인을 위해 이메일 인증코드가 필요합니다. 코드를 발송합니다.';
          });
          triggerCode = true;
        } else {
          setState(() {
            error = mapPasswordUpdateError(e);
            notice = null;
          });
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (triggerCode && mounted) {
      await requestCode();
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibility = IconButton(
      tooltip: obscure ? '비밀번호 표시' : '비밀번호 숨기기',
      onPressed: () => setState(() => obscure = !obscure),
      icon: Icon(
        obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        size: 18,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.recovery ? '새 비밀번호 설정' : '비밀번호 변경',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.recovery
              ? '앞으로 로그인에 사용할 새 비밀번호를 입력하세요. (8자 이상)'
              : '로그인된 상태에서 기존 비밀번호 없이 변경할 수 있습니다. 필요 시 이메일 인증코드를 요청합니다.',
          style: const TextStyle(
            fontSize: 13,
            color: textSecondary,
            height: 1.5,
          ),
        ),
        if (widget.email?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          Text(
            widget.email!,
            style: const TextStyle(fontSize: 12, color: textMuted),
          ),
        ],
        const SizedBox(height: 20),
        TextField(
          controller: next,
          obscureText: obscure,
          autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(
            labelText: '새 비밀번호',
            helperText: '8자 이상',
            suffixIcon: visibility,
          ),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: confirm,
          obscureText: obscure,
          autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(
            labelText: '새 비밀번호 확인',
            suffixIcon: visibility,
          ),
          onSubmitted: (_) {
            if (!busy && !needsNonce) submit();
          },
        ),
        if (needsNonce) ...[
          const SizedBox(height: 16),
          TextField(
            controller: nonce,
            keyboardType: TextInputType.number,
            autocorrect: false,
            enableSuggestions: false,
            style: numStyle(size: 14),
            decoration: const InputDecoration(
              labelText: '이메일 인증코드',
              hintText: '6자리 코드 입력',
            ),
            onSubmitted: (_) {
              if (!busy) submit();
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy || sendingCode ? null : requestCode,
              child: Text(sendingCode ? '코드 전송 중…' : '인증코드 다시 보내기'),
            ),
          ),
        ],
        if (notice != null) _AuthBanner(message: notice!, color: semanticPos),
        if (error != null) _AuthBanner(message: error!, color: semanticNeg),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: busy ? null : widget.onCancel,
              child: Text(widget.recovery ? '나중에 변경' : '취소'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(busy ? '저장 중…' : '비밀번호 저장'),
            ),
          ],
        ),
      ],
    );
  }
}
