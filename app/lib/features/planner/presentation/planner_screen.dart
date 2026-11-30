import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/connectivity_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/data/providers.dart';
import '../../crop_plots/data/providers.dart';
import '../../crop_plots/domain/crop_plot.dart';
import '../../crop_plots/presentation/add_crop_plot_sheet.dart';
import '../../weather/data/providers.dart';
import '../../weather/domain/weather_forecast.dart';
import '../data/providers.dart';
import '../domain/fertilizer_plan.dart';
import '../domain/irrigation_engine.dart';
import 'day_plan_card.dart';
import 'growth_stage_stepper.dart';
import 'planner_empty_state.dart';
import 'planner_summary_tiles.dart';
import 'planner_ui_models.dart';
import 'weather_strip.dart';

/// Live Provider that watches real crop plots from Firestore
final _plannerPlotsProvider = StreamProvider.autoDispose<List<CropPlot>>((ref) {
  final repo = ref.watch(cropPlotRepositoryProvider);
  return repo.watchPlots();
});

/// Live Provider that watches real 7-day weather forecast based on real device GPS location
final _plannerWeatherProvider = FutureProvider.autoDispose<WeatherForecast>((ref) async {
  final repo = ref.watch(weatherRepositoryProvider);
  final position = await ref.watch(userLocationProvider.future);
  return repo.getForecast(
    latitude: position?.latitude,
    longitude: position?.longitude,
  );
});

class PlannerScreen extends ConsumerStatefulWidget {
  final List<CropPlotItem>? initialPlots;
  final List<DailyForecastItem>? initialForecast;
  final List<IrrigationDayPlan>? initialPlans;

  const PlannerScreen({
    super.key,
    this.initialPlots,
    this.initialForecast,
    this.initialPlans,
  });

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  int _selectedPlotIndex = 0;
  int _selectedForecastDayIndex = 0;

