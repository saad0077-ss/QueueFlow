import '../../../domain/entities/clinic_entity.dart';
import 'patient_search_filter_resolver.dart';
import 'patient_search_service_entry.dart';

/// Matches clinics against department, service, quick filter, and query criteria.
class PatientSearchClinicMatcher {
  const PatientSearchClinicMatcher._();

  static bool matchesDepartment(
    ClinicEntity clinic,
    String selectedDepartment, {
    List<PatientSearchServiceEntry> services = const [],
    Map<String, ClinicEntity>? clinicById,
  }) {
    final deptLower = selectedDepartment.trim().toLowerCase();
    if (deptLower.isEmpty || deptLower == 'all') return true;

    for (final d in clinic.departments) {
      final clean = d.trim().toLowerCase();
      if (clean == deptLower || clean.contains(deptLower)) return true;
    }
    if (clinic.category.toLowerCase().contains(deptLower)) return true;

    final lookup = clinicById ?? {clinic.id: clinic};
    for (final entry in services) {
      if (!entry.isActive || entry.clinicId != clinic.id) continue;
      final resolved =
          PatientSearchFilterResolver.resolveEntryDepartment(entry, lookup)
              .toLowerCase();
      if (resolved == deptLower) return true;
    }
    return false;
  }

  static List<ClinicEntity> filterClinics({
    required List<ClinicEntity> allClinics,
    required String selectedDepartment,
    required String selectedService,
    required Set<String> activeQuickFilters,
    required String query,
    List<PatientSearchServiceEntry> services = const [],
  }) {
    final clinicById = {for (final c in allClinics) c.id: c};
    final deptLower = selectedDepartment.trim().toLowerCase();
    final matchingDeptIds =
        PatientSearchFilterResolver.collectMatchingDepartmentIds(
          allClinics,
          deptLower,
        );
    var result = List<ClinicEntity>.from(allClinics);

    if (deptLower != 'all') {
      result = result
          .where(
            (c) => matchesDepartment(
              c,
              selectedDepartment,
              services: services,
              clinicById: clinicById,
            ),
          )
          .toList();
    }

    final sLower = selectedService.trim().toLowerCase();
    if (sLower.isNotEmpty && sLower != 'all') {
      result = result
          .where(
            (c) => _matchesService(
              c,
              sLower,
              deptLower,
              services,
              clinicById,
              matchingDeptIds,
            ),
          )
          .toList();
    }

    if (activeQuickFilters.contains('open_now')) {
      result = result.where((c) => c.isOpen).toList();
    }
    if (activeQuickFilters.contains('low_wait')) {
      result = result.where((c) => c.waitingCount <= 3).toList();
    }
    if (activeQuickFilters.contains('top_rated')) {
      result = result.where((c) => c.rating >= 4.0).toList();
    }

    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final matchingByService = services
          .where((e) => e.isActive && e.serviceName.toLowerCase().contains(q))
          .map((e) => e.clinicId)
          .toSet();
      result = result
          .where(
            (c) =>
                c.name.toLowerCase().contains(q) ||
                c.category.toLowerCase().contains(q) ||
                c.city.toLowerCase().contains(q) ||
                c.address.toLowerCase().contains(q) ||
                c.departments.any((d) => d.toLowerCase().contains(q)) ||
                matchingByService.contains(c.id),
          )
          .toList();
    }

    return result;
  }

  static bool _matchesService(
    ClinicEntity clinic,
    String serviceLower,
    String deptLower,
    List<PatientSearchServiceEntry> services,
    Map<String, ClinicEntity> clinicById,
    Set<String> matchingDeptIds,
  ) {
    if (services.isNotEmpty) {
      return services.any((e) {
        if (!e.isActive || e.clinicId != clinic.id) return false;
        if (e.serviceName.trim().toLowerCase() != serviceLower) return false;
        if (deptLower.isEmpty || deptLower == 'all') return true;
        final resolved =
            PatientSearchFilterResolver.resolveEntryDepartment(e, clinicById)
                .toLowerCase();
        return resolved == deptLower ||
            (e.departmentId.isNotEmpty &&
                matchingDeptIds.contains(e.departmentId));
      });
    }
    return clinic.category.toLowerCase().contains(serviceLower) ||
        clinic.name.toLowerCase().contains(serviceLower);
  }
}
