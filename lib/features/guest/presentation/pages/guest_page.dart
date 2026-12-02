import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/guest_bloc.dart';
import '../bloc/guest_event.dart';
import '../bloc/guest_state.dart';
import '../widgets/guest_card_widget.dart';
import '../../../../core/widgets/staggered_list_item.dart';
import '../../domain/entities/guest.dart';
import 'guest_add_page.dart';
import 'guest_edit_page.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../../../../core/constants/breakpoints.dart';
import '../../../../core/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../../../core/connectivity/presentation/bloc/connectivity_state.dart';
import '../bloc/validation/guest_validation_bloc.dart';
import '../bloc/validation/guest_validation_event.dart';
import '../bloc/validation/guest_validation_state.dart';
import '../../domain/repositories/guest_repository.dart';
import 'guest_validation_page.dart';

/// Page for managing event participants (guests)
/// Displays list of guests with actions for add, edit, delete, and QR generation
class GuestPage extends StatelessWidget {
  final int eventId;
  final String eventName;

  const GuestPage({super.key, required this.eventId, required this.eventName});

  @override
  Widget build(BuildContext context) {
    // Load guests on page load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadGuests(context);
    });

    return BlocProvider(
      create: (context) =>
          GuestValidationBloc(repository: context.read<GuestRepository>())
            ..add(LoadPendingGuests(eventId)),
      child: AppStatusBar(
        child: Scaffold(
          backgroundColor: Colors.grey[50],
          body: SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: Column(
                children: [
                  // Header Section
                  Container(
                    width: double.infinity,
                    height: 56,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 2, right: 10),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios_new,
                              color: AppColors.textPrimary,
                            ),
                            onPressed: () => Navigator.pop(context),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Kelola Peserta',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const Spacer(),
                          BlocBuilder<
                            GuestValidationBloc,
                            GuestValidationState
                          >(
                            builder: (context, state) {
                              int count = 0;
                              if (state is PendingGuestsLoaded) {
                                count = state.guests.length;
                              }
                              return Stack(
                                alignment: Alignment.center,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.notifications_outlined,
                                      color: AppColors.textPrimary,
                                      size: 28,
                                    ),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => GuestValidationPage(
                                            eventId: eventId,
                                            eventName: eventName,
                                          ),
                                        ),
                                      ).then((_) {
                                        if (context.mounted) {
                                          context
                                              .read<GuestValidationBloc>()
                                              .add(LoadPendingGuests(eventId));
                                          _loadGuests(
                                            context,
                                            forceRefresh: true,
                                          );
                                        }
                                      });
                                    },
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                  if (count > 0)
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        child: Text(
                                          '$count',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Content Area
                  Expanded(
                    child: BlocConsumer<GuestBloc, GuestState>(
                      listenWhen: (previous, current) {
                        return current is GuestDeleted ||
                            current is QrGenerationFailed ||
                            current is GuestError;
                      },
                      buildWhen: (previous, current) {
                        return current is GuestLoading ||
                            current is GuestLoaded ||
                            current is GuestError;
                      },
                      listener: (context, state) {
                        if (state is GuestDeleted) {
                          _loadGuests(context, forceRefresh: true);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Peserta berhasil dihapus'),
                              backgroundColor: Colors.green,
                              duration: Duration(seconds: 3),
                            ),
                          );
                        } else if (state is QrGenerationFailed) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error QR: ${state.message}'),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        } else if (state is GuestError) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: ${state.message}'),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                      builder: (context, state) {
                        return RefreshIndicator(
                          onRefresh: () async {
                            _loadGuests(context, forceRefresh: true);
                          },
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(
                              left: 20,
                              right: 20,
                              top: 20,
                              bottom: 20,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Action buttons row
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            context.read<GuestBloc>().add(
                                              GenerateAllEventQrs(
                                                context: context,
                                                eventId: eventId,
                                                eventName: eventName,
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.qr_code,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Download QR',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.primary,
                                            side: BorderSide(
                                              color: AppColors.primary
                                                  .withOpacity(0.3),
                                            ),
                                            backgroundColor: AppColors.primary
                                                .withOpacity(0.05),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            textStyle: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () {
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
                                            _navigateToAddGuest(context);
                                          },
                                          icon: const Icon(
                                            Icons.person_add,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Tambah Peserta',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            textStyle: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Search field
                                Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  child: TextField(
                                    decoration: InputDecoration(
                                      hintText: 'Cari nama peserta...',
                                      hintStyle: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 16,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.search,
                                        color: Colors.grey[400],
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Colors.grey[300]!,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Colors.grey[300]!,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: AppColors.primary,
                                          width: 2,
                                        ),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 16,
                                          ),
                                    ),
                                    onChanged: (value) {
                                      // Trigger search through BLoC
                                      context.read<GuestBloc>().add(
                                        SearchGuests(query: value),
                                      );
                                    },
                                  ),
                                ),
                                // Guest List
                                _buildGuestList(context, state),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadGuests(
    BuildContext context, {
    bool forceRefresh = false,
  }) async {
    // Load event participants with caching support
    if (context.mounted) {
      context.read<GuestBloc>().add(
        LoadEventParticipants(eventId: eventId, forceRefresh: forceRefresh),
      );
    }
  }

  Future<void> _navigateToAddGuest(BuildContext context) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            GuestAddPage(eventId: eventId, eventName: eventName),
      ),
    );

    if (result == true && context.mounted) {
      _loadGuests(context, forceRefresh: true);
    }
  }

  Future<void> _navigateToEditGuest(BuildContext context, Guest guest) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            GuestEditPage(eventId: eventId, eventName: eventName, guest: guest),
      ),
    );

    if (result == true && context.mounted) {
      _loadGuests(context, forceRefresh: true);
    }
  }

  Widget _buildGuestList(BuildContext context, GuestState state) {
    if (state is GuestLoading) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state is GuestError) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Gagal memuat data peserta',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.message,
              style: TextStyle(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (state is GuestLoaded) {
      // Sort guests by fullName ascending
      final guests = List<Guest>.from(state.displayedGuests)
        ..sort(
          (a, b) =>
              a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
        );

      if (guests.isEmpty) {
        // Show different message based on search state
        final isSearching = state.searchQuery.isNotEmpty;
        return Container(
          height: 200,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSearching ? Icons.search_off : Icons.people_outline,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                isSearching ? 'Tidak ada hasil pencarian' : 'Belum ada peserta',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isSearching
                    ? 'Coba ubah kata kunci pencarian'
                    : 'Tambahkan peserta pertama untuk event ini',
                style: TextStyle(color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= AppBreakpoints.tablet;

          if (isTablet) {
            return Wrap(
              spacing: 12,
              runSpacing: 0,
              children: guests.asMap().entries.map((entry) {
                final index = entry.key;
                final guest = entry.value;
                return StaggeredListItem(
                  index: index,
                  child: SizedBox(
                    width: (constraints.maxWidth - 12) / 2,
                    child: GuestCardWidget(
                      guest: guest,
                      onTap: () {
                        final connectivityState = context
                            .read<ConnectivityBloc>()
                            .state;
                        if (connectivityState is ConnectivityOffline) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Fitur ini tidak tersedia dalam mode offline',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }
                        _navigateToEditGuest(context, guest);
                      },
                      onDelete: (guestId) {
                        final connectivityState = context
                            .read<ConnectivityBloc>()
                            .state;
                        if (connectivityState is ConnectivityOffline) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Fitur ini tidak tersedia dalam mode offline',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }
                        context.read<GuestBloc>().add(
                          DeleteGuestRequested(id: guestId),
                        );
                      },
                      onQrPressed: () {
                        context.read<GuestBloc>().add(
                          GenerateIndividualQr(
                            context: context,
                            guestId: guest.id,
                            guestName: guest.fullName,
                            activeEventId: eventId,
                            eventName: eventName,
                            showShareDialog: true,
                          ),
                        );
                      },
                    ),
                  ),
                );
              }).toList(),
            );
          }

          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: guests.length,
            itemBuilder: (context, index) {
              final guest = guests[index];
              return StaggeredListItem(
                index: index,
                child: GuestCardWidget(
                  guest: guest,
                  onTap: () {
                    final connectivityState = context
                        .read<ConnectivityBloc>()
                        .state;
                    if (connectivityState is ConnectivityOffline) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Fitur ini tidak tersedia dalam mode offline',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    _navigateToEditGuest(context, guest);
                  },
                  onDelete: (guestId) {
                    final connectivityState = context
                        .read<ConnectivityBloc>()
                        .state;
                    if (connectivityState is ConnectivityOffline) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Fitur ini tidak tersedia dalam mode offline',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    context.read<GuestBloc>().add(
                      DeleteGuestRequested(id: guestId),
                    );
                  },
                  onQrPressed: () {
                    context.read<GuestBloc>().add(
                      GenerateIndividualQr(
                        context: context,
                        guestId: guest.id,
                        guestName: guest.fullName,
                        activeEventId: eventId,
                        eventName: eventName,
                        showShareDialog: true,
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      );
    }

    return const SizedBox();
  }
}
