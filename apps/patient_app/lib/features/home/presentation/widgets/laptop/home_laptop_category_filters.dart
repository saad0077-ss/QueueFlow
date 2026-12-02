import 'package:flutter/material.dart';
import 'package:queueflow_ui/queueflow_ui.dart';

/// Displays real clinic departments as horizontal filter chips on desktop home.
class HomeLaptopCategoryFilters extends StatelessWidget {
  final List<String> departments;
  final String selectedDepartment;
  final ValueChanged<String> onSelected;
  final AppColorsExtension colors;

  const HomeLaptopCategoryFilters({
    super.key,
    required this.departments,
    required this.selectedDepartment,
    required this.onSelected,
    required this.colors,
  });

  static IconData _iconFor(String dept) {
    final lower = dept.toLowerCase();
    if (lower == 'all') return Icons.apps_rounded;
    if (lower.contains('dent') || lower.contains('oral')) {
      return Icons.health_and_safety_rounded;
    }
    if (lower.contains('derm') || lower.contains('skin')) {
      return Icons.water_drop_rounded;
    }
    if (lower.contains('pedi') || lower.contains('child')) {
      return Icons.child_care_rounded;
    }
    if (lower.contains('ortho') || lower.contains('bone')) {
      return Icons.accessibility_new_rounded;
    }
    if (lower.contains('cardio') || lower.contains('heart')) {
      return Icons.favorite_rounded;
    }
    if (lower.contains('general') || lower.contains('med')) {
      return Icons.medical_services_rounded;
    }
    return Icons.local_hospital_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: departments.map((dept) {
          final isSelected =
              selectedDepartment.toLowerCase() == dept.toLowerCase();
          final label = dept == 'all' ? 'All Clinics' : dept;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onSelected(dept),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colors.primary.withValues(alpha: 0.15)
                      : colors.surfaceSecondary.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? colors.primary : colors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _iconFor(dept),
                      size: 15,
                      color: isSelected ? colors.primary : colors.textSubtle,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? colors.primary : colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
