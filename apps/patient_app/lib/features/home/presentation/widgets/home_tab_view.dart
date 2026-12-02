import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:queueflow_ui/queueflow_ui.dart';

import '../../../../core/layout/patient_breakpoints.dart';
import '../../../clinic_details/presentation/pages/clinic_details_screen.dart';
import '../../domain/entities/clinic_entity.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../pages/patient_search_screen.dart';
import 'home_active_queue_banner.dart';
import 'home_clinic_card.dart';
import 'home_search_bar.dart';
import 'laptop/home_laptop_content.dart';

class HomeTabView extends StatefulWidget {
  const HomeTabView({super.key});

  @override
  State<HomeTabView> createState() => _HomeTabViewState();
}

class _HomeTabViewState extends State<HomeTabView> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openSearchScreen(
    BuildContext context,
    HomeState state, {
    String initialCategory = 'all',
  }) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => PatientSearchScreen(
          allClinics: state.allClinics,
          initialCategory: initialCategory,
          initialQuery: _searchCtrl.text,
        ),
      ),
    );
    if (context.mounted) {
      if (result == 'open_queue' || result == 'joined_queue') {
        context.read<HomeBloc>().add(const HomeRefreshRequested());
        context.read<HomeBloc>().add(const HomeNavTabChanged(1));
      } else if (result == true) {
        context.read<HomeBloc>().add(const HomeNavTabChanged(2));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final bloc = context.read<HomeBloc>();

        return LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            if (width >= PatientBreakpoints.laptopMin) {
              return HomeLaptopContent(
                state: state,
                onClinicTap: (clinic) => _showClinicDetailsModal(context, clinic),
                onSearchTap: () => _openSearchScreen(context, state),
                onSearchCategoryTap: (cat) =>
                    _openSearchScreen(context, state, initialCategory: cat),
                onTrackLiveQueue: () {
                  bloc.add(const HomeRefreshRequested());
                  bloc.add(const HomeNavTabChanged(1));
                },
                onViewBookings: () => bloc.add(const HomeNavTabChanged(2)),
              );
            }

            final bool isTablet = width >= PatientBreakpoints.mobileMax;
            final bool useGrid = isTablet;
            final double horizontalPadding = isTablet ? 24 : 18;
            final double maxContentWidth = isTablet ? 860 : double.infinity;

            return Column(
              children: [
                // 1. FIXED SEARCH BAR AT THE TOP UNDER APPBAR
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        10,
                        horizontalPadding,
                        12,
                      ),
                      child: HomeSearchBar(
                        controller: _searchCtrl,
                        readOnly: true,
                        margin: EdgeInsets.zero,
                        onTap: () => _openSearchScreen(context, state),
                        onChanged: (val) =>
                            bloc.add(HomeSearchQueryChanged(val)),
                        onClear: () =>
                            bloc.add(const HomeSearchQueryChanged('')),
                      ),
                    ),
                  ),
                ),

                // 2. SCROLLABLE REST OF THE CONTENT (PULL TO REFRESH)
                Expanded(
                  child: RefreshIndicator(
                    color: colors.primary,
                    backgroundColor: colors.surface,
                    onRefresh: () async {
                      bloc.add(const HomeRefreshRequested());
                      await Future.delayed(const Duration(milliseconds: 600));
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: maxContentWidth,
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                              vertical: 4,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Active Live Queue Ticket Banner (if active)
                                if (state.activeTicket != null &&
                                    state.activeTicket!.isActive) ...[
                                  HomeActiveQueueBanner(
                                    ticket: state.activeTicket!,
                                    onTap: () =>
                                        bloc.add(const HomeNavTabChanged(1)),
                                  ),
                                ],

                                // Featured Clinics Section Header
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      'Featured clinics near you',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: colors.textPrimary,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Responsive Clinics List or Grid
                                if (state.allClinics.isEmpty)
                                  _buildEmptyState(colors)
                                else if (useGrid)
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: state.allClinics.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 2,
                                          crossAxisSpacing: 14,
                                          mainAxisSpacing: 14,
                                          mainAxisExtent: 224,
                                        ),
                                    itemBuilder: (ctx, i) {
                                      final clinic = state.allClinics[i];
                                      return HomeClinicCard(
                                        clinic: clinic,
                                        margin: EdgeInsets.zero,
                                        onTap: () {
                                          _showClinicDetailsModal(
                                            context,
                                            clinic,
                                          );
                                        },
                                      );
                                    },
                                  )
                                else
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: state.allClinics.length,
                                    itemBuilder: (ctx, i) {
                                      final clinic = state.allClinics[i];
                                      return HomeClinicCard(
                                        clinic: clinic,
                                        onTap: () {
                                          _showClinicDetailsModal(
                                            context,
                                            clinic,
                                          );
                                        },
                                      );
                                    },
                                  ),

                                const SizedBox(height: 32),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(AppColorsExtension colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.surfaceSecondary,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.border),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.local_hospital_outlined,
                color: colors.textSubtle,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No clinics available',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'No active clinics registered in the database at the moment.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  void _showClinicDetailsModal(BuildContext context, dynamic clinic) async {
    if (clinic is ClinicEntity) {
      final result = await Navigator.push<dynamic>(
        context,
        MaterialPageRoute(builder: (_) => ClinicDetailsScreen(clinic: clinic)),
      );
      if (context.mounted) {
        if (result == 'open_queue' || result == 'joined_queue') {
          context.read<HomeBloc>().add(const HomeRefreshRequested());
          context.read<HomeBloc>().add(const HomeNavTabChanged(1));
        } else if (result == true) {
          context.read<HomeBloc>().add(const HomeNavTabChanged(2));
        }
      }
    }
  }
}
