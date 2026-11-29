import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_theme.dart';
import '../../core/app_helpers.dart';
import '../main_shell.dart';

class AuthScreen extends StatefulWidget {
  final bool register;
  const AuthScreen({super.key, this.register = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  String role = 'pembeli';
  bool loading = false;

  Future<void> submit() async {
    setState(() => loading = true);
    try {
      if (widget.register) {
        await Api.register(name.text.trim(), email.text.trim(), password.text, role);
      } else {
        final result = await Api.login(email.text.trim(), password.text);
        await Api.saveSession(result['token'], Map<String, dynamic>.from(result['user']));
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const MainShell()), (_) => false);
      }
      if (widget.register && mounted) {
        showMessage(context, 'Pendaftaran berhasil. Silakan masuk.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    name.dispose(); email.dispose(); password.dispose(); super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.agriculture, color: AppTheme.green, size: 58),
      const SizedBox(height: 20),
      Text(widget.register ? 'Buat akun KompasDesa' : 'Selamat datang kembali',
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.darkGreen)),
      const SizedBox(height: 8),
      Text(widget.register ? 'Mulai terhubung dengan pasar pertanian.' : 'Masuk untuk melanjutkan aktivitasmu.'),
      const SizedBox(height: 28),
      if (widget.register) ...[
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama lengkap')),
        const SizedBox(height: 14),
      ],
      TextField(controller: email, keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: 'Email')),
      const SizedBox(height: 14),
      TextField(controller: password, obscureText: true,
        decoration: const InputDecoration(labelText: 'Password')),
      if (widget.register) ...[
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: role, decoration: const InputDecoration(labelText: 'Daftar sebagai'),
          items: const [
            DropdownMenuItem(value: 'pembeli', child: Text('Pembeli')),
            DropdownMenuItem(value: 'petani', child: Text('Petani')),
          ],
          onChanged: (value) => setState(() => role = value ?? 'pembeli'),
        ),
      ],
      const SizedBox(height: 24),
      ElevatedButton(onPressed: loading ? null : submit,
        child: Text(loading ? 'Memproses...' : widget.register ? 'Daftar' : 'Masuk')),
      TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => AuthScreen(register: !widget.register))),
        child: Text(widget.register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar'),
      ),
    ]),
  );
}