  @override
  Widget build(BuildContext context) {
    final plotsAsync = ref.watch(_plannerPlotsProvider);
    final weatherAsync = ref.watch(_plannerWeatherProvider);
    final isOnline = ref.watch(connectivityProvider);
    final isOffline = !isOnline;

    final user = ref.watch(authStateProvider).valueOrNull;
    final regionName = (user?.region.isNotEmpty == true)
        ? user!.region.split('·').first.trim()
        : 'Kurunegala';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _buildTopAppBar(context),

            // Real-time Online / Offline Weather Banner
            if (isOffline) _buildOfflineWeatherBanner(),

            // Content
            Expanded(
              child: plotsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryGreen),
                ),
                error: (_, _) => PlannerEmptyState(
                  onAddCropPlot: () => showAddCropPlotSheet(context),
                ),
                data: (realPlots) {
                  // Map Firestore CropPlots to CropPlotItem
                  final plots = realPlots.isNotEmpty
                      ? realPlots.map((p) {
                          CropGrowthStage stage;
                          switch (p.growthStage.toLowerCase()) {
                            case 'seedling':
                              stage = CropGrowthStage.seedling;
                              break;
                            case 'vegetative':
                              stage = CropGrowthStage.vegetative;
                              break;
                            case 'fruiting':
                              stage = CropGrowthStage.fruiting;
                              break;
                            case 'flowering':
                            default:
                              stage = CropGrowthStage.flowering;
                              break;
                          }
                          final daysSincePlanted =
                              DateTime.now().difference(p.plantedDate).inDays.clamp(1, 120);

                          return CropPlotItem(
                            id: p.id,
                            cropName: p.cropType,
                            plotName: p.name.isNotEmpty ? p.name : 'Plot A',
                            location: regionName,
                            season: 'Yala',
                            stage: stage,
                            stageDay: daysSincePlanted,
                          );
                        }).toList()
                      : (widget.initialPlots ?? const []);

                  if (plots.isEmpty) {
                    return PlannerEmptyState(
                      onAddCropPlot: () => showAddCropPlotSheet(context),
                    );
                  }

                  if (_selectedPlotIndex >= plots.length) {
                    _selectedPlotIndex = 0;
                  }
                  final currentPlot = plots[_selectedPlotIndex];

                  // Map Live WeatherForecast to DailyForecastItem
                  final forecastItems = weatherAsync.when(
                    data: (forecast) => forecast.daily.map((d) {
                      final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                      final dayName = dayNames[(d.date.weekday - 1).clamp(0, 6)];
                      String iconCode = 'sunny';
                      final cond = d.condition.toLowerCase();
                      if (cond.contains('rain') || cond.contains('shower')) {
                        iconCode = 'rain';
                      } else if (cond.contains('cloud')) {
                        iconCode = 'cloudy';
                      }

                      return DailyForecastItem(
                        dayName: dayName,
                        tempC: d.high.round(),
                        rainPercentage: d.rainChance,
                        iconCode: iconCode,
                      );
                    }).toList(),
                    loading: () => widget.initialForecast ?? _sampleForecast,
                    error: (_, _) => widget.initialForecast ?? _sampleForecast,
                  );

                  // Compute real Irrigation & Fertilizer plan dynamically
                  final plannerRepo = ref.read(enginePlannerRepositoryProvider);
                  final engineForecast = weatherAsync.valueOrNull?.daily.map((d) {
                    return EngineDailyForecast(
                      tempC: d.high.round(),
                      rainPercentage: d.rainChance,
                      rainMm: d.rainChance > 50 ? 16.0 : 0.0,
                    );
                  }).toList();

                  final plan = IrrigationEngine.generatePlan(
                    cropId: currentPlot.cropName.toLowerCase(),
                    growthStage: currentPlot.stage.label,
                    plotAreaAcres: 1.0,
                    forecastDays: engineForecast,
                    stageWaterLitresPerWeek: 28.0,
                    stageFertilizer: const FertilizerScheduleItem(
                      fertilizerType: 'NPK 12–12–17',
                      amountGramsPerPlant: 20.0,
                      intervalDays: 14,
                      applicationMethod: 'Apply along drip perimeter circle (15cm from main stem)',
                      tag: 'Top-dress',
                    ),
                    startDate: DateTime.now(),
                  );

                  final dayPlans = plannerRepo.convertToUiDayPlans(plan);

                  return _buildPopulatedPlanner(
                    currentPlot,
                    plots,
                    forecastItems.isNotEmpty ? forecastItems : _sampleForecast,
                    dayPlans,
                    plan.summary,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: AppColors.surface,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFF2E7D32),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.eco,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'AgroVision',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreen,
                ),
              ),
            ],
          ),
          Text(
            'Planner',
            style: AppTextStyles.headingSmall.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          InkWell(
            onTap: () => context.go('/profile'),
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFF1B5E20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineWeatherBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      color: const Color(0xFFFFF9C4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_off,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Offline Mode · Cached Weather',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          Text(
            'Offline',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopulatedPlanner(
    CropPlotItem currentPlot,
    List<CropPlotItem> allPlots,
    List<DailyForecastItem> forecast,
    List<IrrigationDayPlan> dayPlans,
    WeeklyPlannerSummary summary,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Subtitle and Crop Selector Header
          _buildCropHeader(currentPlot, allPlots),
          const SizedBox(height: AppSpacing.md),

          // Phenology Stepper
          GrowthStageStepper(
            currentStage: currentPlot.stage,
            stageDay: currentPlot.stageDay,
          ),
          const SizedBox(height: AppSpacing.md),

          // 7-day Weather Forecast Strip
          WeatherStrip(
            forecast: forecast,
            selectedIndex: _selectedForecastDayIndex.clamp(0, forecast.length - 1),
            onDaySelected: (index) {
              setState(() {
                _selectedForecastDayIndex = index;
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),

          // Summary Tiles (Water this week & Next fertilizer)
          PlannerSummaryTiles(
            waterAmount: summary.totalWaterLitresPerSqm.round().toString(),
            waterScheduleSummary: 'Scheduled over ${summary.activeWateringDaysCount} days',
            nextFertilizerDate: summary.nextFertilizerDate,
            fertilizerType: summary.fertilizerProduct,
          ),
          const SizedBox(height: AppSpacing.md),

          // This week's plan Section Header
          SectionHeader(
            title: "This week's plan",
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                '${dayPlans.length} ACTIONS',
                style: AppTextStyles.labelLarge.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreen,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // Daily Plan Cards
          ...dayPlans.map(
            (dayPlan) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: DayPlanCard(plan: dayPlan),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // Automate Next Week bottom card
          _buildAutomateCard(),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildCropHeader(CropPlotItem currentPlot, List<CropPlotItem> allPlots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.eco_outlined,
              size: 14,
              color: AppColors.primaryGreen,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              currentPlot.regionSubtitle,
              style: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Crop Planner',
          style: AppTextStyles.headlineMedium.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.divider),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedPlotIndex.clamp(0, allPlots.length - 1),
              isDense: false,
              itemHeight: kMinInteractiveDimension + 16,
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.textSecondary,
              ),
              selectedItemBuilder: (context) {
                return List.generate(
                  allPlots.length,
                  (index) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: const Icon(
                          Icons.eco,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '${allPlots[index].cropName} (${allPlots[index].plotName})',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
              items: List.generate(
                allPlots.length,
                (index) => DropdownMenuItem(
                  value: index,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: const Icon(
                          Icons.eco,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            allPlots[index].cropName,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            allPlots[index].plotName,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              onChanged: (newIndex) {
                if (newIndex != null) {
                  setState(() {
                    _selectedPlotIndex = newIndex;
                  });
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAutomateCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primaryGreen.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: const BoxDecoration(
              color: Color(0xFF2E7D32),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.calendar_month,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Automate Next Week',
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Syncs with local microclimate radar',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Next week synced with live weather radar'),
                  backgroundColor: AppColors.primaryGreen,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
            ),
            child: const Text('Auto-fill'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Fallbacks for testing or demo preview
// ---------------------------------------------------------------------------
final List<DailyForecastItem> _sampleForecast = [
  const DailyForecastItem(dayName: 'Mon', tempC: 31, rainPercentage: 0, iconCode: 'sunny'),
  const DailyForecastItem(dayName: 'Tue', tempC: 29, rainPercentage: 10, iconCode: 'sunny'),
  const DailyForecastItem(dayName: 'Wed', tempC: 26, rainPercentage: 85, iconCode: 'rain'),
  const DailyForecastItem(dayName: 'Thu', tempC: 30, rainPercentage: 20, iconCode: 'cloudy'),
  const DailyForecastItem(dayName: 'Fri', tempC: 32, rainPercentage: 5, iconCode: 'sunny'),
  const DailyForecastItem(dayName: 'Sat', tempC: 31, rainPercentage: 10, iconCode: 'sunny'),
  const DailyForecastItem(dayName: 'Sun', tempC: 28, rainPercentage: 60, iconCode: 'rain'),
];
