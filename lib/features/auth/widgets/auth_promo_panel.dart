import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Права декоративна панель екрана входу (видима лише на широких екранах).
class AuthPromoPanel extends StatelessWidget {
  const AuthPromoPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 220,
            height: 220,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryBorder,
            ),
            child: Center(
              child: Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: const Icon(Icons.biotech, size: 48, color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Track & Book in Real-Time',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const SizedBox(
            width: 340,
            child: Text(
              'Instant reservations, localized calibration certificates, and '
              'multi-facility compliance logistics in one interface.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
