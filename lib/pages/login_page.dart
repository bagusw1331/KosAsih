import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_event.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_text_link.dart';
import 'beranda_penghuni_page.dart';
import 'dashboard_pemilik_page.dart';
import 'register_page.dart';

/// Halaman Login KosAsih.
///
/// Halaman ini dihubungkan ke [RegisterKosAsihPage] lewat named route,
/// sehingga login dan register menjadi satu alur aplikasi (bukan dua app).
class LoginKosAsihPage extends StatefulWidget {
  const LoginKosAsihPage({super.key});

  /// Nama route, dipakai oleh `main.dart` dan halaman Register.
  static const String routeName = '/login';

  @override
  State<LoginKosAsihPage> createState() => _LoginKosAsihPageState();
}

class _LoginKosAsihPageState extends State<LoginKosAsihPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _hasRedirected = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AuthBloc>().state;
      if (state is AuthSuccess) {
        _navigateByRole(state.user.isPemilik);
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _navigateByRole(bool isPemilik) {
    if (_hasRedirected || !mounted) return;
    _hasRedirected = true;
    final String targetRoute = isPemilik
        ? DashboardPemilikPage.routeName
        : BerandaKosAsihPage.routeName;
    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  void _handleLogin() {
    final String email = _emailController.text.trim();
    final String password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Email dan kata sandi wajib diisi.');
      return;
    }

    context.read<AuthBloc>().add(
      AuthLoginRequested(email: email, password: password),
    );
  }

  Future<void> _showResetPasswordDialog() async {
    final result = await showDialog<({String email, String wa, String pass})>(
      context: context,
      builder: (_) => _ResetPasswordDialog(
        initialEmail: _emailController.text.trim(),
      ),
    );
    if (!mounted || result == null) return;
    context.read<AuthBloc>().add(
      AuthResetPasswordRequested(
        email: result.email,
        noWa: result.wa,
        newPassword: result.pass,
      ),
    );
  }

  /// Pindah ke halaman Daftar Akun.
  void _openRegisterPage() {
    Navigator.of(context).pushNamed(RegisterKosAsihPage.routeName);
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthBloc>().state is AuthLoading;

    return BlocListener<AuthBloc, AuthState>(
      listener: (BuildContext context, AuthState state) {
        if (state is AuthSuccess) {
          if (state.message != null) {
            _showSnackBar(state.message!);
          }
          _navigateByRole(state.user.isPemilik);
        } else if (state is AuthPasswordResetSuccess) {
          _showSnackBar(state.message);
        } else if (state is AuthFailure) {
          _showSnackBar(state.message);
        }
      },
      child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 60),

              // === Header ===
              Center(
                child: Column(
                  children: <Widget>[
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.home_filled,
                        color: AppColors.primary,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'KosAsih',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Manajemen Hunian Kos Terintegrasi',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),

              // === Form Email ===
              const Text(
                'Email',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              AppTextField(
                controller: _emailController,
                prefixIcon: Icons.email_outlined,
                hintText: 'Masukkan email',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 20),

              // === Form Kata Sandi ===
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text(
                    'Kata Sandi',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  AppTextLink(
                    label: 'Lupa Sandi?',
                    onTap: _showResetPasswordDialog,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AppTextField(
                controller: _passwordController,
                prefixIcon: Icons.lock_outline,
                hintText: 'Masukkan kata sandi',
                isPassword: true,
              ),
              const SizedBox(height: 32),

              // === Tombol Masuk ===
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'MASUK',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // === Navigasi ke halaman Daftar ===
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Text('Belum punya akun? '),
                  AppTextLink(
                    label: 'Daftar Sekarang',
                    fontSize: 14,
                    onTap: _openRegisterPage,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final TextEditingController _emailCtrl;
  final TextEditingController _waCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _waCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset Kata Sandi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Masukkan email dan nomor WhatsApp terdaftar untuk membuat kata sandi baru.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Terdaftar',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _waCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WhatsApp Terdaftar',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Kata Sandi Baru (min. 8 karakter)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop((
              email: _emailCtrl.text.trim(),
              wa: _waCtrl.text.trim(),
              pass: _passCtrl.text,
            ));
          },
          child: const Text('Reset Sandi'),
        ),
      ],
    );
  }
}
