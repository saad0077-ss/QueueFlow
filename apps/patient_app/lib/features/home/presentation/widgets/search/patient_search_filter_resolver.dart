import '../../../domain/entities/clinic_entity.dart';
import 'patient_search_clinic_matcher.dart';
import 'patient_search_service_entry.dart';

/// Resolves real departments, department-scoped services, and delegates matching.
class PatientSearchFilterResolver {
  const PatientSearchFilterResolver._();

  static String resolveEntryDepartment(
    PatientSearchServiceEntry entry,
    Map<String, ClinicEntity> clinicById,
  ) {
    final direct = entry.departmentName.trim();
    if (direct.isNotEmpty) return direct;
    final clinic = clinicById[entry.clinicId];
    if (clinic == null || entry.departmentId.isEmpty) return '';
    final idx = clinic.departmentIds.indexOf(entry.departmentId);
    if (idx >= 0 && idx < clinic.departments.length) {
      return clinic.departments[idx].trim();
    }
    return '';
  }

  static List<String> resolveAvailableDepartments(
    List<ClinicEntity> allClinics, {
    List<PatientSearchServiceEntry> services = const [],
  }) {
    final byLower = <String, String>{};
    final clinicById = {for (final c in allClinics) c.id: c};

    void addDept(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      final key = clean.toLowerCase();
      if (key == 'all') return;
      byLower.putIfAbsent(key, () => clean);
    }

    for (final clinic in allClinics) {
      if (clinic.departments.isNotEmpty) {
        for (final d in clinic.departments) {
          addDept(d);
        }
      } else if (clinic.category.isNotEmpty) {
        for (final part in clinic.category.split(RegExp(r'[,·•]'))) {
          addDept(part);
        }
      }
    }

    for (final entry in services) {
      if (!entry.isActive) continue;
      if (clinicById.isNotEmpty && !clinicById.containsKey(entry.clinicId)) {
        continue;
      }
      addDept(resolveEntryDepartment(entry, clinicById));
    }

    final sorted = byLower.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ['all', ...sorted];
  }

  static List<String> getServicesForDepartment(
    String dept,
    List<PatientSearchServiceEntry> services, {
    List<ClinicEntity> allClinics = const [],
  }) {
    final deptClean = dept.trim().toLowerCase();
    if (deptClean.isEmpty || deptClean == 'all') return const [];

    final clinicById = {for (final c in allClinics) c.id: c};
    final matchingDeptIds = collectMatchingDepartmentIds(allClinics, deptClean);
    final byLower = <String, String>{};

    for (final entry in services) {
      if (!entry.isActive) continue;
      if (clinicById.isNotEmpty && !clinicById.containsKey(entry.clinicId)) {
        continue;
      }
      final resolved = resolveEntryDepartment(entry, clinicById).toLowerCase();
      final matchesByName = resolved == deptClean;
      final matchesById =
          entry.departmentId.isNotEmpty &&
          matchingDeptIds.contains(entry.departmentId);
      if (!matchesByName && !matchesById) continue;

      final cleanService = entry.serviceName.trim();
      if (cleanService.isEmpty) continue;
      byLower.putIfAbsent(cleanService.toLowerCase(), () => cleanService);
    }

    final sorted = byLower.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sorted;
  }

  static Set<String> collectMatchingDepartmentIds(
    List<ClinicEntity> clinics,
    String deptLower,
  ) {
    if (deptLower.isEmpty || deptLower == 'all') return const {};
    final ids = <String>{};
    for (final c in clinics) {
      final len = c.departments.length < c.departmentIds.length
          ? c.departments.length
          : c.departmentIds.length;
      for (var i = 0; i < len; i++) {
        if (c.departments[i].trim().toLowerCase() == deptLower) {
          final id = c.departmentIds[i].trim();
          if (id.isNotEmpty) ids.add(id);
        }
      }
    }
    return ids;
  }

  static bool matchesDepartment(
    ClinicEntity clinic,
    String selectedDepartment, {
    List<PatientSearchServiceEntry> services = const [],
    Map<String, ClinicEntity>? clinicById,
  }) =>
      PatientSearchClinicMatcher.matchesDepartment(
        clinic,
        selectedDepartment,
        services: services,
        clinicById: clinicById,
      );

  static List<ClinicEntity> filterClinics({
    required List<ClinicEntity> allClinics,
    required String selectedDepartment,
    required String selectedService,
    required Set<String> activeQuickFilters,
    required String query,
    List<PatientSearchServiceEntry> services = const [],
  }) =>
      PatientSearchClinicMatcher.filterClinics(
        allClinics: allClinics,
        selectedDepartment: selectedDepartment,
        selectedService: selectedService,
        activeQuickFilters: activeQuickFilters,
        query: query,
        services: services,
      );
}
