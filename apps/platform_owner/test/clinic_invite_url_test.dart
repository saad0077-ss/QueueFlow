import 'package:flutter_test/flutter_test.dart';
import 'package:platform_owner/features/dashboard/data/repositories/tenant_repository_impl.dart';

void main() {
  group('TenantRepositoryImpl.buildClinicInviteUrl', () {
    test('uses hosted clinic URL and preserves activation query params in release mode', () {
      final url = TenantRepositoryImpl.buildClinicInviteUrl(
        clinicId: 'clinic_123',
        adminEmail: 'doctor+admin@example.com',
        adminName: 'Dr. Asha Nair',
        clinicName: 'Care & Cure Clinic',
        isRelease: true,
      );

      final parsed = Uri.parse(url);
      expect(parsed.scheme, 'https');
      expect(parsed.host, 'queueflow-clinic-9019e.web.app');
      expect(parsed.path, '/');
      expect(parsed.queryParameters, {
        'invite': 'true',
        'clinicId': 'clinic_123',
        'email': 'doctor+admin@example.com',
        'name': 'Dr. Asha Nair',
        'clinic': 'Care & Cure Clinic',
        'role': 'clinic_admin',
      });
    });

    test('uses localhost:5000 with invite=true in non-release mode', () {
      final url = TenantRepositoryImpl.buildClinicInviteUrl(
        clinicId: 'clinic_456',
        adminEmail: 'staff@example.com',
        adminName: 'Dr. Rahul',
        clinicName: 'City Clinic',
        isRelease: false,
      );

      final parsed = Uri.parse(url);
      expect(parsed.scheme, 'http');
      expect(parsed.host, 'localhost');
      expect(parsed.port, 5000);
      expect(parsed.path, '/');
      expect(parsed.queryParameters['invite'], 'true');
      expect(parsed.queryParameters['clinicId'], 'clinic_456');
      expect(parsed.queryParameters['role'], 'clinic_admin');
    });
  });
}
