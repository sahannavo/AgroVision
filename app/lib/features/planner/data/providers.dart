import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/location_service.dart';
import '../../crop_plots/data/providers.dart';
import '../../crop_plots/domain/crop_plot.dart';
import '../../weather/data/providers.dart';
import '../../weather/domain/weather_forecast.dart';
import '../domain/planner_repository.dart';
import 'fake_planner_repository.dart';
import 'local_planner_repository.dart';

const bool kUseFakes = bool.fromEnvironment('USE_FAKES', defaultValue: false);

/// Provider exposing the [PlannerRepository] instance.
final plannerRepositoryProvider = Provider<PlannerRepository>((ref) {
  return FakePlannerRepository();
});

/// Live Provider that watches real crop plots from Firestore
final plannerPlotsProvider = StreamProvider.autoDispose<List<CropPlot>>((ref) {
  final repo = ref.watch(cropPlotRepositoryProvider);
  return repo.watchPlots();
});

/// Live Provider that watches real 7-day weather forecast based on real device GPS location
final plannerWeatherProvider = FutureProvider.autoDispose<WeatherForecast>((ref) async {
  final repo = ref.watch(weatherRepositoryProvider);
  final position = await ref.watch(userLocationProvider.future);
  return repo.getForecast(
    latitude: position?.latitude,
    longitude: position?.longitude,
  );
});

/// Provider exposing the offline [EnginePlannerRepository] instance.
final enginePlannerRepositoryProvider = Provider<EnginePlannerRepository>((ref) {
  return LocalPlannerRepository();
});


