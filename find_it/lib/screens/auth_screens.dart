import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../main.dart' show lightStatusBar, darkStatusBar;
import '../providers/providers.dart';
import '../components/common.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..forward();

  late final AuthProvider _auth = context.read<AuthProvider>();
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((_) => _maybeLeave());
    _auth.addListener(_maybeLeave);
  }

  /// Sale del splash cuando terminó la animación y Firebase ya dijo si hay sesión guardada.
  void _maybeLeave() {
    if (_left || !mounted || !_c.isCompleted || !_auth.ready) return;
    _left = true;
    context.go(_auth.isLoggedIn ? '/home' : '/welcome');
  }

  @override
  void dispose() {
    _auth.removeListener(_maybeLeave);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          child: SafeArea(
            child: Column(children: [
              Expanded(
                child: FadeTransition(
                  opacity: CurvedAnimation(parent: _c, curve: const Interval(0, 0.5)),
                  child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    FindItLogo(size: 150),
                    SizedBox(height: 20),
                    Text('Find It', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white)),
                    SizedBox(height: 6),
                    Text('¡Encuéntralo, recupéralo y devuélvelo!', style: TextStyle(fontSize: 14, color: Color(0xFFC7D6FF))),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(children: [
                  SizedBox(
                    width: 120,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => LinearProgressIndicator(
                        value: _c.value,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                        color: Colors.white,
                        backgroundColor: Colors.white24,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('I.E.S.T.P. Jorge Basadre', style: TextStyle(fontSize: 11, color: Color(0xFF9FB6F5))),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          child: Column(children: [
            const Expanded(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 28),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    FindItLogo(size: 130),
                    SizedBox(height: 14),
                    Text('Find It', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: Colors.white)),
                    SizedBox(height: 10),
                    Text('Reporta, busca y recupera objetos perdidos en tu instituto.',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.45, color: Color(0xFFDCE6FF))),
                  ]),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(24, 28, 24, 24 + MediaQuery.paddingOf(context).bottom),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('¿Qué deseas hacer?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Buscar objetos'),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => context.go('/publish'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Reportar objeto'),
                ),
                const SizedBox(height: 10),
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text.rich(TextSpan(children: [
                      TextSpan(text: '¿Ya tienes cuenta? ', style: TextStyle(color: AppColors.textMuted)),
                      TextSpan(text: 'Inicia sesión', style: TextStyle(fontWeight: FontWeight.w600)),
                    ])),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.from, this.register = false});
  final String? from;
  final bool register;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  late bool _register = widget.register;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    try {
      if (_register) {
        await auth.register(_name.text, _email.text, _pass.text);
      } else {
        await auth.login(_email.text, _pass.text);
      }
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, e.message, icon: Icons.error_rounded);
      return;
    }
    if (!mounted) return;
    _goAfterLogin(auth);
  }

  /// Inicio de sesión con Google.
  Future<void> _google() async {
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    try {
      await auth.loginWithGoogle();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, e.message, icon: Icons.error_rounded);
      return;
    }
    if (!mounted) return;
    _goAfterLogin(auth);
  }

  void _goAfterLogin(AuthProvider auth) {
    final from = widget.from;
    // Pantallas fuera de la barra inferior se apilan sobre Inicio para poder volver.
    if (from == null || from == '/home' || ['/publish', '/cases', '/profile'].any(from.startsWith)) {
      context.go(from ?? '/home');
    } else {
      context.go('/home');
      context.push(from);
    }
    showSnack(context, 'Hola, ${auth.user!.firstName}. ¡Bienvenido a Find It!');
  }

  void _forgot() {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Recuperar contraseña'),
        content: Text('Te enviaremos un enlace para restablecer tu contraseña a:\n\n${_email.text}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              Navigator.pop(c);
              try {
                await context.read<AuthProvider>().resetPassword(_email.text);
                if (mounted) showSnack(context, 'Revisa tu correo para restablecer la contraseña.', icon: Icons.mail_rounded);
              } on AppException catch (e) {
                if (mounted) showSnack(context, e.message, icon: Icons.error_rounded);
              }
            },
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkStatusBar,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 32), children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Volver',
                  onPressed: () => context.canPop() ? context.pop() : context.go('/welcome'),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(gradient: AppColors.headerGradient, borderRadius: BorderRadius.circular(18)),
                child: const FindItLogo(size: 48),
              ).alignLeft(),
              const SizedBox(height: 12),
              Text(_register ? 'Crea tu cuenta' : 'Bienvenido', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Inicia sesión para reportar y contactar.', style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
              const SizedBox(height: 24),
              _Segmented(
                value: _register,
                onChanged: (v) => setState(() => _register = v),
              ),
              const SizedBox(height: 24),
              if (_register) ...[
                const _Label('Nombre completo'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline_rounded), hintText: 'Ej. Carlos Yana'),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Ingresa tu nombre' : null,
                ),
                const SizedBox(height: 16),
              ],
              const _Label('Correo institucional'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.mail_outline_rounded), hintText: 'tucorreo@jbasadre.edu.pe'),
                validator: AuthProvider.validateEmail,
              ),
              const SizedBox(height: 16),
              const _Label('Contraseña'),
              TextFormField(
                controller: _pass,
                obscureText: _obscure,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  hintText: 'Mínimo 6 caracteres',
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Mostrar' : 'Ocultar',
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
                validator: AuthProvider.validatePassword,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (!_register)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: _forgot, child: const Text('¿Olvidaste tu contraseña?')),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(_register ? 'Crear cuenta' : 'Ingresar'),
              ),
              const SizedBox(height: 20),
              const Row(children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('o continúa con', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ),
                Expanded(child: Divider()),
              ]),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.border),
                ),
                onPressed: _loading ? null : _google,
                icon: const Text('G', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary)),
                label: const Text('Google'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      );
}

class _Segmented extends StatelessWidget {
  const _Segmented({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget opt(String label, bool v) {
      final sel = value == v;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(v),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel ? AppColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: sel ? [BoxShadow(color: AppColors.text.withValues(alpha: 0.08), blurRadius: 4, offset: const Offset(0, 1))] : null,
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 14, fontWeight: sel ? FontWeight.w600 : FontWeight.w500, color: sel ? AppColors.text : AppColors.textMuted)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [opt('Iniciar sesión', false), opt('Registrarme', true)]),
    );
  }
}

extension on Widget {
  Widget alignLeft() => Align(alignment: Alignment.centerLeft, child: this);
}
