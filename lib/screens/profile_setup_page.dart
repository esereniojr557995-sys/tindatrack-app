import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tindatrack/services/auth.dart';
import 'package:tindatrack/utils/format.dart';
import 'package:tindatrack/widgets/brand.dart';

/// Shown once after a first Google sign-in, to ask for the shop name.
class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: auth.user?.displayName ?? '');
  final _shop = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    _name.dispose();
    _shop.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => busy = true);
    await auth.completeProfile(_name.text, _shop.text);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = Theme.of(context).textTheme;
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
                      const Expanded(
                        child: Text('One last step',
                            style: TextStyle(
                                color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                      ),
                    ]),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Form(
                      key: _form,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text('Set up your shop',
                            style: h.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Signed in as ${auth.user?.email ?? ''}',
                            style: TextStyle(color: cs.onSurfaceVariant)),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                          decoration: const InputDecoration(
                              labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _shop,
                          textCapitalization: TextCapitalization.words,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Enter your shop name' : null,
                          decoration: const InputDecoration(
                              labelText: 'Shop name', prefixIcon: Icon(Icons.store_outlined)),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: busy ? null : _save,
                            child: busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.5))
                                : const Text('Continue'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(onPressed: auth.signOut, child: const Text('Use a different account')),
                      ]),
                    ),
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