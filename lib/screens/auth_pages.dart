import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tindatrack/services/auth.dart';
import 'package:tindatrack/utils/format.dart';
import 'package:tindatrack/widgets/brand.dart';

/// Sign in / Create account.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _shop = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  late bool register;
  bool busy = false;
  bool hide = true;
  bool keep = true;
  String? error;
  String? notice;

  @override
  void initState() {
    super.initState();
    register = false;
  }

  @override
  void dispose() {
    _name.dispose();
    _shop.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _required(String? v, String what) =>
      (v == null || v.trim().isEmpty) ? 'Enter $what' : null;

  String? _emailCheck(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Enter your email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Enter a valid email';
    return null;
  }

  String? _passCheck(String? v) {
    if (v == null || v.isEmpty) return 'Enter your password';
    if (register && v.length < 6) return 'Use at least 6 characters';
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      busy = true;
      error = null;
    });
    await Future.delayed(const Duration(milliseconds: 60)); // let the spinner show
    final err = register
        ? await auth.register(
            name: _name.text, shop: _shop.text, email: _email.text, password: _pass.text)
        : await auth.signIn(_email.text, _pass.text, remember: keep);
    if (!mounted) return; // sign-in success: the app already moved to the home screen
    setState(() {
      busy = false;
      error = err;
      if (err == null && register) {
        // Registered: a verification email was sent and the user is signed out.
        notice = 'We sent a verification link to ${_email.text.trim()}. '
            'Open it, then come back and sign in.';
        register = false;
        _confirm.clear();
        _pass.clear();
      }
    });
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => error = 'Type your email in the email box first, then tap "Forgot password?" again.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final err = await auth.sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      busy = false;
      error = err;
    });
    if (err == null) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.mark_email_read_outlined),
          title: const Text('Check your email'),
          content: Text(
              'If an account exists for $email, we sent a link to reset the password. Check your inbox and spam folder.'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
        ),
      );
    }
  }

  Future<void> _google() async {
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    final err = await auth.signInWithGoogle();
    if (!mounted) return;
    setState(() {
      busy = false;
      error = err;
    });
  }

  Future<void> _resend() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => error = 'Type your email and password above, then tap "Resend verification email."');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final err = await auth.resendVerification(_email.text, _pass.text);
    if (!mounted) return;
    setState(() {
      busy = false;
      error = err;
      if (err == null) notice = 'Verification email sent again. Check your inbox and spam folder.';
    });
  }

  Widget _banner(ColorScheme cs, IconData icon, String text, Color bg, Color fg) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: fg, fontSize: 13))),
        ]),
      );

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    String? helper,
    TextInputAction action = TextInputAction.next,
    VoidCallback? onSubmit,
  }) =>
      TextFormField(
        controller: controller,
        obscureText: hide,
        textInputAction: action,
        onFieldSubmitted: onSubmit == null ? null : (_) => onSubmit(),
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            tooltip: hide ? 'Show password' : 'Hide password',
            icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => hide = !hide),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = Theme.of(context).textTheme;

    final form = Form(
      key: _form,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(children: [
        if (register) ...[
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (v) => _required(v, 'your name'),
            decoration: const InputDecoration(
                labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _shop,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (v) => _required(v, 'your shop name'),
            decoration: const InputDecoration(
                labelText: 'Shop name', prefixIcon: Icon(Icons.store_outlined)),
          ),
          const SizedBox(height: 14),
        ],
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: _emailCheck,
          decoration: const InputDecoration(
              labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
        ),
        const SizedBox(height: 14),
        _passwordField(
          controller: _pass,
          label: 'Password',
          validator: _passCheck,
          helper: register ? 'At least 6 characters' : null,
          action: register ? TextInputAction.next : TextInputAction.done,
          onSubmit: register ? null : _submit,
        ),
        if (register) ...[
          const SizedBox(height: 14),
          _passwordField(
            controller: _confirm,
            label: 'Confirm password',
            validator: (v) => v != _pass.text ? 'Passwords do not match' : null,
            action: TextInputAction.done,
            onSubmit: _submit,
          ),
        ],
      ]),
    );

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Container(
          decoration: const BoxDecoration(gradient: brandGradient),
          child: CustomScrollView(slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                    child: Row(children: [
                      const BrandLogo(size: 68),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Tindatrack',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5)),
                          const SizedBox(height: 2),
                          Text('Track your tinda. Grow your shop.',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                        ]),
                      ),
                    ]),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: false, label: Text('Sign in')),
                          ButtonSegment(value: true, label: Text('Create account')),
                        ],
                        selected: {register},
                        onSelectionChanged: (s) => setState(() {
                          register = s.first;
                          error = null;
                        }),
                      ),
                      const SizedBox(height: 22),
                      Text(register ? 'Create your account' : 'Welcome back',
                          style: h.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(
                          register
                              ? 'Set up your shop in a minute.'
                              : 'Sign in to open your shop.',
                          style: TextStyle(color: cs.onSurfaceVariant)),
                      const SizedBox(height: 18),
                      if (notice != null)
                        _banner(cs, Icons.mark_email_read_outlined, notice!, cs.primaryContainer,
                            cs.onPrimaryContainer),
                      if (error != null)
                        _banner(cs, Icons.error_outline, error!, cs.errorContainer,
                            cs.onErrorContainer),
                      if (error == Auth.unverifiedMsg)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                              onPressed: busy ? null : _resend,
                              child: const Text('Resend verification email')),
                        ),
                      form,
                      if (!register)
                        Row(children: [
                          Checkbox(
                              value: keep,
                              onChanged: (v) => setState(() => keep = v ?? true)),
                          const Text('Keep me signed in'),
                          const Spacer(),
                          TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
                        ])
                      else
                        const SizedBox(height: 10),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: busy ? null : _submit,
                          child: busy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5))
                              : Text(register ? 'Create account' : 'Sign in'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text('OR',
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        ),
                        const Expanded(child: Divider()),
                      ]),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: busy ? null : _google,
                          icon: Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(color: Colors.black12)),
                            child: const Text('G',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: Color(0xFF4285F4))),
                          ),
                          label: const Text('Continue with Google'),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.shield_outlined, size: 14, color: cs.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text('Your account and data are saved securely online.',
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      ]),
                    ]),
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