import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/checkin_bloc.dart';
import '../bloc/checkin_event.dart';
import '../bloc/checkin_state.dart';
import '../widgets/participant_attendance_card.dart';
import '../../../../core/widgets/staggered_list_item.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../../../../core/constants/breakpoints.dart';

/// Page displaying attendance list of event participants
class ParticipantsListPage extends StatelessWidget {
  final int eventId;
  final String eventName;

  const ParticipantsListPage({
    super.key,
    required this.eventId,
    required this.eventName,
  });

  void _onSearchChanged(BuildContext context, String query) {
    context.read<CheckinBloc>().add(
      SearchParticipantsEvent(
        eventId: eventId,
        query: query.isEmpty ? null : query,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchController = TextEditingController();
    // Initial load participants
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CheckinBloc>().add(
        SearchParticipantsEvent(eventId: eventId),
      );
    });

    return AppStatusBar(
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
                          'Daftar Kehadiran',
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
                // Content Area
                Expanded(
                  child: BlocBuilder<CheckinBloc, CheckinState>(
                    builder: (context, state) {
                      return RefreshIndicator(
                        onRefresh: () async {
                          context.read<CheckinBloc>().add(
                            SearchParticipantsEvent(
                              eventId: eventId,
                              query: searchController.text.isEmpty
                                  ? null
                                  : searchController.text,
                            ),
                          );
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(
                            left: 20,
                            right: 20,
                            top: 20,
                            bottom: 40,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Search Input - Same as manual search page
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: TextField(
                                  controller: searchController,
                                  onChanged: (query) =>
                                      _onSearchChanged(context, query),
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
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                  ),
                                ),
                              ),
                              // Search Results
                              _buildSearchResults(
                                context,
                                state,
                                searchController,
                              ),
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
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    CheckinState state,
    TextEditingController searchController,
  ) {
    if (state is CheckinLoading || state is CheckinProcessing) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state is ParticipantsError) {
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

    if (state is ParticipantsLoaded) {
      // Sort participants by fullName ascending
      final participants = List.from(state.participants)
        ..sort(
          (a, b) =>
              a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
        );
      final isSearching = state.searchQuery?.isNotEmpty ?? false;

      if (participants.isEmpty && !isSearching) {
        return Container(
          height: 200,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'Belum ada peserta',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tidak ada peserta terdaftar untuk event ini',
                style: TextStyle(color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      }

      if (participants.isEmpty && isSearching) {
        return Container(
          height: 200,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'Tidak ada hasil pencarian',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Coba gunakan kata kunci lain',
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
              children: participants.asMap().entries.map((entry) {
                final index = entry.key;
                final guest = entry.value;
                return StaggeredListItem(
                  index: index,
                  child: SizedBox(
                    width: (constraints.maxWidth - 12) / 2,
                    child: ParticipantAttendanceCard(guest: guest),
                  ),
                );
              }).toList(),
            );
          }

          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: participants.length,
            itemBuilder: (context, index) {
              final guest = participants[index];
              return StaggeredListItem(
                index: index,
                child: ParticipantAttendanceCard(guest: guest),
              );
            },
          );
        },
      );
    }

    // Initial state - show empty search prompt
    return Container(
      height: 200,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Cari peserta',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ketik nama peserta untuk memulai pencarian',
            style: TextStyle(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
