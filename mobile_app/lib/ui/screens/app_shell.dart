import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state_provider.dart';
import 'banks/bank_directory_screen.dart';
import 'dashboard/profile_dashboard_screen.dart';
import 'emi/emi_calculator_screen.dart';
import 'home/home_dashboard_screen.dart';
import 'loans/loan_categories_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static const _screens = [
    HomeDashboardScreen(),
    BankDirectoryScreen(),
    LoanCategoriesScreen(),
    EmiCalculatorScreen(),
    ProfileDashboardScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final tab = context.watch<AppStateProvider>().currentTab;

    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => context.read<AppStateProvider>().setTab(i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(Icons.account_balance_rounded),
            label: 'Banks',
          ),
          NavigationDestination(
            icon: Icon(Icons.compare_arrows_rounded),
            selectedIcon: Icon(Icons.compare_arrows_rounded),
            label: 'Loans',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate_rounded),
            label: 'EMI',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
