import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../crop_plots/domain/crop_plot.dart';
import '../../crop_plots/presentation/add_crop_plot_sheet.dart';
import 'crop_plot_tile.dart';
import 'farm_info_card.dart';
import 'profile_header.dart';
import 'settings_section.dart';
import '../../crop_plots/data/providers.dart';
import '../../auth/data/providers.dart';
import '../../auth/domain/app_user.dart';

/// Profile screen displaying farmer details, farm information,
/// crop plots list with add/edit actions, settings, and logout.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _notificationsEnabled = true;

  static final List<CropPlot> _defaultPlots = [
    CropPlot(
      id: 'plot_1',
      cropType: 'Tomato',
      plotName: 'Plot A',
      variety: 'Thilina var.',
      plantedDate: DateTime(2024, 10, 12),
      growthStage: 'Flowering',
      bed: 'Bed #2',
      soilType: 'Loam (Reddish Brown)',
      area: 1.0,
      areaUnit: 'acre',
      status: 'Active',
    ),
    CropPlot(
      id: 'plot_2',
      cropType: 'Green Chilli',
      plotName: 'Plot B',
      variety: 'MICH 1',
      plantedDate: DateTime(2024, 10, 28),
      growthStage: 'Vegetative',
      bed: 'East Terraces',
      soilType: 'Loam (Reddish Brown)',
      area: 0.8,
      areaUnit: 'acre',
      status: 'Active',
    ),
    CropPlot(
      id: 'plot_3',
      cropType: 'Brinjal',
      plotName: 'Plot C',
      variety: 'Padagoda',
      plantedDate: DateTime(2024, 9, 15),
      growthStage: 'Fruiting',
      bed: 'South Garden',
      soilType: 'Loam (Reddish Brown)',
      area: 0.7,
      areaUnit: 'acre',
      status: 'Active',
    ),
  ];

  Future<void> _handleSignOut() async {
    try {
      final dynamic authRepo = ref.read(authRepositoryProvider);
      await authRepo.signOut();
    } catch (_) {}
    if (mounted) context.go('/login');
  }

  Future<void> _handleDeletePlot(CropPlot plot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete crop plot?'),
        content: Text('Are you sure you want to remove "${plot.plotName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textOnPrimary,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final repo = ref.read(cropPlotRepositoryProvider);
        await repo.deletePlot(plot.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Crop plot removed successfully.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting plot: $e')),
          );
        }
      }
    }
  }

  void _openAddSheet([CropPlot? plot]) =>
      showAddCropPlotSheet(context, plot: plot);

  @override
  Widget build(BuildContext context) {
    final plotsAsync = ref.watch(cropPlotsStreamProvider);
    final user = ref.watch(authStateProvider).valueOrNull;

    final displayName = user?.fullName.isNotEmpty == true ? user!.fullName : 'Farmer';
    final displayEmail = user?.email.isNotEmpty == true ? user!.email : 'farmer@agrovision.lk';
    final regionParts = (user?.region ?? 'Kurunegala District').split('·');
    final district = regionParts.first.trim();
    final soil = user?.soilType.isNotEmpty == true ? user!.soilType : 'Loam (Reddish Brown)';
    final landSizeStr = (user?.landSize != null && user!.landSize > 0)
        ? '${user.landSize.toStringAsFixed(1)} acres'
        : '2.5 acres';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(context),
              const SizedBox(height: AppSpacing.md),
              ProfileHeader(
                name: displayName,
                email: displayEmail,
                role: 'Nightshade Specialist',
                season: "Maha '24",
                onEdit: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Edit profile is coming soon')),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FarmInfoCard(
                district: district.contains('District') ? district : '$district District',
                location: district.replaceAll('District', '').trim(),
                province: 'NW Province',
                soilType: soil,
                landSize: landSizeStr,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildCropPlotsSection(plotsAsync, user),
              const SizedBox(height: AppSpacing.md),
              SettingsSection(
                notificationsEnabled: _notificationsEnabled,
                onNotificationsChanged: (val) =>
                    setState(() => _notificationsEnabled = val),
                onLanguageTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Language settings')),
                ),
                onOfflineDataTap: () => ScaffoldMessenger.of(context)
                    .showSnackBar(
                      const SnackBar(
                        content: Text('Offline data is synchronized'),
                      ),
                    ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _handleSignOut,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    backgroundColor: AppColors.surface,
                  ),
                  icon: const Icon(
                    Icons.logout,
                    size: 20,
                    color: AppColors.error,
                  ),
                  label: Text(
                    'Log out',
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Text(
                  'AgroVision v2.4 (Maha Edition) · DOA Peradeniya Guidelines',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Back',
          child: InkWell(
            onTap: () => Navigator.of(context).canPop()
                ? Navigator.of(context).pop()
                : context.go('/home'),
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back,
                size: 20,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Text(
          'Profile',
          style: AppTextStyles.titleLarge.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: AppColors.outline.withValues(alpha: 0.8)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                'Offline mode',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCropPlotsSection(dynamic providerData, AppUser? user) {
    if (providerData is AsyncValue<List<CropPlot>>) {
      return providerData.when(
        data: (plots) {
          if (plots.isNotEmpty) {
            return _buildPlotsList(plots);
          }
          // If Firestore has no custom plots for this user yet, synthesize plot from user.region
          final userCrops = _cropsFromUser(user);
          if (userCrops.isNotEmpty) {
            return _buildPlotsList(userCrops);
          }
          return _buildPlotsList([]);
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
        error: (_, _) {
          final userCrops = _cropsFromUser(user);
          return _buildPlotsList(userCrops);
        },
      );
    }
    if (providerData is List<CropPlot>) {
      return _buildPlotsList(providerData.isNotEmpty ? providerData : _cropsFromUser(user));
    }
    return _buildPlotsList(_cropsFromUser(user));
  }

  List<CropPlot> _cropsFromUser(AppUser? user) {
    if (user == null || user.region.isEmpty) return [];
    final parts = user.region.split('·');
    if (parts.length < 2) return [];
    final cropNames = parts[1].split(',').map((c) => c.trim()).where((c) => c.isNotEmpty).toList();
    if (cropNames.isEmpty) return [];

    return cropNames.map((cropName) {
      return CropPlot(
        id: '${cropName.toLowerCase()}_plot',
        userId: user.uid,
        cropType: cropName,
        plotName: '$cropName · Plot A',
        variety: cropName == 'Eggplant' ? 'Padagoda' : (cropName == 'Tomato' ? 'Thilina var.' : 'Local var.'),
        plantedDate: DateTime.now().subtract(const Duration(days: 20)),
        growthStage: 'Vegetative',
        bed: 'Main Field',
        soilType: user.soilType.isNotEmpty ? user.soilType : 'Loam',
        area: user.landSize > 0 ? (user.landSize / cropNames.length) : 1.0,
        areaUnit: 'acre',
        status: 'Active',
      );
    }).toList();
  }

  Widget _buildPlotsList(List<CropPlot> plots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'My crop plots',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                '${plots.length} Active',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
            const Spacer(),
            Text(
              'Season Maha 2024',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (plots.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
            ),
            child: Center(
              child: Text(
                'No crop plots added yet. Tap below to add your first plot.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...plots.map(
            (plot) => CropPlotTile(
              plot: plot,
              onEdit: (p) => _openAddSheet(p),
              onDelete: (p) => _handleDeletePlot(p),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => _openAddSheet(),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              backgroundColor: AppColors.surface,
            ),
            icon: const Icon(Icons.add, size: 20, color: AppColors.primary),
            label: Text(
              'Add crop plot',
              style: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
