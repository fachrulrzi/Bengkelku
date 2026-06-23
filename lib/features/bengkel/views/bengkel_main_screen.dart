import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../viewmodels/bengkel_dashboard_viewmodel.dart';
import 'bengkel_dashboard_screen.dart';
import 'bengkel_inventory_screen.dart';
import 'bengkel_orders_screen.dart';
import 'bengkel_mechanics_screen.dart';
import 'bengkel_profile_screen.dart';

class BengkelMainScreen extends StatefulWidget {
  const BengkelMainScreen({super.key});

  @override
  State<BengkelMainScreen> createState() => _BengkelMainScreenState();
}

class _BengkelMainScreenState extends State<BengkelMainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const BengkelDashboardScreen(),
    const BengkelOrdersScreen(),
    const BengkelMechanicsScreen(),
    const BengkelInventoryScreen(),
    const BengkelProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BengkelDashboardViewModel>().fetchBengkelStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BengkelDashboardViewModel>(
      builder: (context, viewModel, child) {
        final isVerified =
            viewModel.status == 'diterima' || viewModel.status == 'active';

        return Scaffold(
          body: _screens[_selectedIndex],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              // Tab Profil (index 4) selalu bisa diakses meski belum verified
              if (!isVerified && index != 0 && index != 4) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Akun belum terverifikasi. Selesaikan verifikasi terlebih dahulu.',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              setState(() {
                _selectedIndex = index;
              });
            },
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textSecondary,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long),
                label: 'Pesanan',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.people_outline),
                activeIcon: Icon(Icons.people),
                label: 'Mekanik',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.inventory_2_outlined),
                activeIcon: Icon(Icons.inventory),
                label: 'Inventori',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: 'Profil',
              ),
            ],
          ),
        );
      },
    );
  }
}
