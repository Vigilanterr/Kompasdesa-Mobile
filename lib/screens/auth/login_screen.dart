import 'package:clerk_auth/clerk_auth.dart' as clerk_auth;
import 'package:clerk_flutter/clerk_flutter.dart' as clerk;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/api.dart';
import '../shared/main_shell.dart';
import 'google_role_selection_screen.dart';
import 'register_screen.dart';

const String kGoogleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  bool _googleLoading = false;
  String? _error;

  bool _googleInitialized = false;

  Future<String> _clerkJwt(clerk.ClerkAuthState authState) async {
    final token = await authState.sessionToken();
    return token.jwt;
  }

  Future<void> _continueWithGoogle() async {
    if (_loading || _googleLoading) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      if (kGoogleServerClientId.isEmpty) {
        throw Exception(l10n.google_notConfigured);
      }
      const clerkKey = String.fromEnvironment('CLERK_PUBLISHABLE_KEY');
      if (clerkKey.isEmpty) {
        throw Exception(l10n.google_notConfigured);
      }
      final authState = clerk.ClerkAuth.of(context);

      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: kGoogleServerClientId,
        );
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['openid', 'email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception(l10n.google_tokenMissing);
      }

      try {
        await authState.idTokenSignIn(
          provider: clerk_auth.IdTokenProvider.google,
          token: idToken,
        );
      } catch (_) {
        // If Clerk requires extra sign-up fields, try to complete with Google profile.
        final su = authState.client.signUp;
        if (su != null && su.status == clerk_auth.Status.missingRequirements) {
          await authState.attemptSignUp(
            strategy: clerk_auth.Strategy.oauthTokenGoogle,
            token: idToken,
            firstName: account.displayName?.split(' ').first,
            lastName: (account.displayName?.split(' ').length ?? 0) > 1
                ? account.displayName!.split(' ').sublist(1).join(' ')
                : null,
          );
        } else {
          rethrow;
        }
      }
      if (!authState.isSignedIn) {
        throw Exception(l10n.google_noSession);
      }

      final clerkJwt = await _clerkJwt(authState);
      final result = await Api.exchangeClerkSession(clerkJwt);

      if (result['requiresRoleSelection'] == true) {
        final profile = result['profile'] is Map
            ? Map<String, dynamic>.from(result['profile'] as Map)
            : <String, dynamic>{};
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GoogleRoleSelectionScreen(
              clerkToken: clerkJwt,
              initialName: profile['nama']?.toString(),
              email: profile['email']?.toString(),
            ),
          ),
        );
        return;
      }

      final token = result['token']?.toString();
      final user = result['user'];
      if (token == null || token.isEmpty || user is! Map) {
        throw Exception(l10n.auth_invalidResponse);
      }
      final accountData = Map<String, dynamic>.from(user);
      final role = accountData['role']?.toString();
      if (role != 'petani' && role != 'pembeli') {
        throw Exception(l10n.auth_roleUnknown);
      }
      await Api.saveSession(token, accountData);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } on GoogleSignInException catch (e) {
      if (!mounted) return;
      if (e.code == GoogleSignInExceptionCode.canceled) {
        setState(() => _error = l10n.google_cancelled);
      } else {
        setState(() => _error = e.description ?? l10n.google_clerkError);
      }
    } catch (e) {
      if (mounted) setState(() => _error = pesanError(e));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Api.login(_email.text.trim(), _password.text);

      final token = result['token'] ?? result['accessToken'];
      final user = result['user'];

      if (token == null || token.toString().isEmpty || user is! Map) {
        throw Exception(l10n.auth_invalidResponse);
      }
      final account = Map<String, dynamic>.from(user);
      final role = account['role']?.toString();
      if (role != 'petani' && role != 'pembeli') {
        throw Exception(l10n.auth_roleUnknown);
      }

      await Api.saveSession(token.toString(), account);

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) setState(() => _error = pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BrandHeader(),
                    const SizedBox(height: 42),
                    Text(
                      l10n.auth_welcomeBack,
                      style: TextStyle(
                        fontSize: 27,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      l10n.auth_loginSubtitle,
                      style: TextStyle(
                        color: Color(0xFF718078),
                        height: 1.5,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 30),
                    _FieldLabel(l10n.auth_email),
                    const SizedBox(height: 9),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: l10n.auth_emailHint,
                        icon: Icons.email_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.auth_emailRequired;
                        }
                        if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                            .hasMatch(value.trim())) {
                          return l10n.auth_emailInvalid;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    _FieldLabel(l10n.auth_password),
                    const SizedBox(height: 9),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _login(),
                      decoration:
                          _inputDecoration(
                            hint: l10n.auth_passwordHint,
                            icon: Icons.lock_outline,
                          ).copyWith(
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return l10n.auth_passwordRequired;
                        }
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF2F0),
                          borderRadius: AppTheme.radius,
                          border: Border.all(color: const Color(0xFFF3C7C0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 18,
                              color: Color(0xFFC0392B),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFC0392B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: (_loading || _googleLoading) ? null : _login,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                l10n.auth_login,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(color: Color(0xFFD8E0DA)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            l10n.auth_orContinue,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Divider(color: Color(0xFFD8E0DA)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton(
                        onPressed: (_loading || _googleLoading)
                            ? null
                            : _continueWithGoogle,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFD8E0DA)),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _googleLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.primary,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: const Text(
                                      'G',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF4285F4),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    l10n.auth_continueWithGoogle,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.darkGreen,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l10n.auth_noAccount,
                          style: TextStyle(color: Color(0xFF718078)),
                        ),
                        TextButton(
                          onPressed: (_loading || _googleLoading)
                              ? null
                              : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const RegisterScreen(),
                                  ),
                                ),
                          child: Text(
                            l10n.auth_registerNow,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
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

class _BrandHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Container(
          child: Image.asset(
            'assets/images/logo_warna.png',
            height: 50,
            width: 50,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'KompasDesa',
              style: TextStyle(
                color: AppTheme.darkGreen,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              l10n.auth_brandSubtitle,
              style: TextStyle(color: Color(0xFF819087), fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel(this.label);

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      fontWeight: FontWeight.w700,
      color: AppTheme.darkGreen,
      fontSize: 14,
    ),
  );
}

InputDecoration _inputDecoration({
  required String hint,
  required IconData icon,
}) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: const Color(0xFF829087), size: 20),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE4EAE5)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE4EAE5)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
    ),
  );
}
