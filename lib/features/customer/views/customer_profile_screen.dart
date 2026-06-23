import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/views/login_screen.dart';
import '../viewmodels/customer_profile_viewmodel.dart';
import 'add_vehicle_screen.dart';
import 'edit_profile_screen.dart';
import 'saved_addresses_screen.dart';
import 'edit_vehicle_screen.dart';
import 'order_history_screen.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomerProfileViewModel>().fetchVehicles();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer2<AuthViewModel, CustomerProfileViewModel>(
        builder: (context, authViewModel, profileViewModel, child) {
          final user = authViewModel.currentUser;

          return SingleChildScrollView(
            child: Column(
              children: [
                // Header Section
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(top: 60, bottom: 40, left: 24, right: 24),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2B3A4A), // Dark blue header color from mockup
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(0),
                      bottomRight: Radius.circular(0), // Looks relatively flat or slightly rounded in the mockup, maybe no radius. Let's make it flat for now.
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24, width: 3),
                          image: const DecorationImage(
                            // Placeholder avatar for the demo
                            image: NetworkImage('https://api.dicebear.com/7.x/avataaars/png?seed=Felix'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        user?.name ?? 'User Demo',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // My Garage Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'My Garage',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const AddVehicleScreen(),
                                ),
                              ).then((_) {
                                context.read<CustomerProfileViewModel>().fetchVehicles();
                              });
                            },
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Vehicle'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Vehicle List
                      if (profileViewModel.isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (profileViewModel.vehicles.isEmpty)
                        const Text('Belum ada kendaraan di garasi.')
                      else
                        ...profileViewModel.vehicles.map((vehicle) => Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      vehicle.type == 'motor' ? Icons.motorcycle_outlined : Icons.directions_car_outlined,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              '${vehicle.brand} ${vehicle.model}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            if (vehicle.status == 'Active')
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.green.shade50,
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  'Active',
                                                  style: TextStyle(
                                                    color: Colors.green.shade700,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${vehicle.year} • ${vehicle.licensePlate}',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                                    onSelected: (value) async {
                                      if (value == 'edit') {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => EditVehicleScreen(vehicle: vehicle),
                                          ),
                                        ).then((_) {
                                          if (context.mounted) {
                                            context.read<CustomerProfileViewModel>().fetchVehicles();
                                          }
                                        });
                                      } else if (value == 'delete') {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text('Hapus Kendaraan'),
                                            content: const Text('Apakah Anda yakin ingin menghapus kendaraan ini dari garasi?'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, false),
                                                child: const Text('Batal'),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, true),
                                                style: TextButton.styleFrom(foregroundColor: Colors.red),
                                                child: const Text('Hapus'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true && context.mounted) {
                                          await context.read<CustomerProfileViewModel>().deleteVehicle(vehicle.id);
                                        }
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit_outlined, size: 18),
                                            SizedBox(width: 8),
                                            Text('Edit'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                            SizedBox(width: 8),
                                            Text('Hapus', style: TextStyle(color: Colors.red)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            )),

                      const SizedBox(height: 24),

                      // Menu Items
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _buildMenuItem(
                              icon: Icons.person_outline,
                              title: 'Edit Profile',
                              iconBgColor: AppColors.background,
                              iconColor: AppColors.textPrimary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const EditProfileScreen(),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, indent: 64, endIndent: 16),
                            _buildMenuItem(
                              icon: Icons.location_on_outlined,
                              title: 'Saved Addresses',
                              iconBgColor: Colors.green.shade50,
                              iconColor: Colors.green,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const SavedAddressesScreen(),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, indent: 64, endIndent: 16),
                            _buildMenuItem(
                              icon: Icons.history_outlined,
                              title: 'Order History',
                              iconBgColor: Colors.blue.shade50,
                              iconColor: Colors.blue,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const OrderHistoryScreen(),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, indent: 64, endIndent: 16),
                            _buildMenuItem(
                              icon: Icons.notifications_none_outlined,
                              title: 'Notifications',
                              iconBgColor: Colors.orange.shade50,
                              iconColor: Colors.orange,
                              onTap: () {},
                            ),
                            const Divider(height: 1, indent: 64, endIndent: 16),
                            _buildMenuItem(
                              icon: Icons.shield_outlined,
                              title: 'Privacy & Security',
                              iconBgColor: AppColors.background,
                              iconColor: AppColors.textPrimary,
                              onTap: () {},
                            ),
                            const Divider(height: 1, indent: 64, endIndent: 16),
                            _buildMenuItem(
                              icon: Icons.help_outline,
                              title: 'Help & Support',
                              iconBgColor: Colors.yellow.shade100,
                              iconColor: Colors.orange.shade700,
                              onTap: () {},
                            ),
                            const Divider(height: 1, indent: 64, endIndent: 16),
                            _buildMenuItem(
                              icon: Icons.logout,
                              title: 'Logout',
                              titleColor: Colors.red,
                              iconBgColor: Colors.red.shade50,
                              iconColor: Colors.red,
                              onTap: () async {
                                await context.read<AuthViewModel>().signOut();
                                if (context.mounted) {
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                                    (route) => false,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Version Info
                      const Center(
                        child: Column(
                          children: [
                            Text(
                              'Bengkelin v1.0.0',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            SizedBox(height: 4),
                            Text(
                              '© 2026 Bengkelin. All rights reserved.',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: const Color(0xFF2B3A4A),
        child: const Icon(Icons.priority_high, color: Colors.white),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    Color? titleColor,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconBgColor,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: titleColor ?? AppColors.textPrimary,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}
