import 'package:flutter/material.dart';

import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/api.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const int _totalSteps = 4;

  final _emailFormKey = GlobalKey<FormState>();
  final _nameFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _displayName = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  int _currentStep = 0;
  String _role = '';
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _displayName.addListener(_onDisplayNameChanged);
  }

  void _onDisplayNameChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _displayName.removeListener(_onDisplayNameChanged);
    _email.dispose();
    _displayName.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    if (step < 0 || step >= _totalSteps || _loading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _currentStep = step);
  }

  void _handleBack() {
    if (_currentStep > 0) {
      _goToStep(_currentStep - 1);
    } else {
      Navigator.maybePop(context);
    }
  }

  void _continue() {
    final l10n = AppLocalizations.of(context);

    switch (_currentStep) {
      case 0:
        if (!(_emailFormKey.currentState?.validate() ?? false)) return;
        _goToStep(1);
        break;
      case 1:
        if (_role.isEmpty) {
          showMessage(context, l10n.auth_roleRequired);
          return;
        }
        _goToStep(2);
        break;
      case 2:
        if (!(_nameFormKey.currentState?.validate() ?? false)) return;
        _goToStep(3);
        break;
      case 3:
        _register();
        break;
    }
  }

  Future<void> _register() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;

    final l10n = AppLocalizations.of(context);
    setState(() => _loading = true);

    try {
      // The current API contract stores the user's system display name in `nama`.
      await Api.register(
        _displayName.text.trim(),
        _email.text.trim(),
        _password.text,
        _role,
      );

      if (!mounted) return;
      showMessage(context, l10n.auth_accountCreated);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        showMessage(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isLastStep = _currentStep == _totalSteps - 1;

    return Scaffold(
      backgroundColor: AppTheme.softBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(l10n),
            _buildProgress(l10n),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                reverseDuration: const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final slide = Tween<Offset>(
                    begin: const Offset(0.045, 0),
                    end: Offset.zero,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(position: slide, child: child),
                  );
                },
                child: SingleChildScrollView(
                  key: ValueKey(_currentStep),
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: _buildStepContent(l10n),
                  ),
                ),
              ),
            ),
            _buildBottomActions(l10n, isLastStep),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 24, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: _loading ? null : _handleBack,
            tooltip: l10n.common_back,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 4),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.primaryAvatar,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.eco_rounded,
              color: AppTheme.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'KompasDesa',
            style: TextStyle(
              color: AppTheme.darkGreen,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          Text(
            '${_currentStep + 1}/$_totalSteps',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgress(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${l10n.auth_stepLabel} ${_currentStep + 1}',
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${((_currentStep + 1) / _totalSteps * 100).round()}%',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: (_currentStep + 1) / _totalSteps,
              minHeight: 5,
              backgroundColor: const Color(0xFFE5ECE7),
              valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent(AppLocalizations l10n) {
    switch (_currentStep) {
      case 0:
        return _buildEmailStep(l10n);
      case 1:
        return _buildRoleStep(l10n);
      case 2:
        return _buildNameStep(l10n);
      default:
        return _buildPasswordStep(l10n);
    }
  }

  Widget _buildStepHeading({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: AppTheme.primaryAvatar,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 27),
        ),
        const SizedBox(height: 23),
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.darkGreen,
            fontSize: 25,
            height: 1.2,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.55,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            height: 1.55,
          ),
        ),
      ],
    );
  }

  Widget _buildEmailStep(AppLocalizations l10n) {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeading(
            icon: Icons.alternate_email_rounded,
            title: l10n.auth_registerEmailTitle,
            subtitle: l10n.auth_registerEmailSubtitle,
          ),
          const SizedBox(height: 30),
          _FieldLabel(l10n.auth_email),
          const SizedBox(height: 9),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textCapitalization: TextCapitalization.none,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _continue(),
            decoration: _fieldDecoration(
              l10n.auth_emailHint,
              Icons.mail_outline_rounded,
            ),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) return l10n.auth_emailRequired;
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return l10n.auth_emailInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          _InfoHint(
            icon: Icons.shield_outlined,
            text: l10n.auth_registerEmailHint,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleStep(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeading(
          icon: Icons.people_alt_outlined,
          title: l10n.auth_registerRoleTitle,
          subtitle: l10n.auth_registerRoleSubtitle,
        ),
        const SizedBox(height: 27),
        _RoleOptionCard(
          title: l10n.auth_roleBuyerTitle,
          description: l10n.auth_roleBuyerDesc,
          icon: Icons.shopping_basket_outlined,
          selected: _role == 'pembeli',
          onTap: () => setState(() => _role = 'pembeli'),
        ),
        const SizedBox(height: 13),
        _RoleOptionCard(
          title: l10n.auth_roleFarmerTitle,
          description: l10n.auth_roleFarmerDesc,
          icon: Icons.agriculture_outlined,
          selected: _role == 'petani',
          onTap: () => setState(() => _role = 'petani'),
        ),
        const SizedBox(height: 15),
        _InfoHint(
          icon: Icons.tips_and_updates_outlined,
          text: l10n.auth_registerRoleHint,
        ),
      ],
    );
  }

  Widget _buildNameStep(AppLocalizations l10n) {
    return Form(
      key: _nameFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeading(
            icon: Icons.badge_outlined,
            title: l10n.auth_registerNameTitle,
            subtitle: l10n.auth_registerNameSubtitle,
          ),
          const SizedBox(height: 30),
          _FieldLabel(l10n.auth_displayName),
          const SizedBox(height: 9),
          TextFormField(
            controller: _displayName,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.nickname],
            maxLength: 40,
            onFieldSubmitted: (_) => _continue(),
            decoration: _fieldDecoration(
              l10n.auth_displayNameHint,
              Icons.person_outline_rounded,
            ).copyWith(counterText: ''),
            validator: (value) {
              final name = value?.trim() ?? '';
              if (name.isEmpty) return l10n.auth_nameRequired;
              if (name.length < 3) return l10n.auth_nameMin;
              return null;
            },
          ),
          const SizedBox(height: 9),
          _InfoHint(
            icon: Icons.info_outline_rounded,
            text: l10n.auth_displayNameHelp,
          ),
          const SizedBox(height: 28),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppTheme.cardRadius,
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryAvatar,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.auth_displayNamePreview,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _displayName.text.trim().isEmpty
                            ? l10n.auth_displayNamePreviewEmpty
                            : _displayName.text.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.darkGreen,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.primary,
                  size: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordStep(AppLocalizations l10n) {
    return Form(
      key: _passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeading(
            icon: Icons.lock_outline_rounded,
            title: l10n.auth_registerPasswordTitle,
            subtitle: l10n.auth_registerPasswordSubtitle,
          ),
          const SizedBox(height: 29),
          _FieldLabel(l10n.auth_password),
          const SizedBox(height: 9),
          TextFormField(
            controller: _password,
            obscureText: _obscurePassword,
            enableSuggestions: false,
            autocorrect: false,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next,
            decoration: _fieldDecoration(
              l10n.auth_passwordMinHint,
              Icons.lock_outline_rounded,
            ).copyWith(
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? l10n.auth_showPassword : l10n.auth_hidePassword,
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.auth_passwordRequired;
              }
              if (value.length < 8) return l10n.auth_passwordMin;
              return null;
            },
          ),
          const SizedBox(height: 19),
          _FieldLabel(l10n.auth_confirmPassword),
          const SizedBox(height: 9),
          TextFormField(
            controller: _confirmPassword,
            obscureText: _obscureConfirm,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _register(),
            decoration: _fieldDecoration(
              l10n.auth_confirmPasswordHint,
              Icons.lock_reset_outlined,
            ).copyWith(
              suffixIcon: IconButton(
                tooltip: _obscureConfirm ? l10n.auth_showPassword : l10n.auth_hidePassword,
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.auth_confirmPasswordRequired;
              }
              if (value != _password.text) return l10n.auth_passwordMismatch;
              return null;
            },
          ),
          const SizedBox(height: 18),
          _InfoHint(
            icon: Icons.verified_user_outlined,
            text: l10n.auth_passwordSecurityHint,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(AppLocalizations l10n, bool isLastStep) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _continue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.55),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLastStep ? l10n.auth_createAccount : l10n.auth_nextStep,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Icon(
                              isLastStep
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 19,
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l10n.auth_haveAccount,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l10n.auth_login,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: AppTheme.darkGreen,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      );
}

class _InfoHint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoHint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.primarySoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppTheme.primary),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppTheme.darkGreen,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleOptionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primarySoft : Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? AppTheme.primary : AppTheme.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: selected ? AppTheme.primary : AppTheme.softBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  size: 23,
                  color: selected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: selected ? AppTheme.primary : AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  key: ValueKey(selected),
                  color: selected ? AppTheme.primary : AppTheme.border,
                  size: 21,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration(String hint, IconData icon) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(
      color: Color(0xFF9AA69E),
      fontSize: 13,
    ),
    prefixIcon: Icon(icon, color: AppTheme.textSecondary, size: 20),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppTheme.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppTheme.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFC0392B)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFC0392B), width: 1.5),
    ),
  );
}
