import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/event/presentation/pages/dashboard_page.dart';
import '../../features/report/presentation/pages/report_page.dart';
import '../../features/account/presentation/pages/account_page.dart';
import '../constants/app_colors.dart';
import '../constants/breakpoints.dart';
import '../widgets/app_status_bar.dart';
import 'navigation_bloc.dart';
import 'navigation_event.dart';
import 'navigation_state.dart';
import 'widgets/navigation_drawer_widget.dart';
import 'notifications.dart';

/// Main navigation wrapper with responsive layout
/// Displays bottom navigation on mobile, drawer navigation on tablet
class MainNavigationWrapper extends StatelessWidget {
  const MainNavigationWrapper({super.key});

  /// List of pages for navigation
  final List<Widget> _pages = const [
    DashboardPage(),
    ReportPage(),
    AccountPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return AppStatusBar(
      child: BlocProvider(
        create: (_) => NavigationBloc(),
        child: BlocBuilder<NavigationBloc, NavigationState>(
          builder: (context, state) {
            // Determine device type for responsive layout
            final isTablet =
                MediaQuery.of(context).size.width >= AppBreakpoints.tablet;

            return Scaffold(
              // Enable drawer on tablet layout only
              drawer: isTablet ? const NavigationDrawerWidget() : null,
              body: Builder(
                builder: (context) {
                  // Handle drawer open notifications
                  return NotificationListener<DrawerNotification>(
                    onNotification: (notification) {
                      Scaffold.of(context).openDrawer();
                      return true;
                    },
                    child: IndexedStack(
                      index: state.selectedIndex,
                      children: _pages,
                    ),
                  );
                },
              ),
              // Show bottom navigation on mobile only
              bottomNavigationBar: isTablet
                  ? null
                  : Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, -5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            splashFactory: NoSplash.splashFactory,
                            highlightColor: Colors.transparent,
                            splashColor: Colors.transparent,
                          ),
                          child: BottomNavigationBar(
                            currentIndex: state.selectedIndex,
                            onTap: (index) {
                              context.read<NavigationBloc>().add(
                                NavigationTabChanged(index),
                              );
                            },
                            type: BottomNavigationBarType.fixed,
                            backgroundColor: Colors.white,
                            selectedItemColor: AppColors.primary,
                            unselectedItemColor: Colors.grey[400],
                            selectedLabelStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            unselectedLabelStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            items: const [
                              BottomNavigationBarItem(
                                icon: Icon(Icons.home_outlined),
                                activeIcon: Icon(Icons.home),
                                label: 'Beranda',
                              ),
                              BottomNavigationBarItem(
                                icon: Icon(Icons.bar_chart_outlined),
                                activeIcon: Icon(Icons.bar_chart),
                                label: 'Laporan',
                              ),
                              BottomNavigationBarItem(
                                icon: Icon(Icons.person_outline),
                                activeIcon: Icon(Icons.person),
                                label: 'Akun',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            );
          },
        ),
      ),
    );
  }
}
