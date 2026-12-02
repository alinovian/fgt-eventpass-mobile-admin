import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/event_bloc.dart';
import '../bloc/event_event.dart';
import '../bloc/event_state.dart';
import '../widgets/event_card.dart';
import '../../../../core/widgets/staggered_list_item.dart';
import '../../domain/entities/event.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/breakpoints.dart';
import '../../../../core/navigation/notifications.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../guest/presentation/pages/guest_page.dart';
import '../../../checkin/presentation/pages/checkin_scanner_page.dart';
import '../../../../core/connectivity/presentation/widgets/connectivity_indicator.dart';
import '../../../../core/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../../../core/connectivity/presentation/bloc/connectivity_state.dart';
import 'create_event_page.dart';
import '../../../../core/sync/presentation/widgets/sync_indicator.dart';

/// Main dashboard page displaying all user events
/// Provides event list with actions for manage and scan
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Load events only if not already loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final eventState = context.read<EventBloc>().state;
      if (eventState is! EventLoaded) {
        context.read<EventBloc>().add(LoadEvents());
      }
    });
    return AppStatusBar(
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        body: SafeArea(
          child: Column(
            children: [
              // Header Section
              Container(
                width: double.infinity,
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, authState) {
                          String userName = 'User';
                          if (authState is AuthAuthenticated) {
                            userName = authState.user.name;
                          }

                          final isTablet =
                              MediaQuery.of(context).size.width >=
                              AppBreakpoints.tablet;

                          if (isTablet) {
                            return Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.menu),
                                  onPressed: () {
                                    DrawerNotification().dispatch(context);
                                  },
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Selamat Datang,',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[500],
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    Text(
                                      userName,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Row(
                                  children: [
                                    const ConnectivityIndicator(),
                                    const SizedBox(width: 8),
                                    const SyncIndicator(),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: () {
                                        final connectivityState = context
                                            .read<ConnectivityBloc>()
                                            .state;
                                        if (connectivityState
                                            is ConnectivityOffline) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Fitur ini tidak tersedia dalam mode offline',
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                          return;
                                        }
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const CreateEventPage(),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.add,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              'Buat Acara',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          }

                          // Mobile Layout
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selamat Datang,',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[500],
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const ConnectivityIndicator(),
                                      const SizedBox(width: 8),
                                      const SyncIndicator(),
                                    ],
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      final connectivityState = context
                                          .read<ConnectivityBloc>()
                                          .state;
                                      if (connectivityState
                                          is ConnectivityOffline) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Fitur ini tidak tersedia dalam mode offline',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const CreateEventPage(),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.add,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Buat Acara',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // Content Area
              Expanded(
                child: BlocListener<EventBloc, EventState>(
                  listener: (context, state) {
                    if (state is EventDeleted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Acara berhasil dihapus!'),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 3),
                        ),
                      );
                    } else if (state is EventUpdated) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Acara berhasil diperbarui!'),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 3),
                        ),
                      );
                    }
                  },
                  child: RefreshIndicator(
                    onRefresh: () async {
                      context.read<EventBloc>().add(LoadEvents());
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.only(top: 14, bottom: 13),
                            child: Text(
                              'DAFTAR ACARA ANDA',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[400],
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          BlocBuilder<EventBloc, EventState>(
                            builder: (context, state) {
                              List<Event>? events;
                              if (state is EventLoaded) {
                                events = state.events;
                              } else if (state is EventError) {
                                events = state.events;
                              } else if (state is EventCreating) {
                                events = state.events;
                              } else if (state is EventUpdating) {
                                events = state.events;
                              }

                              if (events != null) {
                                if (events.isEmpty) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(40),
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.event_outlined,
                                            color: Colors.grey[300],
                                            size: 64,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'Belum ada acara',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Buat acara pertama Anda untuk memulai',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey[500],
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }

                                final sortedEvents = events.toList()
                                  ..sort((a, b) => b.id.compareTo(a.id));

                                return LayoutBuilder(
                                  builder: (context, constraints) {
                                    final isTablet =
                                        constraints.maxWidth >=
                                        AppBreakpoints.tablet;

                                    if (isTablet) {
                                      return Wrap(
                                        spacing: 20,
                                        runSpacing: 0,
                                        children: sortedEvents.asMap().entries.map((
                                          entry,
                                        ) {
                                          final index = entry.key;
                                          final event = entry.value;
                                          return StaggeredListItem(
                                            index: index,
                                            child: SizedBox(
                                              width:
                                                  (constraints.maxWidth - 20) /
                                                  2,
                                              child: EventCard(
                                                key: ValueKey(
                                                  '${event.id}_${state.hashCode}',
                                                ),
                                                event: event,
                                                onManageGuests: () async {
                                                  await Navigator.of(
                                                    context,
                                                  ).push(
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          GuestPage(
                                                            eventId: event.id,
                                                            eventName:
                                                                event.name,
                                                          ),
                                                    ),
                                                  );
                                                  if (context.mounted) {
                                                    context
                                                        .read<EventBloc>()
                                                        .add(RefreshEvents());
                                                  }
                                                },
                                                onStartScan: () async {
                                                  await Navigator.of(
                                                    context,
                                                  ).push(
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          CheckinScannerPage(
                                                            eventId: event.id,
                                                            eventName:
                                                                event.name,
                                                          ),
                                                    ),
                                                  );
                                                  if (context.mounted) {
                                                    context
                                                        .read<EventBloc>()
                                                        .add(RefreshEvents());
                                                  }
                                                },
                                                onDelete: () {
                                                  final connectivityState =
                                                      context
                                                          .read<
                                                            ConnectivityBloc
                                                          >()
                                                          .state;
                                                  if (connectivityState
                                                      is ConnectivityOffline) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Fitur ini tidak tersedia dalam mode offline',
                                                        ),
                                                        backgroundColor:
                                                            Colors.red,
                                                      ),
                                                    );
                                                    return;
                                                  }
                                                  _showDeleteConfirmation(
                                                    context,
                                                    event,
                                                  );
                                                },
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      );
                                    }

                                    return Column(
                                      children: sortedEvents.asMap().entries.map((
                                        entry,
                                      ) {
                                        final index = entry.key;
                                        final event = entry.value;
                                        return StaggeredListItem(
                                          index: index,
                                          child: EventCard(
                                            key: ValueKey(
                                              '${event.id}_${state.hashCode}',
                                            ),
                                            event: event,
                                            onManageGuests: () async {
                                              await Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      GuestPage(
                                                        eventId: event.id,
                                                        eventName: event.name,
                                                      ),
                                                ),
                                              );
                                              if (context.mounted) {
                                                context.read<EventBloc>().add(
                                                  RefreshEvents(),
                                                );
                                              }
                                            },
                                            onStartScan: () async {
                                              await Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      CheckinScannerPage(
                                                        eventId: event.id,
                                                        eventName: event.name,
                                                      ),
                                                ),
                                              );
                                              if (context.mounted) {
                                                context.read<EventBloc>().add(
                                                  RefreshEvents(),
                                                );
                                              }
                                            },
                                            onDelete: () {
                                              final connectivityState = context
                                                  .read<ConnectivityBloc>()
                                                  .state;
                                              if (connectivityState
                                                  is ConnectivityOffline) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Fitur ini tidak tersedia dalam mode offline',
                                                    ),
                                                    backgroundColor: Colors.red,
                                                  ),
                                                );
                                                return;
                                              }
                                              _showDeleteConfirmation(
                                                context,
                                                event,
                                              );
                                            },
                                          ),
                                        );
                                      }).toList(),
                                    );
                                  },
                                );
                              } else if (state is EventLoading) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(40),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              } else if (state is EventError) {
                                return Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40),
                                    child: Column(
                                      children: [
                                        Icon(
                                          state.message.contains(
                                                'Session expired',
                                              )
                                              ? Icons.lock_outline
                                              : Icons.error_outline,
                                          color:
                                              state.message.contains(
                                                'Session expired',
                                              )
                                              ? Colors.orange[300]
                                              : Colors.red[300],
                                          size: 48,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          state.message.contains(
                                                'Session expired',
                                              )
                                              ? 'Sesi berakhir'
                                              : 'Terjadi kesalahan',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          state.message,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[600],
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton(
                                          onPressed: () {
                                            if (state.message.contains(
                                              'Session expired',
                                            )) {
                                              context.read<AuthBloc>().add(
                                                LogoutRequested(),
                                              );
                                            } else {
                                              context.read<EventBloc>().add(
                                                LoadEvents(),
                                              );
                                            }
                                          },
                                          child: Text(
                                            state.message.contains(
                                                  'Session expired',
                                                )
                                                ? 'Login Ulang'
                                                : 'Coba Lagi',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }

                              return const SizedBox.shrink();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Event event) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(
            'Konfirmasi Hapus',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Yakin ingin menghapus acara "${event.name}"?\n\nSemua data peserta dan tiket terkait akan ikut terhapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.read<EventBloc>().add(
                  DeleteEventRequested(id: event.id),
                );
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }
}
