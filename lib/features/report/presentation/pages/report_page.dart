import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/report_bloc.dart';
import '../bloc/report_event.dart';
import '../bloc/report_state.dart';
import '../widgets/report_card.dart';
import '../../../../core/widgets/staggered_list_item.dart';
import '../../../../core/constants/breakpoints.dart';
import '../../../../core/navigation/notifications.dart';
import '../../../../core/widgets/app_status_bar.dart';

class ReportPage extends StatelessWidget {
  const ReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Fetch reports if not loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportBloc>().add(FetchReports());
    });

    return AppStatusBar(
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        body: SafeArea(
          child: Column(
            children: [
              // Header Section (format AppBar)
              Container(
                width: double.infinity,
                height: 56, // Tinggi standar AppBar
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    if (MediaQuery.of(context).size.width >=
                        AppBreakpoints.tablet)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: IconButton(
                          icon: const Icon(Icons.menu),
                          onPressed: () {
                            DrawerNotification().dispatch(context);
                          },
                        ),
                      ),
                    const Text(
                      'Laporan Acara',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),

              // Content Area
              Expanded(
                child: BlocBuilder<ReportBloc, ReportState>(
                  builder: (context, state) {
                    if (state is ReportLoading) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state is ReportLoaded) {
                      if (state.reports.isEmpty) {
                        // Agar tetap bisa refresh meski kosong
                        return RefreshIndicator(
                          onRefresh: () async {
                            context.read<ReportBloc>().add(FetchReports());
                          },
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: MediaQuery.of(context).size.height * 0.6,
                              child: const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.analytics_outlined,
                                      size: 80,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 20),
                                    Text(
                                      'Belum Ada Laporan',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Belum ada laporan acara',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                      final sortedReports = state.reports.toList()
                        ..sort((a, b) => b.id.compareTo(a.id));
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final isTablet =
                              constraints.maxWidth >= AppBreakpoints.tablet;

                          if (isTablet) {
                            return RefreshIndicator(
                              onRefresh: () async {
                                context.read<ReportBloc>().add(FetchReports());
                              },
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  14,
                                  20,
                                  16,
                                ),
                                child: Wrap(
                                  spacing: 16,
                                  runSpacing: 0,
                                  children: sortedReports.asMap().entries.map((
                                    entry,
                                  ) {
                                    final index = entry.key;
                                    final report = entry.value;
                                    return StaggeredListItem(
                                      index: index,
                                      child: SizedBox(
                                        width: (constraints.maxWidth - 56) / 2,
                                        child: ReportCard(report: report),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            );
                          }

                          return RefreshIndicator(
                            onRefresh: () async {
                              context.read<ReportBloc>().add(FetchReports());
                            },
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                14,
                                20,
                                16,
                              ),
                              itemCount: sortedReports.length,
                              itemBuilder: (context, index) {
                                return StaggeredListItem(
                                  index: index,
                                  child: ReportCard(
                                    report: sortedReports[index],
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      );
                    } else if (state is ReportError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 80,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Gagal Memuat Laporan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.red[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                              ),
                              child: Text(
                                state.message,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton(
                              onPressed: () {
                                context.read<ReportBloc>().add(FetchReports());
                              },
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
