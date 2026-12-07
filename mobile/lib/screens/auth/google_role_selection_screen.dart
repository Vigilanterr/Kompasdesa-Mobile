import 'package:flutter/material.dart';

import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/api.dart';
import '../shared/main_shell.dart';

class GoogleRoleSelectionScreen extends StatefulWidget {
  final String clerkToken;
  final String? initialName;
  final String? email;

  const GoogleRoleSelectionScreen({
    super.key,
    required this.clerkToken,
    this.initialName,
    this.email,
  });

  @override
  State<GoogleRoleSelectionScreen> createState() =>
      _GoogleRoleSelectionScreenState();
}

class _GoogleRoleSelectionScreenState extends State<GoogleRoleSelectionScreen> {
  final _name = TextEditingController();
  String _role = '';
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.text = (widget.initialName ?? '').trim();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.length < 3) {
      setState(() => _error = l10n.auth_nameMinChars);
      return;
    }
    if (_role != 'petani' && _role != 'pembeli') {
      setState(() => _error = l10n.auth_roleRequired);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Api.completeClerkRegistration(
        clerkToken: widget.clerkToken,
        role: _role,
        nama: name,
      );
      final token = result['token']?.toString();
      final user = result['user'];
      if (token == null || token.isEmpty || user is! Map) {
        throw Exception(l10n.auth_invalidResponse);
      }
      final account = Map<String, dynamic>.from(user);
      final role = account['role']?.toString();
      if (role != 'petani' && role != 'pembeli') {
        throw Exception(l10n.auth_roleUnknown);
      }
      await Api.saveSession(token, account);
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/logo_warna.png',
                        height: 44,
                        width: 44,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'KompasDesa',
                        style: TextStyle(
                          color: AppTheme.darkGreen,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),
                  Text(
                    l10n.auth_googleWelcomeTitle,
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.auth_googleWelcomeSubtitle,
                    style: const TextStyle(
                      color: Color(0xFF718078),
                      height: 1.5,
                      fontSize: 14,
                    ),
                  ),
                  if (widget.email != null && widget.email!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      widget.email!,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    l10n.auth_displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkGreen,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: l10n.auth_displayNameHint,
                      prefixIcon: const Icon(
                        Icons.person_outline,
                        color: Color(0xFF829087),
                        size: 20,
                      ),
                      filled: true,
                      fillColor: Colors.white,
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
                        borderSide: const BorderSide(
                          color: AppTheme.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _RoleCard(
                    selected: _role == 'petani',
                    icon: Icons.agriculture_outlined,
                    title: l10n.auth_roleFarmer,
                    description: l10n.auth_roleFarmerDesc,
                    onTap: _loading
                        ? null
                        : () => setState(() => _role = 'petani'),
                  ),
                  const SizedBox(height: 12),
                  _RoleCard(
                    selected: _role == 'pembeli',
                    icon: Icons.shopping_basket_outlined,
                    title: l10n.auth_roleBuyer,
                    description: l10n.auth_roleBuyerDesc,
                    onTap: _loading
                        ? null
                        : () => setState(() => _role = 'pembeli'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF2F0),
                        borderRadius: AppTheme.radius,
                        border: Border.all(color: const Color(0xFFF3C7C0)),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFC0392B),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _submit,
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
                              l10n.auth_continue,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;
  const _RoleCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = selected ? AppTheme.primary : const Color(0xFFE4EAE5);
    final bg = selected ? const Color(0xFFF1F8F3) : Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: selected ? 1.6 : 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.primary.withValues(alpha: 0.12)
                    : const Color(0xFFF5F7F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selected ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? AppTheme.primary : const Color(0xFFBFCAC3),
            ),
          ],
        ),
      ),
    );
  }
}
