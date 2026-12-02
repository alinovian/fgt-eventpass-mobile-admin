import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/guest_ticket.dart';

/// Card widget displaying participant attendance status
class ParticipantAttendanceCard extends StatelessWidget {
  final GuestTicket guest;

  const ParticipantAttendanceCard({super.key, required this.guest});

  bool get _isCheckedIn => guest.status.toLowerCase() == 'hadir';

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textSecondary.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Indikator hadir/belum hadir
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: Container(
              width: 13,
              decoration: BoxDecoration(
                color: _isCheckedIn ? Colors.green : Colors.red,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
            ),
          ),
          // Card content
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Guest Info - No Avatar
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
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          // Category as text only - no background container
                          Text(
                            guest.category,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (guest.affiliation.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            const Text(
                              '-',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                guest.affiliation,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (guest.email.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          guest.email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Add spacing for the color indicator
                const SizedBox(width: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
