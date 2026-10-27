import 'package:flutter/material.dart';
import '../constants/colors.dart';

class StatusCard extends StatelessWidget {
  final bool isConnected;
  final String status;

  const StatusCard({
    super.key,
    required this.isConnected,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isConnected ? AppColors.connectedBg : AppColors.disconnectedBg,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              isConnected ? Icons.check_circle : Icons.error,
              color: isConnected
                  ? AppColors.connectedIcon
                  : AppColors.disconnectedIcon,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                status,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}