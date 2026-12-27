import 'package:flutter/material.dart';

import '../theme.dart';
import 'customers.dart';
import 'dashboard.dart';
import 'report.dart';
import 'services.dart';
import 'vehicles.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: [
          DashboardScreen(onTab: (i) => setState(() => _i = i)),
          const ServiceListScreen(),
          const CustomerListScreen(),
          const VehicleListScreen(),
          const ReportScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined, color: C.muted),
            selectedIcon: Icon(Icons.dashboard_rounded, color: C.orange),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_circle_outlined, color: C.muted),
            selectedIcon: Icon(Icons.build_circle_rounded, color: C.orange),
            label: 'Servis',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded, color: C.muted),
            selectedIcon: Icon(Icons.people_rounded, color: C.orange),
            label: 'Pelanggan',
          ),
          NavigationDestination(
            icon: Icon(Icons.two_wheeler_outlined, color: C.muted),
            selectedIcon: Icon(Icons.two_wheeler_rounded, color: C.orange),
            label: 'Motor',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined, color: C.muted),
            selectedIcon: Icon(Icons.bar_chart_rounded, color: C.orange),
            label: 'Laporan',
          ),
        ],
      ),
    );
  }
}
