import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../bloc/guest_bloc.dart';
import '../bloc/guest_event.dart';
import '../bloc/guest_state.dart';
import '../../domain/entities/guest.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../../../category/presentation/bloc/category_bloc.dart';
import '../../../category/presentation/bloc/category_event.dart';
import '../../../category/presentation/bloc/category_state.dart';
import '../../../event/presentation/widgets/event_form_widgets.dart';
import '../widgets/face_capture_widget.dart';

/// Page for editing an existing guest's information
/// Allows updating guest details and category
class GuestEditPage extends StatefulWidget {
  final int eventId;
  final String eventName;
  final Guest guest;

  const GuestEditPage({
    super.key,
    required this.eventId,
    required this.eventName,
    required this.guest,
  });

  @override
  State<GuestEditPage> createState() => _GuestEditPageState();
}

class _GuestEditPageState extends State<GuestEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _affiliationController;

  int? _selectedCategoryId;
  String? _selectedCategoryName;
  File? _selectedPhoto;
  String? _faceEmbedding; // Store new face embedding (as JSON string)
  bool _isFaceProcessing = false;
  String? _faceProcessingError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.guest.fullName);
    _emailController = TextEditingController(text: widget.guest.email);
    _phoneController = TextEditingController(text: widget.guest.phone);
    _affiliationController = TextEditingController(
      text: widget.guest.affiliation,
    );
    _selectedCategoryName = widget.guest.category;
    // Initialize face embedding with existing one
    _faceEmbedding = widget.guest.faceEmbedding;

    // Load categories from API
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryBloc>().add(const LoadCategories());
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _affiliationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStatusBar(
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        body: SafeArea(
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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: AppColors.textPrimary,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Edit Peserta',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Content Area
              Expanded(
                child: MultiBlocListener(
                  listeners: [
                    BlocListener<GuestBloc, GuestState>(
                      listener: (context, state) {
                        if (state is GuestUpdated) {
                          setState(() {
                            _isSaving = false;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Peserta berhasil diperbarui'),
                              backgroundColor: Colors.green,
                              duration: Duration(seconds: 3),
                            ),
                          );
                          Navigator.pop(context, true);
                        } else if (state is GuestUpdating) {
                          setState(() {
                            _isSaving = true;
                          });
                        } else if (state is FaceProcessing) {
                          setState(() {
                            _isFaceProcessing = true;
                            _faceProcessingError = null;
                          });
                        } else if (state is FaceProcessed) {
                          setState(() {
                            _isFaceProcessing = false;
                            _faceEmbedding = state.faceEmbedding;
                            _faceProcessingError = null;
                          });
                        } else if (state is FaceProcessingError) {
                          setState(() {
                            _isFaceProcessing = false;
                            _faceProcessingError = state.message;
                            _faceEmbedding = null; // Clear invalid embedding
                          });
                        } else if (state is GuestError) {
                          setState(() {
                            _isSaving = false;
                          });
                          ScaffoldMessenger.of(context).clearSnackBars();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: ${state.message}'),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                    ),
                    BlocListener<CategoryBloc, CategoryState>(
                      listener: (context, state) {
                        if (state is CategoryError) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Failed to load categories: ${state.message}',
                              ),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                  child: BlocBuilder<GuestBloc, GuestState>(
                    builder: (context, state) {
                      final isLoading =
                          state is GuestUpdating ||
                          state is GuestLoading ||
                          _isSaving;

                      return RefreshIndicator(
                        onRefresh: () async {
                          // Reload categories
                          context.read<CategoryBloc>().add(
                            const LoadCategories(),
                          );
                          // Simulate network delay for better UX
                          await Future.delayed(const Duration(seconds: 1));
                          // Trigger rebuild to refresh UI elements
                          if (mounted) setState(() {});
                        },
                        child: SingleChildScrollView(
                          physics:
                              const AlwaysScrollableScrollPhysics(), // Ensure scroll allows refresh even if content is short
                          padding: const EdgeInsets.only(
                            left: 20,
                            right: 20,
                            top: 20,
                            bottom: 40,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Photo Section
                                Center(
                                  child: FaceCaptureWidget(
                                    onImageSelected: (file) {
                                      if (file != null) {
                                        setState(() {
                                          _selectedPhoto = file;
                                          _faceProcessingError = null;
                                        });
                                        // Trigger face processing
                                        context.read<GuestBloc>().add(
                                          ProcessFaceImage(imageFile: file),
                                        );
                                      } else {
                                        setState(() {
                                          _selectedPhoto = null;
                                          _faceEmbedding = widget
                                              .guest
                                              .faceEmbedding; // Revert to original
                                          _faceProcessingError = null;
                                        });
                                      }
                                    },
                                    selectedImage: _selectedPhoto,
                                    initialImageUrl: widget.guest.photoUrl,
                                    isEditMode: false,
                                    isLoading:
                                        _isFaceProcessing, // Show loader on widget
                                    errorMessage:
                                        _faceProcessingError, // Show face validation error
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Nama Lengkap Field
                                const LabelField('NAMA LENGKAP'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _fullNameController,
                                  enabled: !isLoading,
                                  decoration: InputDecoration(
                                    hintText: 'Nama Lengkap',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 16,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.person,
                                      color: Colors.grey[500],
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: isLoading
                                        ? Colors.grey[100]
                                        : Colors.white,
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
                                    disabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.grey[200]!,
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                  ),
                                  validator: (value) {
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),

                                // Kategori Field
                                const LabelField('KATEGORI'),
                                const SizedBox(height: 8),
                                BlocBuilder<CategoryBloc, CategoryState>(
                                  builder: (context, categoryState) {
                                    // Set initial category from guest data
                                    if (_selectedCategoryId == null &&
                                        categoryState is CategoryLoaded &&
                                        categoryState.categories.isNotEmpty) {
                                      final guestCategory = categoryState
                                          .categories
                                          .firstWhere(
                                            (cat) =>
                                                cat.name ==
                                                _selectedCategoryName,
                                            orElse: () =>
                                                categoryState.categories.first,
                                          );
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                            if (mounted) {
                                              setState(() {
                                                _selectedCategoryId =
                                                    guestCategory.id;
                                                _selectedCategoryName =
                                                    guestCategory.name;
                                              });
                                            }
                                          });
                                    }
                                    return DropdownButtonFormField<String>(
                                      value: _selectedCategoryName,
                                      decoration: InputDecoration(
                                        hintText:
                                            categoryState is CategoryLoading
                                            ? 'Loading Kategori...'
                                            : 'Pilih Kategori',
                                        hintStyle: TextStyle(
                                          color: Colors.grey[400],
                                          fontSize: 16,
                                        ),
                                        filled: true,
                                        fillColor: isLoading
                                            ? Colors.grey[100]
                                            : Colors.white,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide(
                                            color: Colors.grey[300]!,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide(
                                            color: Colors.grey[300]!,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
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
                                      items: categoryState is CategoryLoaded
                                          ? categoryState.categories
                                                .map(
                                                  (category) =>
                                                      DropdownMenuItem(
                                                        value: category.name,
                                                        child: Text(
                                                          category.name,
                                                        ),
                                                      ),
                                                )
                                                .toList()
                                          : [],
                                      onChanged:
                                          (isLoading ||
                                              categoryState is CategoryLoading)
                                          ? null
                                          : (value) {
                                              if (categoryState
                                                  is CategoryLoaded) {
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
                                      validator: (value) {
                                        return null;
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 20),

                                // Instansi/Jabatan Field (Optional)
                                const LabelField(
                                  'INSTANSI / JABATAN',
                                  optional: true,
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _affiliationController,
                                  enabled: !isLoading,
                                  decoration: InputDecoration(
                                    hintText: 'Contoh: Universitas A / Dosen',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 16,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.business,
                                      color: Colors.grey[500],
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: isLoading
                                        ? Colors.grey[100]
                                        : Colors.white,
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
                                    disabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.grey[200]!,
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Email Field (Optional)
                                const LabelField('EMAIL', optional: true),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  enabled: !isLoading,
                                  decoration: InputDecoration(
                                    hintText: 'contoh@email.com',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 16,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.email,
                                      color: Colors.grey[500],
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: isLoading
                                        ? Colors.grey[100]
                                        : Colors.white,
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
                                    disabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.grey[200]!,
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value != null &&
                                        value.trim().isNotEmpty) {
                                      if (!RegExp(
                                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                      ).hasMatch(value.trim())) {
                                        return 'Format email tidak valid';
                                      }
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),

                                // No HP Field (Optional)
                                const LabelField('NO. HP', optional: true),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  enabled: !isLoading,
                                  decoration: InputDecoration(
                                    hintText: '08xxxxxxxxxx',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 16,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.phone,
                                      color: Colors.grey[500],
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: isLoading
                                        ? Colors.grey[100]
                                        : Colors.white,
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
                                    disabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.grey[200]!,
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 32),

                                // Action Buttons
                                _buildActionButtons(isLoading),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(bool isLoading) {
    return Row(
      children: [
        // Cancel Button
        Expanded(
          child: OutlinedButton(
            onPressed: isLoading ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: isLoading ? Colors.grey : AppColors.primary,
              side: BorderSide(
                color: isLoading ? Colors.grey : AppColors.primary,
              ),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Batal',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Save Button
        Expanded(
          child: ElevatedButton(
            onPressed: isLoading ? null : _updateGuest,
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
                    'Update Data',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _updateGuest() async {
    // Prevent multiple submissions
    if (_isSaving) return;

    // Check if face processing is still in progress
    if (_isFaceProcessing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mohon tunggu, sedang memproses wajah...'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Validasi semua field wajib
    final fullName = _fullNameController.text.trim();
    final category = _selectedCategoryName;
    if (fullName.isEmpty || category == null || category.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap isi semua field yang wajib!'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Set saving state
    setState(() {
      _isSaving = true;
    });

    final prefs = await SharedPreferences.getInstance();
    final userDataJson = prefs.getString('CACHED_USER_DATA');

    if (userDataJson == null || !mounted) return;

    final userData = json.decode(userDataJson);
    final userId = int.tryParse(userData['id'].toString());

    if (userId == null) return;

    // Set default values for optional fields
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final affiliation = _affiliationController.text.trim().isEmpty
        ? 'Peserta'
        : _affiliationController.text.trim();

    // Update guest data
    context.read<GuestBloc>().add(
      UpdateGuestRequested(
        id: widget.guest.id,
        userID: userId,
        fullName: fullName,
        email: email,
        phone: phone,
        affiliation: affiliation,
        faceEmbedding: _faceEmbedding, // Use the new (or existing) embedding
        photoUrl: widget.guest.photoUrl,
        photo: _selectedPhoto, // Pass the selected photo file
      ),
    );

    // Update category di eventguests table
    if (_selectedCategoryId != null) {
      await _updateCategory(_selectedCategoryId!);
    }
  }

  Future<void> _updateCategory(int categoryId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('CACHED_AUTH_TOKEN');

      final response = await http.post(
        Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.updateTicketCategoryEndpoint}',
        ),
        headers: {
          ...ApiConstants.defaultHeaders,
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'eventID': widget.eventId,
          'guestID': widget.guest.id,
          'categoryID': categoryId,
        }),
      );

      if (response.statusCode != 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal mengupdate kategori'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error update kategori: $e'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}

// Helper widget for form labels
