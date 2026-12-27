import 'package:flutter/material.dart';
import '../../l10n/generated/app_localizations.dart';
import '../constants/app_colors.dart';

/// The caller must explicitly persist affirmative consent for the current
/// nickname. Dismissing or declining the dialog returns false.
Future<bool> showLeaderboardConsentDialog(BuildContext context) async {
  return await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx)!;
      return AlertDialog(
        backgroundColor: AppColors.jadeCard,
        title: Text(l10n.consentTitle,
          style: const TextStyle(color: AppColors.jadeWhite)),
        content: SingleChildScrollView(
          child: Text(l10n.consentBody,
            style: const TextStyle(color: AppColors.jadeWhiteDim, height: 1.5)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.consentNotNow),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonGold),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.consentAllow,
              style: const TextStyle(color: Colors.black)),
          ),
        ],
      );
    },
  ) ?? false;
}
