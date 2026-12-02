import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/event_bloc.dart';
import '../bloc/event_event.dart';
import '../bloc/event_state.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../widgets/event_form_widgets.dart';
import '../../domain/entities/event.dart';

/// Page for editing an existing event
/// Pre-populates form with current event data
class EditEventPage extends StatelessWidget {
  final Event event;

  const EditEventPage({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final nameController = TextEditingController(text: event.name);
    final locationController = TextEditingController(text: event.location);
    final descriptionController = TextEditingController(
      text: event.description,
    );
    final dateController = TextEditingController(text: event.date);
    final timeController = TextEditingController(text: event.time);
    final tokenController = TextEditingController(text: event.token);

    return AppStatusBar(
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
                        'Edit Acara',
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
                child: BlocConsumer<EventBloc, EventState>(
                  listener: (context, state) {
                    if (state is EventUpdated) {
                      Navigator.pop(context);
                    } else if (state is EventError) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: AppColors.error,
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  },
                  builder: (context, state) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 20,
                        bottom: 40,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Nama Acara
                          const LabelField('NAMA ACARA'),
                          const SizedBox(height: 8),
                          CustomTextField(
                            controller: nameController,
                            hintText: 'Nama Acara',
                            enabled: state is! EventUpdating,
                          ),
                          const SizedBox(height: 20),

                          // Tanggal dan Jam
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const LabelField('TANGGAL'),
                                    const SizedBox(height: 8),
                                    DatePickerField(
                                      controller: dateController,
                                      contextParent: context,
                                      enabled: state is! EventUpdating,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const LabelField('JAM'),
                                    const SizedBox(height: 8),
                                    TimePickerField(
                                      controller: timeController,
                                      contextParent: context,
                                      enabled: state is! EventUpdating,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Lokasi
                          const LabelField('LOKASI'),
                          const SizedBox(height: 8),
                          CustomTextField(
                            controller: locationController,
                            hintText: 'Nama Gedung/Hotel',
                            prefixIcon: Icons.location_on_outlined,
                            enabled: state is! EventUpdating,
                          ),
                          const SizedBox(height: 20),

                          // Deskripsi
                          const LabelField('DESKRIPSI SINGKAT', optional: true),
                          const SizedBox(height: 8),
                          CustomTextField(
                            controller: descriptionController,
                            hintText: 'Deskripsi singkat acara...',
                            maxLines: 5,
                            enabled: state is! EventUpdating,
                          ),
                          const SizedBox(height: 20),

                          // Token (Disabled for editing or Enabled? Assuming Enabled for now to generate distinct token if needed)
                          const LabelField('TOKEN EVENT'),
                          const SizedBox(height: 8),
                          CustomTextField(
                            controller: tokenController,
                            hintText: 'Token Event',
                            enabled: state is! EventUpdating,
                          ),
                          const SizedBox(height: 40),

                          // Submit Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: state is EventUpdating
                                  ? null
                                  : () {
                                      _updateEvent(
                                        context,
                                        nameController,
                                        locationController,
                                        descriptionController,
                                        dateController,
                                        timeController,
                                        tokenController,
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.grey[300],
                                disabledForegroundColor: Colors.grey[600],
                                minimumSize: const Size(double.infinity, 48),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: state is EventUpdating
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : const Text(
                                      'Perbarui Acara',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _updateEvent(
    BuildContext context,
    TextEditingController nameController,
    TextEditingController locationController,
    TextEditingController descriptionController,
    TextEditingController dateController,
    TextEditingController timeController,
    TextEditingController tokenController,
  ) {
    // Validasi input
    final name = nameController.text.trim();
    final location = locationController.text.trim();
    final description = descriptionController.text.trim();
    final date = dateController.text.trim();
    final time = timeController.text.trim();
    final token = tokenController.text.trim();

    if (name.isEmpty ||
        location.isEmpty ||
        date.isEmpty ||
        time.isEmpty ||
        token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap isi semua field yang wajib!'),
          backgroundColor: AppColors.error,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    context.read<EventBloc>().add(
      UpdateEventRequested(
        id: event.id,
        name: name,
        description: description,
        location: location,
        date: date,
        time: time,
        token: token,
      ),
    );
  }
}
