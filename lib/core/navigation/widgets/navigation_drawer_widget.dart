import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../constants/app_colors.dart';
import '../navigation_bloc.dart';
import '../navigation_event.dart';
import '../navigation_state.dart';
import '../../../features/auth/presentation/bloc/auth_event.dart';
import '../../../features/auth/presentation/bloc/auth_bloc.dart';

/// Sidebar navigation drawer for tablet layout
/// Displays menu items and logout option
class NavigationDrawerWidget extends StatelessWidget {
  const NavigationDrawerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 280,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Header with logo and app name
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 40, 24, 40),
              child: Row(
                children: [
                  Image.asset(
                    'lib/assets/images/logo.png',
                    width: 35,
                    height: 35,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'EventPass',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),

            // Main menu navigation items
            Padding(
              padding: const EdgeInsets.only(right: 16), // Only right padding
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'MENU UTAMA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[400],
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  BlocBuilder<NavigationBloc, NavigationState>(
                    builder: (context, state) {
                      return Column(
                        children: [
                          _buildDrawerItem(
                            context,
                            icon: Icons.home_rounded,
                            label: 'Beranda',
                            isSelected: state.selectedIndex == 0,
                            onTap: () => context.read<NavigationBloc>().add(
                              const NavigationTabChanged(0),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildDrawerItem(
                            context,
                            icon: Icons.bar_chart_rounded,
                            label: 'Laporan',
                            isSelected: state.selectedIndex == 1,
                            onTap: () => context.read<NavigationBloc>().add(
                              const NavigationTabChanged(1),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildDrawerItem(
                            context,
                            icon: Icons.person_rounded,
                            label: 'Akun Saya',
                            isSelected: state.selectedIndex == 2,
                            onTap: () => context.read<NavigationBloc>().add(
                              const NavigationTabChanged(2),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            // Divider separator
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
              child: Divider(color: Colors.grey[200], height: 1),
            ),

            // Logout menu item
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: _buildDrawerItem(
                context,
                icon: Icons.logout_rounded,
                label: 'Log Out',
                isSelected: false,
                isLogout: true,
                onTap: () => _showLogoutDialog(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds individual drawer menu item with selection state
  Widget _buildDrawerItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: isSelected
                    ? Colors.white
                    : (isLogout ? Colors.red : Colors.grey[600]),
              ),
              const SizedBox(width: 14),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : (isLogout ? Colors.red : Colors.grey[700]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows confirmation dialog for logout action
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(
            'Keluar',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.read<AuthBloc>().add(LogoutRequested());
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}
