import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Represents a real active service offered by a clinic under a department.
class PatientSearchServiceEntry {
  final String clinicId;
  final String serviceName;
  final String departmentId;
  final String departmentName;
  final String status;

  const PatientSearchServiceEntry({
    required this.clinicId,
    required this.serviceName,
    this.departmentId = '',
    this.departmentName = '',
    this.status = 'active',
  });

  bool get isActive {
    final normalized = status.trim().toLowerCase();
    return normalized.isEmpty || normalized == 'active';
  }
}

/// Loads active real services and their resolved department names from Firestore.
class PatientSearchCatalogService {
  const PatientSearchCatalogService._();

  static Future<List<PatientSearchServiceEntry>> fetchActiveCatalog({
    FirebaseFirestore? firestore,
    Iterable<String>? validClinicIds,
  }) async {
    if (firestore == null && Firebase.apps.isEmpty) {
      return const [];
    }
    final db = firestore ?? FirebaseFirestore.instance;
    final allowedIds = validClinicIds?.where((id) => id.isNotEmpty).toSet();

    try {
      final results = await Future.wait([
        db.collection('services').get(),
        db.collection('departments').get(),
      ]);

      final servicesSnap = results[0];
      final departmentsSnap = results[1];

      final deptNameById = <String, String>{};
      for (final doc in departmentsSnap.docs) {
        final name = (doc.data()['name'] ?? '').toString().trim();
        if (name.isNotEmpty) {
          deptNameById[doc.id] = name;
        }
      }

      final entries = <PatientSearchServiceEntry>[];
      for (final doc in servicesSnap.docs) {
        final data = doc.data();
        final clinicId = (data['clinicId'] ?? '').toString().trim();
        final serviceName =
            (data['name'] ?? data['serviceName'] ?? '').toString().trim();
        if (clinicId.isEmpty || serviceName.isEmpty) continue;
        if (allowedIds != null &&
            allowedIds.isNotEmpty &&
            !allowedIds.contains(clinicId)) {
          continue;
        }

        final status = (data['status'] ?? 'active').toString().trim();
        final deptId = (data['departmentId'] ?? '').toString().trim();
        var deptName = (data['departmentName'] ?? '').toString().trim();
        if (deptName.isEmpty && deptId.isNotEmpty) {
          deptName = deptNameById[deptId] ?? '';
        }

        final entry = PatientSearchServiceEntry(
          clinicId: clinicId,
          serviceName: serviceName,
          departmentId: deptId,
          departmentName: deptName,
          status: status,
        );
        if (entry.isActive) {
          entries.add(entry);
        }
      }
      return entries;
    } catch (_) {
      return const [];
    }
  }
}
