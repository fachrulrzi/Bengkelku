import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'order_history_screen.dart';
import 'booking_history_screen.dart';

class CustomerActivityScreen extends StatelessWidget {
  const CustomerActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Text('Aktivitas', style: TextStyle(color: AppColors.textPrimary)),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Servis Bengkel'),
              Tab(text: 'Marketplace'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            BookingHistoryScreen(),
            OrderHistoryScreen(),
          ],
        ),
      ),
    );
  }
}
