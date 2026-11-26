import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/team.dart';
import '../models/sticker.dart';
import '../providers/sticker_provider.dart';
import '../theme/app_theme.dart';
import '../services/export_service.dart';

class DashboardScreen extends ConsumerWidget {
  final Function(int) onTabChange;

  const DashboardScreen({
    super.key,
    required this.onTabChange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(albumProvider);
    final teams = state.teams;
    final stickers = state.stickers;

    final totalStickers = ref.watch(totalStickersCountProvider);
    final pastedStickers = ref.watch(pastedStickersCountProvider);
    final obtainedStickers = ref.watch(obtainedStickersCountProvider);
    final missingStickers = ref.watch(missingStickersCountProvider);
    final duplicateStickers = ref.watch(duplicateStickersCountProvider);
    final quarantineStickers = ref.watch(quarantineStickersCountProvider);

    final double completionPercent = totalStickers > 0 
        ? (obtainedStickers / totalStickers) 
        : 0.0;

    int totalRealStickers = 0;
    int rawUniqueStickers = 0;
    int rawDuplicateStickers = 0;

    final teamsMap = {for (final t in teams) t.id: t};

    for (final s in stickers) {
      final team = teamsMap[s.teamId];
      final bool isTeamConfirmed = team?.isConfirmed ?? true;
      final bool hasUpdateCopy = !s.isCalledUp && isTeamConfirmed && s.hasUpdateSetCopy;

      final int totalOfThis = s.count + s.goldCount + (hasUpdateCopy ? 1 : 0);
      totalRealStickers += totalOfThis;
      if (totalOfThis > 0) {
        rawUniqueStickers += 1;
        rawDuplicateStickers += (totalOfThis - 1);
      }
    }

    final int rawMissingStickers = totalStickers - rawUniqueStickers;

    final double duplicatePercent = totalRealStickers > 0
        ? (rawDuplicateStickers / totalRealStickers) * 100
        : 0.0;

    final double avgDuplicates = rawUniqueStickers > 0
        ? (rawDuplicateStickers / rawUniqueStickers)
        : 0.0;

    final double efficiencyPercent = totalRealStickers > 0
        ? (rawUniqueStickers / totalRealStickers) * 100
        : 0.0;

    // Group teams by group
    final Map<String, List<Team>> teamsByGroup = {};
    for (final team in teams) {
      teamsByGroup.putIfAbsent(team.group, () => []).add(team);
    }

    final List<String> sortedGroups = [];
    for (final team in teams) {
      if (!sortedGroups.contains(team.group)) {
        sortedGroups.add(team.group);
      }
    }

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '¡Hola ${state.username.isEmpty ? "Coleccionista" : state.username}!',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Laminitas Tracker',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 28,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Progress Card (Premium Circle UI)
              _buildProgressCard(context, completionPercent, obtainedStickers, totalStickers),
              const SizedBox(height: 25),



              // Counters Section
              Text(
                'Resumen de Colección',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 12),
              
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      context: context,
                      title: 'Figuras Únicas',
                      value: rawUniqueStickers.toString(),
                      icon: Icons.check_circle_outline,
                      color: AppTheme.normalGreen,
                      subtitle: 'Pegadas o no',
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildStatCard(
                      context: context,
                      title: 'Faltantes',
                      value: rawMissingStickers.toString(),
                      icon: Icons.help_outline_rounded,
                      color: AppTheme.dangerRed,
                      subtitle: 'Por conseguir',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      context: context,
                      title: 'Repetidas',
                      value: rawDuplicateStickers.toString(),
                      icon: Icons.copy_all_rounded,
                      color: AppTheme.primaryLight,
                      subtitle: 'Promedio: ${avgDuplicates.toStringAsFixed(2)} c/u',
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildStatCard(
                      context: context,
                      title: 'Eficiencia (%)',
                      value: '${efficiencyPercent.toStringAsFixed(1)}%',
                      icon: Icons.star_border_rounded,
                      color: AppTheme.warningOrange,
                      subtitle: '$rawUniqueStickers de $totalRealStickers son únicas',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              _buildGroupsSection(context, ref, sortedGroups, teamsByGroup, stickers),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupsSection(
    BuildContext context, 
    WidgetRef ref,
    List<String> groups, 
    Map<String, List<Team>> teamsByGroup, 
    List<Sticker> stickers,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Text(
            'Progreso por Grupos',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
          ),
        ),
        ...groups.map((groupName) {
          final groupTeams = teamsByGroup[groupName] ?? [];
          return Container(
            margin: const EdgeInsets.only(bottom: 20.0),
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.surfaceLight, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Group Header
                Text(
                  groupName.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: AppTheme.primaryLight,
                  ),
                ),
                const SizedBox(height: 12),
                // Grid of 4 teams (or full width if 1 team)
                if (groupTeams.length == 1)
                  _buildTeamProgressCard(context, ref, groupTeams[0], stickers, isFullWidth: true)
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 2.2, // wide aspect ratio for compact row + progress bar
                    ),
                    itemCount: groupTeams.length,
                    itemBuilder: (context, idx) {
                      return _buildTeamProgressCard(context, ref, groupTeams[idx], stickers, isFullWidth: false);
                    },
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTeamProgressCard(
    BuildContext context, 
    WidgetRef ref,
    Team team, 
    List<Sticker> stickers, 
    {required bool isFullWidth}
  ) {
    final state = ref.read(albumProvider);
    final teamStickers = stickers.where((s) => s.teamId == team.id).toList();
    final obtainedCount = teamStickers.where((s) => s.isObtainedWithContext(isMcdonaldsEnabled: state.isMcdonaldsEnabled)).length;
    final totalCount = teamStickers.length;
    final double percent = totalCount > 0 ? (obtainedCount / totalCount) * 100 : 0.0;
    final double fraction = totalCount > 0 ? (obtainedCount / totalCount) : 0.0;

    return InkWell(
      onTap: () {
        ref.read(selectedTeamFocusProvider.notifier).state = team.id;
        onTabChange(1); // Index 1 is the Inventory screen
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.surfaceLight, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Emoji + Name
          Row(
            children: [
              Text(
                team.flagEmoji,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  team.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Progress Bar + Percentage
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 4,
                    backgroundColor: AppTheme.surfaceLight,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      percent == 100 ? AppTheme.normalGreen : AppTheme.primaryLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${percent.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: percent == 100 ? AppTheme.normalGreen : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

  Widget _buildProgressCard(
    BuildContext context, 
    double percent, 
    int pasted, 
    int total,
  ) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.surface, Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.surfaceLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Progress Indicator
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: CircularProgressIndicator(
                  value: percent,
                  strokeWidth: 10,
                  backgroundColor: AppTheme.background,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                ),
              ),
              Text(
                '${(percent * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(width: 24),
          // Progress text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Progreso Total',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Has conseguido $pasted de un total de $total láminas.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: percent,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(10),
                  backgroundColor: AppTheme.background,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildStatCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

}
