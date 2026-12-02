import 'package:flutter/material.dart';
import 'package:queueflow_ui/queueflow_ui.dart';

/// Header row for the Patient Search Filter dialog.
class PatientSearchFilterDialogHeader extends StatelessWidget {
  final AppColorsExtension colors;

  const PatientSearchFilterDialogHeader({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.primaryTint,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.tune_rounded, color: colors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              'Filter Clinics',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        IconButton(
          icon: Icon(Icons.close_rounded, color: colors.textSubtle),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
