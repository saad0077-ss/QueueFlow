import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/entities/clinic_entity.dart';
import '../../../domain/repositories/home_repository.dart';
import 'patient_search_filter_resolver.dart';
import 'patient_search_service_entry.dart';

/// Manages search query, clinic list, real service catalog, and active filters.
class PatientSearchController extends ChangeNotifier {
  final HomeRepository repository;
  final TextEditingController searchCtrl;
  StreamSubscription<List<ClinicEntity>>? _clinicsSub;
  bool _disposed = false;

  List<ClinicEntity> allClinics = [];
  List<PatientSearchServiceEntry> catalogServices = [];
  bool isLoadingServices = true;
  String selectedDepartment = 'all';
  String selectedService = 'all';
  final Set<String> activeQuickFilters = {};
  final List<String> recentSearches = [];

  PatientSearchController({
    required this.repository,
    List<ClinicEntity>? initialClinics,
    List<PatientSearchServiceEntry>? initialServices,
    String initialQuery = '',
    String initialCategory = 'all',
  }) : searchCtrl = TextEditingController(text: initialQuery) {
    if (initialCategory.trim().isNotEmpty &&
        initialCategory.trim().toLowerCase() != 'all') {
      selectedDepartment = initialCategory.trim();
    }
    if (initialClinics != null && initialClinics.isNotEmpty) {
      allClinics = List<ClinicEntity>.from(initialClinics);
    } else {
      _clinicsSub = repository.watchFeaturedClinics().listen((clinics) {
        allClinics = clinics;
        _notify();
      });
    }
    if (initialServices != null) {
      catalogServices = List<PatientSearchServiceEntry>.from(initialServices);
      isLoadingServices = false;
    } else {
      _loadCatalog();
    }
  }

  Future<void> _loadCatalog() async {
    final entries = await PatientSearchCatalogService.fetchActiveCatalog();
    if (_disposed) return;
    catalogServices = entries;
    isLoadingServices = false;
    _notify();
  }

  bool get hasActiveFilters =>
      selectedDepartment.toLowerCase() != 'all' ||
      selectedService.toLowerCase() != 'all' ||
      activeQuickFilters.isNotEmpty;

  int get activeCount =>
      (selectedDepartment != 'all' ? 1 : 0) +
      (selectedService != 'all' ? 1 : 0) +
      activeQuickFilters.length;

  bool get isSearching => searchCtrl.text.trim().isNotEmpty || hasActiveFilters;

  List<String> get availableDepartments =>
      PatientSearchFilterResolver.resolveAvailableDepartments(
        allClinics,
        services: catalogServices,
      );

  List<ClinicEntity> get filteredClinics =>
      PatientSearchFilterResolver.filterClinics(
        allClinics: allClinics,
        selectedDepartment: selectedDepartment,
        selectedService: selectedService,
        activeQuickFilters: activeQuickFilters,
        query: searchCtrl.text,
        services: catalogServices,
      );

  void notifyQueryChanged() => _notify();

  void recordSearch(String q) {
    final clean = q.trim();
    if (clean.isEmpty) return;
    recentSearches.removeWhere((e) => e.toLowerCase() == clean.toLowerCase());
    recentSearches.insert(0, clean);
    if (recentSearches.length > 5) recentSearches.removeLast();
    _notify();
  }

  void applyFilters(String dept, String service, Set<String> quick) {
    selectedDepartment = dept;
    selectedService = service;
    activeQuickFilters
      ..clear()
      ..addAll(quick);
    _notify();
  }

  void clearDepartment() => _update(() {
        selectedDepartment = 'all';
        selectedService = 'all';
      });
  void clearService() => _update(() => selectedService = 'all');
  void removeQuickFilter(String key) =>
      _update(() => activeQuickFilters.remove(key));
  void removeRecent(String q) => _update(() => recentSearches.remove(q));
  void clearAllRecent() => _update(recentSearches.clear);

  void selectRecent(String q) => _update(() {
        searchCtrl.text = q;
        searchCtrl.selection = TextSelection.collapsed(offset: q.length);
      });

  void resetFilters() => _update(() {
        searchCtrl.clear();
        selectedDepartment = 'all';
        selectedService = 'all';
        activeQuickFilters.clear();
      });

  void _update(VoidCallback fn) {
    fn();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _clinicsSub?.cancel();
    searchCtrl.dispose();
    super.dispose();
  }
}
