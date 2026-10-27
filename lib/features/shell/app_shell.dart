import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../catalog/box_finder_screen.dart';
import '../home/home_screen.dart';
import '../inventory/inventory_screen.dart';
import '../order/order_list_screen.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bootstrapProvider);
    final tab = ref.watch(shellTabProvider);
    final session = ref.watch(activeSessionProvider).asData?.value;
    final orderCount = ref.watch(orderLinesProvider).maybeWhen(
          data: (lines) => lines.length,
          orElse: () => 0,
        );

    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [
          HomeScreen(),
          InventoryScreen(),
          OrderListScreen(embeddedInShell: true),
          BoxFinderScreen(embeddedInShell: true),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) =>
            ref.read(shellTabProvider.notifier).state = index,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: StringsSv.tabArticles,
          ),
          NavigationDestination(
            icon: session == null
                ? const Icon(Icons.checklist_outlined)
                : Badge(
                    child: const Icon(Icons.checklist_outlined),
                  ),
            selectedIcon: session == null
                ? const Icon(Icons.checklist)
                : Badge(
                    child: const Icon(Icons.checklist),
                  ),
            label: StringsSv.tabInventory,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: orderCount > 0,
              label: Text('$orderCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: orderCount > 0,
              label: Text('$orderCount'),
              child: const Icon(Icons.shopping_cart),
            ),
            label: StringsSv.tabOrder,
          ),
          const NavigationDestination(
            icon: Icon(Icons.straighten_outlined),
            selectedIcon: Icon(Icons.straighten),
            label: StringsSv.tabBoxFinder,
          ),
        ],
      ),
    );
  }
}
