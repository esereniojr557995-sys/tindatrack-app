import 'package:flutter/material.dart';
import 'package:tindatrack/models/sale.dart';
import 'package:tindatrack/screens/backup_page.dart';
import 'package:tindatrack/services/auth.dart';
import 'package:tindatrack/services/backup.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';
import 'package:tindatrack/widgets/brand.dart';
import 'package:tindatrack/widgets/danger_dialog.dart';

/// The Profile tab: account, appearance, shop preferences, backup and data.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _snack(BuildContext context, String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _editProfile(BuildContext context) {
    final n = TextEditingController(text: settings.ownerName);
    final s = TextEditingController(text: settings.shopName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.person_outline),
        title: const Text('Edit profile'),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          TextField(
              controller: n,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Your name')),
          const SizedBox(height: 12),
          TextField(
              controller: s,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Shop name')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (n.text.trim().isEmpty || s.text.trim().isEmpty) return;
              auth.updateProfile(n.text, s.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _changePassword(BuildContext context) {
    final cur = TextEditingController();
    final nw = TextEditingController();
    final cf = TextEditingController();
    String? e1, e2, e3;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          icon: const Icon(Icons.lock_reset),
          title: const Text('Change password'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 8),
            TextField(
                controller: cur,
                obscureText: true,
                decoration: InputDecoration(labelText: 'Current password', errorText: e1)),
            const SizedBox(height: 12),
            TextField(
                controller: nw,
                obscureText: true,
                decoration: InputDecoration(
                    labelText: 'New password', helperText: 'At least 6 characters', errorText: e2)),
            const SizedBox(height: 12),
            TextField(
                controller: cf,
                obscureText: true,
                decoration:
                    InputDecoration(labelText: 'Confirm new password', errorText: e3)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (nw.text.length < 6) {
                  setS(() {
                    e1 = null;
                    e2 = 'Use at least 6 characters';
                    e3 = null;
                  });
                  return;
                }
                if (cf.text != nw.text) {
                  setS(() {
                    e1 = null;
                    e2 = null;
                    e3 = 'Passwords do not match';
                  });
                  return;
                }
                final err = await auth.changePassword(cur.text, nw.text);
                if (err != null) {
                  setS(() {
                    e1 = err;
                    e2 = null;
                    e3 = null;
                  });
                  return;
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) _snack(context, 'Password changed');
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout),
        title: const Text('Sign out?'),
        content: const Text('Your data stays saved on this phone. Sign in again to open your shop.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (ok == true) await auth.signOut();
  }

  Future<void> _clearSales(BuildContext context) async {
    final n = store.sales.length;
    if (n == 0) {
      _snack(context, 'There are no sales to clear');
      return;
    }
    final ok = await showDangerDialog(
      context,
      title: 'Clear sales history?',
      message: 'Every recorded sale will be removed. You can undo right after.',
      button: 'Clear sales',
      deletes: ['$n recorded sale${n == 1 ? '' : 's'}', 'Totals, charts and reports'],
      keeps: ['Your products and stock', 'Backups on this phone'],
    );
    if (!ok || !context.mounted) return;
    await Backup.safety('Before clearing sales');
    final old = List<Sale>.of(store.sales);
    await store.clearSales();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Sales history cleared'),
        duration: const Duration(seconds: 10),
        action: SnackBarAction(label: 'Undo', onPressed: () => store.restoreSales(old)),
      ));
  }

  Future<String?> _askPassword(BuildContext context) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.lock_outline),
        title: const Text('Confirm your password'),
        content: TextField(
            controller: c,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Password')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Continue')),
        ],
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await showDangerDialog(
      context,
      title: 'Delete your account?',
      message:
          'Your account and everything in it will be permanently deleted. Save a backup file first if you may want your data later.',
      button: 'Delete account',
      typeToConfirm: 'DELETE',
      deletes: [
        '${store.products.length} products',
        '${store.sales.length} sales',
        'Your account and its backups',
      ],
    );
    if (!ok || !context.mounted) return;
    String pw = '';
    if (auth.hasPassword) {
      final asked = await _askPassword(context);
      if (asked == null || asked.isEmpty || !context.mounted) return;
      pw = asked;
    }
    final err = await auth.deleteAccount(pw);
    if (err != null && context.mounted) _snack(context, err);
  }

  void _about(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Tindatrack',
      applicationVersion: 'Version 1.0.0',
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset('assets/icon/icon.png',
            width: 48,
            height: 48,
            errorBuilder: (_, _, _) => const Icon(Icons.storefront, size: 40)),
      ),
      applicationLegalese: 'Inventory and sales tracker for small shops.',
      children: const [
        SizedBox(height: 12),
        Text('Built with Flutter and Firebase. Your account and shop data are saved securely online.'),
      ],
    );
  }

  String _lastBackupText() {
    final b = settings.lastBackup;
    if (b == null) return 'No backup file saved yet';
    final d = DateTime.now().difference(b).inDays;
    return d == 0 ? 'Last backup file: today' : 'Last backup file: $d day${d == 1 ? '' : 's'} ago';
  }

  void _openBackup(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupPage()));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: settings,
      builder: (_, _) {
        final initial = settings.ownerName.isEmpty ? '?' : settings.ownerName[0].toUpperCase();
        final needsBackup = store.sales.isNotEmpty &&
            (settings.lastBackup == null ||
                DateTime.now().difference(settings.lastBackup!).inDays >= 7);

        return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
          GradientCard(
            padding: const EdgeInsets.all(18),
            borderRadius: BorderRadius.circular(24),
            child: Row(children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text(initial,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(settings.ownerName,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                  Text(settings.shopName,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                  const SizedBox(height: 2),
                  Text(settings.email,
                      style: TextStyle(
                          fontSize: 12, color: Colors.white.withValues(alpha: 0.7))),
                ]),
              ),
              IconButton(
                tooltip: 'Edit profile',
                style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    foregroundColor: Colors.white),
                onPressed: () => _editProfile(context),
                icon: const Icon(Icons.edit_outlined),
              ),
            ]),
          ),
          const _Section('Appearance'),
          _Box(children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Auto'),
                        icon: Icon(Icons.brightness_auto)),
                    ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined)),
                    ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined)),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => settings.setTheme(s.first),
                ),
              ),
            ),
          ]),
          const _Section('Shop'),
          _Box(children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  _IconTile(Icons.payments_outlined, accentGold),
                  SizedBox(width: 14),
                  Text('Currency', style: TextStyle(fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  for (final c in ['₱', '\$', '€', '£', '¥'])
                    ChoiceChip(
                      label: Text(c, style: const TextStyle(fontSize: 16)),
                      selected: settings.currency == c,
                      onSelected: (_) => settings.setCurrency(c),
                    ),
                ]),
              ]),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const _IconTile(Icons.notifications_active_outlined, accentCoral),
              title: const Text('Low-stock alert'),
              subtitle: Text('For new products: alert at ${settings.defaultMin} or fewer'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton.filledTonal(
                    onPressed: () => settings.setDefaultMin(settings.defaultMin - 1),
                    icon: const Icon(Icons.remove)),
                SizedBox(
                    width: 36,
                    child: Text('${settings.defaultMin}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                IconButton.filledTonal(
                    onPressed: () => settings.setDefaultMin(settings.defaultMin + 1),
                    icon: const Icon(Icons.add)),
              ]),
            ),
          ]),
          const _Section('Account'),
          _Box(children: [
            if (auth.hasPassword) ...[
              ListTile(
                leading: const _IconTile(Icons.lock_reset, accentBlue),
                title: const Text('Change password'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _changePassword(context),
              ),
              const Divider(height: 1),
            ],
            ListTile(
              leading: const _IconTile(Icons.logout, accentPurple),
              title: const Text('Sign out'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _signOut(context),
            ),
          ]),
          const _Section('Backup and data'),
          _Box(children: [
            ListTile(
              leading: const _IconTile(Icons.backup_outlined, accentGold),
              title: const Text('Backup and restore'),
              subtitle: Text(_lastBackupText()),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (needsBackup)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: accentCoral.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20)),
                    child: const Text('Back up',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800, color: accentCoral)),
                  )
                else
                  Icon(Icons.check_circle, size: 20, color: cs.primary),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right),
              ]),
              onTap: () => _openBackup(context),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const _IconTile(Icons.history, brandTeal),
              title: const Text('Clear sales history'),
              subtitle: const Text('Keeps your products'),
              onTap: () => _clearSales(context),
            ),
            const Divider(height: 1),
            ListTile(
              leading: _IconTile(Icons.delete_forever_outlined, cs.error),
              title: Text('Delete account', style: TextStyle(color: cs.error)),
              subtitle: const Text('Account, products, sales and backups'),
              onTap: () => _deleteAccount(context),
            ),
          ]),
          const _Section('About'),
          _Box(children: [
            ListTile(
              leading: const _IconTile(Icons.info_outline, brandTeal),
              title: const Text('About Tindatrack'),
              subtitle: const Text('Version 1.0.0'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _about(context),
            ),
          ]),
        ]);
      },
    );
  }
}

class _Section extends StatelessWidget {
  final String text;
  const _Section(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
        child: Text(text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
      );
}

class _Box extends StatelessWidget {
  final List<Widget> children;
  const _Box({required this.children});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(children: children),
    );
  }
}

/// A small colored square holding an icon, used at the start of list rows.
class _IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconTile(this.icon, this.color);

  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: color, size: 21),
      );
}