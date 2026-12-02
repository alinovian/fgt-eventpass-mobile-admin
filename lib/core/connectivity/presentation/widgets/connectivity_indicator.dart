import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/connectivity_bloc.dart';
import '../bloc/connectivity_state.dart';

/// Widget that displays current network connectivity status
/// Shows online/offline indicator with color coding
class ConnectivityIndicator extends StatelessWidget {
  const ConnectivityIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityBloc, ConnectivityState>(
      builder: (context, state) {
        final isOnline = state is ConnectivityOnline;
        final isOffline = state is ConnectivityOffline;

        if (!isOnline && !isOffline) {
          // Initial state - show online as default
          return _buildIndicator(
            isOnline: true,
            label: 'ONLINE',
            color: Colors.green,
          );
        }

        return _buildIndicator(
          isOnline: isOnline,
          label: isOnline ? 'ONLINE' : 'OFFLINE',
          color: isOnline ? Colors.green : Colors.red,
        );
      },
    );
  }

  /// Builds the visual indicator for connectivity status
  Widget _buildIndicator({
    required bool isOnline,
    required String label,
    required Color color,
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
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isOnline ? Colors.green[700] : Colors.red[700],
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
