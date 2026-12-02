import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../../../category/presentation/bloc/category_bloc.dart';
import '../../../category/presentation/bloc/category_event.dart';
import '../../../category/presentation/bloc/category_state.dart';
import '../../domain/entities/guest.dart';
import '../bloc/validation/guest_validation_bloc.dart';
import '../bloc/validation/guest_validation_event.dart';
import '../bloc/validation/guest_validation_state.dart';
import '../../../event/presentation/widgets/event_form_widgets.dart';

class GuestValidationDetailPage extends StatefulWidget {
  final Guest guest;
  final int eventId;

  const GuestValidationDetailPage({
    super.key,
    required this.guest,
    required this.eventId,
  });

  @override
  State<GuestValidationDetailPage> createState() =>
      _GuestValidationDetailPageState();
}

class _GuestValidationDetailPageState extends State<GuestValidationDetailPage> {
  int? _selectedCategoryId;
  String? _selectedCategoryName;

  @override
  void initState() {
    super.initState();
    // Ensure categories are loaded
    context.read<CategoryBloc>().add(const LoadCategories());
  }

  @override
  Widget build(BuildContext context) {
    return AppStatusBar(
      child: Scaffold(
        backgroundColor: Colors.grey[50], // Match GuestAddPage background
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: BlocConsumer<GuestValidationBloc, GuestValidationState>(
                  listener: (context, state) {
                    if (state is GuestValidationActionSuccess) {
                      Navigator.pop(context, true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else if (state is GuestValidationFailure) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  builder: (context, validationState) {
                    final isLoading = validationState is GuestValidationLoading;
                    return RefreshIndicator(
                      onRefresh: () async {
                        // Reload categories
                        context.read<CategoryBloc>().add(
                          const LoadCategories(),
                        );
                        // Simulate network delay for better UX and consistency
                        await Future.delayed(const Duration(seconds: 1));
                        // Trigger rebuild to refresh UI elements
                        if (mounted) setState(() {});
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
                            // Photo Section
                            Center(child: _buildPhotoSection()),
                            const SizedBox(height: 24),

                            // Nama Lengkap Field
                            const LabelField('NAMA LENGKAP'),
                            const SizedBox(height: 8),
                            _buildReadOnlyField(
                              value: widget.guest.fullName,
                              hintText: 'Nama Lengkap',
                              icon: Icons.person,
                            ),
                            const SizedBox(height: 20),

                            // Kategori Field (Editable)
                            const LabelField('KATEGORI'),
                            const SizedBox(height: 8),
                            BlocBuilder<CategoryBloc, CategoryState>(
                              builder: (context, categoryState) {
                                // Initialize selected category based on guest data
                                if (_selectedCategoryId == null &&
                                    categoryState is CategoryLoaded &&
                                    widget.guest.category != null) {
                                  // Find category that matches guest's category name
                                  try {
                                    final matchingCategory = categoryState
                                        .categories
                                        .firstWhere(
                                          (cat) =>
                                              cat.name == widget.guest.category,
                                        );
                                    // Use addPostFrameCallback to avoid state change during build
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                          if (mounted) {
                                            setState(() {
                                              _selectedCategoryId =
                                                  matchingCategory.id;
                                              _selectedCategoryName =
                                                  matchingCategory.name;
                                            });
                                          }
                                        });
                                  } catch (e) {
                                    // If no match found, maybe guest has custom category or not in list
                                    // Fallback: do nothing or select default
                                  }
                                }

                                return DropdownButtonFormField<String>(
                                  value:
                                      _selectedCategoryName, // Use name as value
                                  decoration: InputDecoration(
                                    hintText: categoryState is CategoryLoading
                                        ? 'Loading Kategori...'
                                        : 'Pilih Kategori',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 16,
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
                                  items: categoryState is CategoryLoaded
                                      ? categoryState.categories
                                            .map(
                                              (category) => DropdownMenuItem(
                                                value: category.name,
                                                child: Text(category.name),
                                              ),
                                            )
                                            .toList()
                                      : [],
                                  onChanged: isLoading
                                      ? null
                                      : (value) {
                                          if (value != null &&
                                              categoryState is CategoryLoaded) {
                                            final selectedCategory =
                                                categoryState.categories
                                                    .firstWhere(
                                                      (cat) =>
                                                          cat.name == value,
                                                    );
                                            setState(() {
                                              _selectedCategoryId =
                                                  selectedCategory.id;
                                              _selectedCategoryName =
                                                  selectedCategory.name;
                                            });
                                          }
                                        },
                                );
                              },
                            ),
                            const SizedBox(height: 20),

                            // Instansi/Jabatan Field
                            const LabelField('INSTANSI / JABATAN'),
                            const SizedBox(height: 8),
                            _buildReadOnlyField(
                              value: widget.guest.affiliation,
                              hintText: 'Contoh: Universitas A / Dosen',
                              icon: Icons.business,
                            ),
                            const SizedBox(height: 20),

                            // Email Field
                            const LabelField('EMAIL'),
                            const SizedBox(height: 8),
                            _buildReadOnlyField(
                              value: widget.guest.email.isEmpty
                                  ? '-'
                                  : widget.guest.email,
                              hintText: 'contoh@email.com',
                              icon: Icons.email,
                            ),
                            const SizedBox(height: 20),

                            // No HP Field
                            const LabelField('NO. HP'),
                            const SizedBox(height: 8),
                            _buildReadOnlyField(
                              value: widget.guest.phone.isEmpty
                                  ? '-'
                                  : widget.guest.phone,
                              hintText: '08xxxxxxxxxx',
                              icon: Icons.phone,
                            ),
                            const SizedBox(height: 32),

                            // Action Buttons
                            _buildActionButtons(context, isLoading),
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
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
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
              'Data Peserta',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LabelField('FOTO PESERTA'),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(
            minHeight: 320,
            maxHeight: 320,
          ), // Larger height to show full photo
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: widget.guest.photoUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    widget.guest.photoUrl!,
                    fit: BoxFit.contain, // Do not crop
                    errorBuilder: (context, error, stackTrace) {
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.broken_image,
                            size: 48,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Gagal memuat foto',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      );
                    },
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 8),
                    Text(
                      'Tidak ada foto',
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  // Reusable widget to create read-only fields matching GuestAddPage style
  Widget _buildReadOnlyField({
    required String value,
    required String hintText,
    IconData? icon,
    bool isDropdown = false,
  }) {
    // Determine strict text value for display
    final displayValue = value.isEmpty ? '-' : value;

    return TextFormField(
      initialValue: displayValue,
      enabled: false, // Make it read-only/disabled
      style: const TextStyle(
        color: AppColors.textPrimary, // Keep text dark for readability
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
        prefixIcon: icon != null
            ? Icon(icon, color: Colors.grey[500], size: 20)
            : null,
        suffixIcon: isDropdown
            ? Icon(
                Icons.arrow_drop_down,
                color: Colors.grey[500],
              ) // Mimic dropdown arrow
            : null,
        filled: true,
        fillColor: Colors.grey[100], // Creating "disabled" look
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          // Style for enabled: false
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.grey[300]!, // Keep border visible
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, bool isLoading) {
    return Row(
      children: [
        // Reject Button
        Expanded(
          child: OutlinedButton(
            onPressed: isLoading
                ? null
                : () {
                    if (widget.guest.ticketId != null) {
                      context.read<GuestValidationBloc>().add(
                        RejectGuest(
                          ticketId: widget.guest.ticketId!,
                          eventId: widget.eventId,
                        ),
                      );
                    }
                  },
            style: OutlinedButton.styleFrom(
              // Foreground (Text & Icon)
              foregroundColor: isLoading ? Colors.grey : AppColors.primary,
              // Border
              side: BorderSide(
                color: isLoading ? Colors.grey : AppColors.primary,
              ),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child:
                isLoading &&
                    (context.read<GuestValidationBloc>().state ==
                        GuestValidationLoading)
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Text(
                    'Tolak',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        // Approve Button
        Expanded(
          child: ElevatedButton(
            onPressed: isLoading
                ? null
                : () {
                    if (widget.guest.ticketId != null) {
                      context.read<GuestValidationBloc>().add(
                        ApproveGuest(
                          ticketId: widget.guest.ticketId!,
                          eventId: widget.eventId,
                          categoryId:
                              _selectedCategoryId, // Pass selected category
                        ),
                      );
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Setujui',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      ],
    );
  }
}
