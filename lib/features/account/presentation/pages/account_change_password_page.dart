import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../widgets/account_form_widgets.dart';

class AccountChangePasswordPage extends StatelessWidget {
  const AccountChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final TextEditingController oldPasswordController = TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController =
        TextEditingController();
    final ValueNotifier<bool> obscureOldPassword = ValueNotifier(true);
    final ValueNotifier<bool> obscureNewPassword = ValueNotifier(true);
    final ValueNotifier<bool> obscureConfirmPassword = ValueNotifier(true);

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
                        'Ganti Password',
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
                child: BlocConsumer<AccountBloc, AccountState>(
                  listener: (context, state) {
                    if (state is PasswordChanged) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.green,
                        ),
                      );
                      Navigator.pop(context);
                    }
                    if (state is AccountError) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  builder: (context, state) {
                    final isLoading = state is PasswordChanging;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Password Lama Field
                          const AccountLabelField('PASSWORD LAMA'),
                          const SizedBox(height: 8),
                          AccountPasswordTextField(
                            controller: oldPasswordController,
                            hintText: 'Masukkan Password Lama',
                            obscureNotifier: obscureOldPassword,
                            enabled: !isLoading,
                          ),
                          const SizedBox(height: 20),
                          // Password Baru Field
                          const AccountLabelField('PASSWORD BARU'),
                          const SizedBox(height: 8),
                          AccountPasswordTextField(
                            controller: newPasswordController,
                            hintText: 'Masukkan Password Baru',
                            obscureNotifier: obscureNewPassword,
                            enabled: !isLoading,
                          ),
                          const SizedBox(height: 20),
                          // Konfirmasi Password Field
                          const AccountLabelField('KONFIRMASI PASSWORD'),
                          const SizedBox(height: 8),
                          AccountPasswordTextField(
                            controller: confirmPasswordController,
                            hintText: 'Konfirmasi Password Baru',
                            obscureNotifier: obscureConfirmPassword,
                            enabled: !isLoading,
                          ),
                          const SizedBox(height: 40),
                          // Submit Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      final oldPassword = oldPasswordController
                                          .text
                                          .trim();
                                      final newPassword = newPasswordController
                                          .text
                                          .trim();
                                      final confirmPassword =
                                          confirmPasswordController.text.trim();

                                      if (oldPassword.isEmpty) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Password lama tidak boleh kosong',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }

                                      if (newPassword.isEmpty) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Password baru tidak boleh kosong',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }

                                      if (newPassword.length < 6) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Password baru minimal 6 karakter',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }

                                      if (confirmPassword.isEmpty) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Konfirmasi password tidak boleh kosong',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }

                                      if (newPassword != confirmPassword) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Password baru dan konfirmasi password tidak cocok',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }

                                      context.read<AccountBloc>().add(
                                        ChangePasswordRequested(
                                          oldPassword: oldPassword,
                                          newPassword: newPassword,
                                          confirmPassword: confirmPassword,
                                        ),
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
                              child: isLoading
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
                                      'Simpan Password',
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
}
