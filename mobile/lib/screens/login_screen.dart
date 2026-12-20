import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isLogin = true;
  bool isLoading = false;
  bool isGoogleLoading = false;

  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _nameCtrl  = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.errorColor,
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ─── E-posta / Şifre ile giriş / kayıt ──────────────────────────────────
  void _submit() async {
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text.trim();
    final name  = _nameCtrl.text.trim();

    if (email.isEmpty || pass.isEmpty) {
      _showError('Tüm alanları doldurun.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      if (isLogin) {
        await auth.signInWithEmail(email: email, password: pass);
      } else {
        if (name.isEmpty) throw Exception('İsim alanı zorunludur.');
        await auth.signUpWithEmail(email: email, password: pass, displayName: name);
      }
      _goHome();
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ─── Google ile giriş ────────────────────────────────────────────────────
  void _signInWithGoogle() async {
    setState(() => isGoogleLoading = true);
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final result = await auth.signInWithGoogle();
      if (result != null) _goHome();
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      body: SafeArea(
        child: IgnorePointer(
          ignoring: isLoading || isGoogleLoading,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  isLogin ? Icons.lock_open_rounded : Icons.person_add_alt_1_rounded,
                  size: 60,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(height: 24),
                Text(
                  isLogin ? 'Hoş Geldiniz' : 'Hesap Oluşturun',
                  style: Theme.of(context).textTheme.displayMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  isLogin
                      ? 'Devam etmek için giriş yapın.'
                      : 'Stilinizi yönetmek için aramıza katılın.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                // ── Ad Soyad (yalnızca kayıt formunda) ──────────────────
                if (!isLogin) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Adınız Soyadınız',
                      prefixIcon: Icon(Icons.person_outline, color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── E-posta ────────────────────────────────────────────
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'E-posta Adresi',
                    prefixIcon: Icon(Icons.email_outlined, color: Colors.white54),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Şifre ──────────────────────────────────────────────
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    hintText: 'Şifre',
                    prefixIcon: Icon(Icons.lock_outline, color: Colors.white54),
                  ),
                ),
                const SizedBox(height: 32),

                // ── Giriş Yap / Kayıt Ol butonu ──────────────────────
                PrimaryButton(
                  text: isLogin ? 'Giriş Yap' : 'Kayıt Ol',
                  isLoading: isLoading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),

                // ── Ayırıcı ───────────────────────────────────────────
                Row(
                  children: [
                    const Expanded(child: Divider(color: Colors.white24)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'veya',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.white38),
                      ),
                    ),
                    const Expanded(child: Divider(color: Colors.white24)),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Google ile Giriş Yap ───────────────────────────────
                OutlinedButton.icon(
                  onPressed: isGoogleLoading ? null : _signInWithGoogle,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white24),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: isGoogleLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white70,
                          ),
                        )
                      : Image.network(
                          'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                          height: 20,
                          width: 20,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.g_mobiledata, color: Colors.white70),
                        ),
                  label: Text(
                    'Google ile devam et',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Giriş ↔ Kayıt geçiş ──────────────────────────────
                TextButton(
                  onPressed: () => setState(() => isLogin = !isLogin),
                  child: Text(
                    isLogin
                        ? 'Hesabınız yok mu? Kayıt Olun'
                        : 'Zaten hesabınız var mı? Giriş Yapın',
                    style: const TextStyle(color: AppTheme.secondaryColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
