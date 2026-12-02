import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/validation/guest_validation_bloc.dart';
import '../bloc/validation/guest_validation_event.dart';
import '../bloc/validation/guest_validation_state.dart';
import '../../domain/repositories/guest_repository.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_status_bar.dart';

import '../../domain/entities/guest.dart';
import 'guest_validation_detail_page.dart';

class GuestValidationPage extends StatelessWidget {
  final int eventId;
  final String eventName;

  const GuestValidationPage({
    super.key,
    required this.eventId,
    required this.eventName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          GuestValidationBloc(repository: context.read<GuestRepository>())
            ..add(LoadPendingGuests(eventId)),
      child: AppStatusBar(
        child: Scaffold(
          backgroundColor: Colors.grey[50],
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  height: 56,
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 2, right: 20),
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
                          'Validasi Peserta',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: BlocConsumer<GuestValidationBloc, GuestValidationState>(
                    listener: (context, state) {
                      if (state is GuestValidationFailure) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(state.message),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    builder: (context, state) {
                      if (state is GuestValidationLoading) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (state is GuestValidationFailure) {
                        return RefreshIndicator(
                          onRefresh: () async {
                            context.read<GuestValidationBloc>().add(
                              LoadPendingGuests(eventId),
                            );
                          },
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: MediaQuery.of(context).size.height - 200,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      size: 48,
                                      color: Colors.red,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      state.message,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: () {
                                        context.read<GuestValidationBloc>().add(
                                          LoadPendingGuests(eventId),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Coba Lagi'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () async {
                          context.read<GuestValidationBloc>().add(
                            LoadPendingGuests(eventId),
                          );
                        },
                        child:
                            (state is PendingGuestsLoaded &&
                                state.guests.isEmpty)
                            ? LayoutBuilder(
                                builder: (context, constraints) {
                                  return SingleChildScrollView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: constraints.maxHeight,
                                      ),
                                      child: const Center(
                                        child: Text(
                                          'Tidak ada peserta yang perlu divalidasi',
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              )
                            : (state is PendingGuestsLoaded)
                            ? Builder(
                                builder: (context) {
                                  // Sort guests by ID ascending (oldest first)
                                  final sortedGuests = List<Guest>.from(
                                    state.guests,
                                  )..sort((a, b) => a.id.compareTo(b.id));

                                  return ListView.builder(
                                    padding: const EdgeInsets.all(16),
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    itemCount: sortedGuests.length,
                                    itemBuilder: (context, index) {
                                      final guest = sortedGuests[index];
                                      return _buildValidationCard(
                                        context,
                                        guest,
                                      );
                                    },
                                  );
                                },
                              )
                            : SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height:
                                      MediaQuery.of(context).size.height - 200,
                                  child: const Center(child: Text('')),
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
    );
  }

  Widget _buildValidationCard(BuildContext context, Guest guest) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Nama dan afiliasi
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    guest.fullName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${guest.category ?? 'Reguler'} - ${guest.affiliation}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[500],
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Tombol Validasi
            SizedBox(
              height: 36,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        // Reuse existing bloc to handle events/states if needed,
                        // or create new one? The detail page receives the bloc via context read?
                        // Actually, ValidasiDetailPage uses BlocConsumer on GuestValidationBloc.
                        // So we need to provide it.
                        value: context.read<GuestValidationBloc>(),
                        child: GuestValidationDetailPage(
                          guest: guest,
                          eventId: eventId,
                        ),
                      ),
                    ),
                  ).then((result) {
                    if (result == true && context.mounted) {
                      context.read<GuestValidationBloc>().add(
                        LoadPendingGuests(eventId),
                      );
                    }
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Validasi',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
