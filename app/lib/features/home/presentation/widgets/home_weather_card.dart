import 'package:flutter/material.dart';

import '../../../../core/constants/sri_lanka_districts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/app_user.dart';
import '../../../weather/domain/weather_forecast.dart';

class HomeWeatherCard extends StatelessWidget {
  const HomeWeatherCard({
    required this.forecast,
    required this.isOffline,
    this.user,
    super.key,
  });

  final WeatherForecast forecast;
  final bool isOffline;
  final AppUser? user;

  IconData _getWeatherIcon(String condition) {
    final c = condition.toLowerCase();
    if (c.contains('rain') || c.contains('shower') || c.contains('drizzle')) {
      return Icons.water_drop_outlined;
    }
    if (c.contains('thunder')) {
      return Icons.thunderstorm_outlined;
    }
    if (c.contains('cloud')) {
      return Icons.cloud_outlined;
    }
    return Icons.wb_sunny_outlined;
  }

  String _generateAdvisory(WeatherForecast f) {
    if (f.rainChance >= 60) {
      return '🌧 High rain probability (${f.rainChance}%). Skip irrigation today and clear drainage channels.';
    } else if (f.rainChance >= 30) {
      return '⛅ Moderate rain chance (${f.rainChance}%). Check soil moisture before watering.';
    } else if (f.currentTemperature >= 32) {
      return '☀️ High temperature (${f.currentTemperature.round()}°C). Irrigate early morning or evening to reduce evaporation.';
    } else {
      return '💧 Mild weather. Standard drip irrigation schedule recommended.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = forecast.daily.take(3).toList();
    final districtName = SriLankaDistricts.extractDistrict(user?.region);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.waterBlue, AppColors.info],
        ),
        borderRadius: AppRadius.borderLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${forecast.currentTemperature.round()}°C',
                style: AppTextStyles.displayMedium.copyWith(
                  color: AppColors.white,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '$districtName Field',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                _getWeatherIcon(forecast.condition),
                size: 34,
                color: AppColors.warning,
              ),
            ],
          ),
          Text(
            forecast.condition,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (isOffline) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.18),
                borderRadius: AppRadius.borderFull,
              ),
              child: Text(
                '☁ Cached Weather',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.white,
                ),
              ),
            ),
          ],
          Divider(
            color: AppColors.white.withValues(alpha: 0.4),
            height: AppSpacing.lg,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '♢ Humidity ${forecast.humidity}%',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '♧ Rain chance ${forecast.rainChance}%',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (days.isNotEmpty) ...[
            Row(
              children: [
                for (var index = 0; index < days.length; index++) ...[
                  Expanded(
                    child: _ForecastDay(day: days[index], index: index),
                  ),
                  if (index != days.length - 1)
                    const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.18),
              borderRadius: AppRadius.borderMd,
              border: Border.all(color: AppColors.white.withValues(alpha: 0.4)),
            ),
            child: Text(
              _generateAdvisory(forecast),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.white,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastDay extends StatelessWidget {
  const _ForecastDay({required this.day, required this.index});

  final DailyForecast day;
  final int index;

  String _formatDayLabel(DateTime date, int idx) {
    if (idx == 0) return 'TODAY';
    if (idx == 1) return 'TOMORROW';
    const dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    return dayNames[(date.weekday - 1).clamp(0, 6)];
  }

  IconData _getDayIcon(String condition) {
    final c = condition.toLowerCase();
    if (c.contains('rain') || c.contains('shower')) {
      return Icons.water_drop_outlined;
    }
    if (c.contains('cloud')) {
      return Icons.cloud_outlined;
    }
    return Icons.wb_sunny_outlined;
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.14),
      borderRadius: AppRadius.borderSm,
    ),
    child: Column(
      children: [
        Text(
          _formatDayLabel(day.date, index),
          style: AppTextStyles.labelSmall.copyWith(color: AppColors.white),
        ),
        const SizedBox(height: AppSpacing.xs),
        Icon(
          _getDayIcon(day.condition),
          size: 18,
          color: AppColors.warning,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${day.high.round()}° / ${day.low.round()}°',
          style: AppTextStyles.labelMedium.copyWith(color: AppColors.white),
        ),
      ],
    ),
  );
}
