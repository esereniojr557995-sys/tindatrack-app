import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tindatrack/screens/inventory_page.dart';
import 'package:tindatrack/screens/logs_page.dart';
import 'package:tindatrack/screens/settings_page.dart';
import 'package:tindatrack/screens/summary_page.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';
import 'package:tindatrack/widgets/brand.dart';
import 'package:tindatrack/widgets/dialogs.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _header(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return GradientCard(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 22),
      child: ListenableBuilder(
        listenable: Listenable.merge([settings, store]),
        builder: (_, _) {
          final revenue = store.today.fold<double>(0, (a, s) => a + s.total);
          final name = settings.ownerName.trim();
          final first = name.isEmpty ? '' : name.split(' ').first;
          return Row(children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(first.isEmpty ? _greeting() : '${_greeting()}, $first',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                Text(settings.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3)),
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Today',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
              Text(peso(revenue),
                  style: const TextStyle(
                      color: marigold, fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Column(children: [
          _header(context),
          Expanded(
            child: IndexedStack(
                index: tab,
                children: const [
                  InventoryPage(),
                  SummaryPage(),
                  LogsPage(),
                  SettingsPage(),
                ]),
          ),
        ]),
      ),
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: () => productDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Add product'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Inventory'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Sales'),
          NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'Logs'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }
}