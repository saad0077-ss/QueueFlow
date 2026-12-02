import 'package:flutter/material.dart';
import 'package:queueflow_ui/queueflow_ui.dart';

import '../../../clinic_details/presentation/pages/clinic_details_screen.dart';
import '../../data/repositories/home_repository_impl.dart';
import '../../domain/entities/clinic_entity.dart';
import '../../domain/repositories/home_repository.dart';
import '../widgets/search/patient_search_content_view.dart';
import '../widgets/search/patient_search_controller.dart';
import '../widgets/search/patient_search_filter_dialog.dart';
import '../widgets/search/patient_search_service_entry.dart';

class PatientSearchScreen extends StatefulWidget {
  final List<ClinicEntity>? allClinics;
  final List<PatientSearchServiceEntry>? initialServices;
  final String initialQuery;
  final String initialCategory;
  final HomeRepository? repository;

  const PatientSearchScreen({
    super.key,
    this.allClinics,
    this.initialServices,
    this.initialQuery = '',
    this.initialCategory = 'all',
    this.repository,
  });

  @override
  State<PatientSearchScreen> createState() => _PatientSearchScreenState();
}

class _PatientSearchScreenState extends State<PatientSearchScreen> {
  late final PatientSearchController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = PatientSearchController(
      repository: widget.repository ?? HomeRepositoryImpl(),
      initialClinics: widget.allClinics,
      initialServices: widget.initialServices,
      initialQuery: widget.initialQuery,
      initialCategory: widget.initialCategory,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _openDetails(ClinicEntity clinic) async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClinicDetailsScreen(clinic: clinic)),
    );
    if (res == true && mounted) Navigator.pop(context, true);
  }

  void _openFilterDialog() {
    PatientSearchFilterDialog.show(
      context,
      allDepartments: _ctrl.availableDepartments,
      allClinics: _ctrl.allClinics,
      services: _ctrl.catalogServices,
      isLoadingServices: _ctrl.isLoadingServices,
      initialDepartment: _ctrl.selectedDepartment,
      initialService: _ctrl.selectedService,
      initialQuickFilters: _ctrl.activeQuickFilters,
      onApply: _ctrl.applyFilters,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colors.background,
          body: SafeArea(
            child: PatientSearchContentView(
              searchCtrl: _ctrl.searchCtrl,
              autoFocus: widget.initialQuery.isEmpty,
              onSearchChanged: (_) => _ctrl.notifyQueryChanged(),
              onSearchSubmitted: _ctrl.recordSearch,
              onOpenFilter: _openFilterDialog,
              hasActiveFilters: _ctrl.hasActiveFilters,
              activeCount: _ctrl.activeCount,
              selectedDepartment: _ctrl.selectedDepartment,
              selectedService: _ctrl.selectedService,
              activeQuickFilters: _ctrl.activeQuickFilters,
              onClearDepartment: _ctrl.clearDepartment,
              onClearService: _ctrl.clearService,
              onRemoveQuickFilter: _ctrl.removeQuickFilter,
              recentSearches: _ctrl.recentSearches,
              onSelectRecent: _ctrl.selectRecent,
              onRemoveRecent: _ctrl.removeRecent,
              onClearAllRecent: _ctrl.clearAllRecent,
              isSearching: _ctrl.isSearching,
              clinics: _ctrl.filteredClinics,
              onSelectClinic: _openDetails,
              onResetFilters: _ctrl.resetFilters,
              colors: colors,
            ),
          ),
        );
      },
    );
  }
}
