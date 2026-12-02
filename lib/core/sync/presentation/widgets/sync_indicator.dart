import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sync_bloc.dart';
import '../bloc/sync_state.dart';
import '../bloc/sync_event.dart';

/// Widget that displays current sync status with visual indicator
/// Shows syncing progress, success, or retry option on failure
class SyncIndicator extends StatelessWidget {
  const SyncIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        if (state is SyncInitial) {
          return const SizedBox.shrink();
        }

        if (state is SyncInProgress) {
          return _buildBadge(
            color: Colors.blue,
            icon: SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.blue[700],
              ),
            ),
            label: 'SYNCING',
            textColor: Colors.blue[700]!,
          );
        } else if (state is SyncSuccess) {
          return _buildBadge(
            color: Colors.green,
            icon: Icon(Icons.check, size: 14, color: Colors.green[700]),
            label: 'SYNCED',
            textColor: Colors.green[700]!,
          );
        } else if (state is SyncFailure) {
          return GestureDetector(
            onTap: () {
              context.read<SyncBloc>().add(SyncStarted());
            },
            child: _buildBadge(
              color: Colors.orange,
              icon: Icon(Icons.refresh, size: 14, color: Colors.orange[800]),
              label: 'RETRY',
              textColor: Colors.orange[800]!,
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  /// Build status badge with icon and label
  Widget _buildBadge({
    required Color color,
    required Widget icon,
    required String label,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
