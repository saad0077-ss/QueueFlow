import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patient_app/features/home/domain/entities/clinic_entity.dart';
import 'package:patient_app/features/home/domain/repositories/home_repository.dart';
import 'package:patient_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:patient_app/features/home/presentation/bloc/home_event.dart';
import 'package:patient_app/features/home/presentation/bloc/home_state.dart';
import 'package:patient_app/features/home/presentation/pages/patient_search_screen.dart';
import 'package:patient_app/features/home/presentation/widgets/laptop/home_laptop_content.dart';
import 'package:patient_app/features/home/presentation/widgets/search/patient_search_filter_dialog.dart';
import 'package:patient_app/features/home/presentation/widgets/search/patient_search_filter_resolver.dart';
import 'package:patient_app/features/home/presentation/widgets/search/patient_search_service_entry.dart';
import 'package:patient_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:patient_app/features/profile/presentation/bloc/profile_event.dart';
import 'package:patient_app/features/profile/presentation/bloc/profile_state.dart';
import 'package:queueflow_ui/queueflow_ui.dart';

class _StubHomeRepo implements HomeRepository { @override dynamic noSuchMethod(Invocation i) => null; }
class _StubHomeBloc extends Bloc<HomeEvent, HomeState> implements HomeBloc {
  _StubHomeBloc(super.initialState);
  @override dynamic noSuchMethod(Invocation i) => null;
}
class _StubProfileBloc extends Bloc<ProfileEvent, ProfileState> implements ProfileBloc {
  _StubProfileBloc() : super(const ProfileState());
  @override dynamic noSuchMethod(Invocation i) => null;
}

ClinicEntity _clinic(String id, String name, String cat, List<String> depts,
    [List<String> deptIds = const []]) => ClinicEntity(
      id: id, name: name, initials: 'QF', category: cat, rating: 4.5,
      reviewCount: 10, distance: '1 km', city: 'Kochi', address: 'MG Road',
      phone: '999', consultationFee: '₹100', openingHours: '9-5',
      currentToken: 'A-1', waitingCount: 2,
      departments: depts, departmentIds: deptIds,
    );

void main() {
  final clinics = [
    _clinic('c1', 'Heart Care', 'Heart Clinic', ['Cardiology'], ['d-cardio']),
    _clinic('c2', 'Smile Hub', 'Dental Clinic', ['Dentistry'], ['d-dent']),
    _clinic('c3', 'Kids Wellness', 'Child Care', ['Pediatrics'], ['d-peds']),
  ];
  const services = [
    PatientSearchServiceEntry(clinicId: 'c1', serviceName: 'ECG Check', departmentId: 'd-cardio'),
    PatientSearchServiceEntry(clinicId: 'c1', serviceName: 'Echo Scan', departmentName: 'Cardiology'),
    PatientSearchServiceEntry(clinicId: 'c2', serviceName: 'Root Canal', departmentName: 'Dentistry'),
    PatientSearchServiceEntry(clinicId: 'c2', serviceName: 'Hidden Draft', departmentName: 'Dentistry', status: 'pending_approval'),
  ];

  test('resolver uses real departments & services only (no mock lists)', () {
    final depts = PatientSearchFilterResolver.resolveAvailableDepartments(clinics, services: services);
    expect(depts, ['all', 'Cardiology', 'Dentistry', 'Pediatrics']);
    expect(depts, isNot(contains('Orthopedics')));

    final cardio = PatientSearchFilterResolver.getServicesForDepartment('Cardiology', services, allClinics: clinics);
    expect(cardio, ['ECG Check', 'Echo Scan']);
    expect(cardio, isNot(contains('Holter Monitor Analysis')));

    final dent = PatientSearchFilterResolver.getServicesForDepartment('Dentistry', services, allClinics: clinics);
    expect(dent, ['Root Canal']);
    expect(dent, isNot(contains('Teeth Whitening')));
    expect(PatientSearchFilterResolver.getServicesForDepartment('Pediatrics', services, allClinics: clinics), isEmpty);
  });

  testWidgets('filter dialog switches real services by department without mock items', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(builder: (ctx) => TextButton(
        onPressed: () => PatientSearchFilterDialog.show(
          ctx, allDepartments: const ['all', 'Cardiology', 'Dentistry', 'Pediatrics'],
          allClinics: clinics, services: services, initialDepartment: 'all',
          initialService: 'all', initialQuickFilters: const {}, onApply: (_, _, _) {},
        ),
        child: const Text('Open'),
      )),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All Departments'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cardiology').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Services'));
    await tester.pumpAndSettle();
    expect(find.text('ECG Check'), findsOneWidget);
    expect(find.text('Teeth Whitening'), findsNothing);
    await tester.tap(find.text('ECG Check').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cardiology').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pediatrics').last);
    await tester.pumpAndSettle();
    expect(find.text('No active services configured under this department'), findsOneWidget);
  });

  testWidgets('search screen & home laptop filter dynamically by real department/service', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: PatientSearchScreen(allClinics: clinics, initialServices: services, repository: _StubHomeRepo()),
    ));
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Departments'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dentistry').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Services'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Root Canal').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Smile Hub'), findsOneWidget);
    expect(find.text('Heart Care'), findsNothing);

    final state = HomeState(allClinics: clinics);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<HomeBloc>.value(value: _StubHomeBloc(state)),
          BlocProvider<ProfileBloc>.value(value: _StubProfileBloc()),
        ],
        child: Scaffold(body: HomeLaptopContent(
          state: state, initialServices: services, onClinicTap: (_) {},
          onSearchTap: () {}, onTrackLiveQueue: () {}, onViewBookings: () {},
        )),
      ),
    ));
    expect(find.text('Cardiology'), findsOneWidget);
    expect(find.text('Orthopedics'), findsNothing);
    await tester.tap(find.text('Pediatrics'));
    await tester.pumpAndSettle();
    expect(find.text('Kids Wellness'), findsOneWidget);
    expect(find.text('Smile Hub'), findsNothing);
  });
}
