import '../services/update_set_data.dart';
import 'grid_playground_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/team.dart';
import '../models/sticker.dart';
import '../providers/sticker_provider.dart';
import '../theme/app_theme.dart';
import 'dart:async';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  // Store the expanded state of each team ID
  final Map<String, bool> _expandedTeams = {};

  // Store GlobalKeys for each team to allow scroll-to-element
  final Map<String, GlobalKey> _teamKeys = {};

  String? _flashingTeamId;
  String? _activeStickerId;
  
  // Fast scroller state
  Team? _hoveredTeam;
  double _hoverY = 0.0;
  final ScrollController _scrollController = ScrollController();

  Future<void> _flashTeam(String teamId) async {
    if (!mounted) return;
    for (int i = 0; i < 2; i++) {
      setState(() => _flashingTeamId = teamId);
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      setState(() => _flashingTeamId = null);
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
    }
  }

  void _scrollToTeam(String teamId) {
    final key = _teamKeys[teamId];
    if (key != null && key.currentContext != null) {
      final context = key.currentContext!;
      final renderObject = context.findRenderObject();
      final scrollableState = Scrollable.of(context);
      if (renderObject != null) {
        final viewport = RenderAbstractViewport.of(renderObject);
        final targetOffset = viewport.getOffsetToReveal(renderObject, 0.0).offset;
        final finalOffset = (targetOffset - 12.0).clamp(0.0, scrollableState.position.maxScrollExtent);
        
        scrollableState.position.animateTo(
          finalOffset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(albumProvider);
    final teams = state.teams;
    final stickers = state.stickers;

    // Check if there is a team we need to expand and focus
    final focusedTeamId = ref.watch(selectedTeamFocusProvider);
    if (focusedTeamId != null) {
      _expandedTeams[focusedTeamId] = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // Wait for the ExpansionTile's expansion animation to finish (approx 200ms)
        await Future.delayed(const Duration(milliseconds: 250));
        if (!mounted) return;

        final key = _teamKeys[focusedTeamId];
        if (key != null && key.currentContext != null) {
          final context = key.currentContext!;
          final renderObject = context.findRenderObject();
          final scrollableState = Scrollable.of(context);
          if (renderObject != null) {
            final viewport = RenderAbstractViewport.of(renderObject);
            final targetOffset = viewport.getOffsetToReveal(renderObject, 0.0).offset;
            
            // Subtract 12px (which is exactly the bottom margin of the previous card)
            // so we see a nice top margin without seeing the previous card at all.
            final finalOffset = (targetOffset - 12.0).clamp(0.0, scrollableState.position.maxScrollExtent);
            
            await scrollableState.position.animateTo(
              finalOffset,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
            
            _flashTeam(focusedTeamId);
          }
        }
        ref.read(selectedTeamFocusProvider.notifier).state = null;
      });
    }

    final List<dynamic> displayItems = [];
    String? currentGroup;
    for (final team in teams) {
      if (team.group != currentGroup) {
        currentGroup = team.group;
        displayItems.add(currentGroup);
      }
      displayItems.add(team);
    }

    return Stack(
      children: [
        Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.only(left: 16.0, right: 36.0, top: 12.0, bottom: 100.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 24.0, top: 16.0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Registro de Laminitas',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      if (state.isCodesViewEnabled) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.help_outline_rounded, color: AppTheme.primaryLight),
                          tooltip: 'Leyenda de íconos',
                          onPressed: () => _showLegendDialog(context),
                        ),
                        IconButton(
                          icon: const Icon(Icons.science_outlined, color: AppTheme.primaryLight),
                          tooltip: 'Probar Vistas Grid',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (context) => const GridPlaygroundScreen()),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                ...displayItems.map<Widget>((item) {
            if (item is String) {
              return _buildGroupHeader(context, item);
            }

            final team = item as Team;
            final teamStickers = stickers.where((s) => s.teamId == team.id).toList();
            
            final int obtainedInTeam = teamStickers.where((s) => s.isObtainedWithContext(isMcdonaldsEnabled: state.isMcdonaldsEnabled)).length;
            final int totalInTeam = teamStickers.length;
            final double percent = totalInTeam > 0 ? (obtainedInTeam / totalInTeam) * 100 : 0.0;

            final key = _teamKeys.putIfAbsent(team.id, () => GlobalKey());

            return Card(
              key: key,
              margin: const EdgeInsets.only(bottom: 12.0),
              clipBehavior: Clip.antiAlias,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                color: _flashingTeamId == team.id ? AppTheme.normalGreen.withOpacity(0.3) : AppTheme.surface,
                child: ExpansionTile(
                  key: PageStorageKey<String>(team.id),
                  initiallyExpanded: _expandedTeams[team.id] ?? false,
                  onExpansionChanged: (expanded) {
                    setState(() {
                      _expandedTeams[team.id] = expanded;
                    });
                  },
                  shape: const Border(),
                  collapsedShape: const Border(),
                  backgroundColor: Colors.transparent,
                  collapsedBackgroundColor: Colors.transparent,
                title: Text(
                  '${team.flagEmoji}  ${team.name}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppTheme.textPrimary,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: totalInTeam > 0 ? obtainedInTeam / totalInTeam : 0.0,
                              minHeight: 6,
                              backgroundColor: AppTheme.background,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                percent == 100 ? AppTheme.normalGreen : AppTheme.primaryLight,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$obtainedInTeam/$totalInTeam (${percent.toStringAsFixed(0)}%)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                trailing: SizedBox(
                  width: ref.watch(albumProvider).updateSetMode == UpdateSetMode.quarantine ? 110 : 40,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (ref.watch(albumProvider).updateSetMode == UpdateSetMode.quarantine) ...[
                        // Official confirmation icon indicator
                        Icon(
                          team.isConfirmed ? Icons.verified_user : Icons.supervised_user_circle_outlined,
                          color: team.isConfirmed ? AppTheme.primaryLight : AppTheme.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                      ],
                      // Standard arrow
                      Icon(
                        _expandedTeams[team.id] ?? false
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppTheme.textSecondary,
                      ),
                    ],
                  ),
                ),
                children: [
                  // List of stickers
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: state.isCodesViewEnabled
                        ? GridView.builder(
                            key: PageStorageKey<String>('grid_${team.id}'),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 1.0,
                            ),
                            itemCount: teamStickers.length,
                            itemBuilder: (context, idx) {
                              return _buildStickerSquare(teamStickers[idx], team);
                            },
                          )
                        : ListView.builder(
                            key: PageStorageKey<String>('list_${team.id}'),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: teamStickers.length,
                            itemBuilder: (context, idx) {
                              final sticker = teamStickers[idx];
                              final isUpdateSetEnabled = ref.watch(albumProvider).updateSetMode != UpdateSetMode.none;
                              final replacementName = UpdateSetData.getReplacementName(sticker.id);
                              
                              if (isUpdateSetEnabled && replacementName != null) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: _buildUpdateSetPair(context, ref, sticker, team.isConfirmed, replacementName),
                                );
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: _buildStickerCard(context, sticker, team.isConfirmed),
                              );
                            },
                          ),
                  ),
                ],
              ),
             ),
            );
          }).toList(),
        ],
      ),
    ),
  ),
),
      // Right Sidebar (Flags Fast Scroller) overlapping the entire height
      Positioned(
        right: 0,
        top: 0,
        bottom: 0,
        width: 30,
        child: SafeArea(
          child: _FastFlagScroller(
            teams: teams,
            onScrollToTeam: _scrollToTeam,
            onHoverTeam: (team, y) {
              setState(() {
                _hoveredTeam = team;
                _hoverY = y ?? 0.0;
              });
            },
          ),
        ),
      ),
    ],
   );
}

  Widget _buildGroupHeader(BuildContext context, String groupName) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 12.0, left: 4.0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            groupName.toUpperCase(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: AppTheme.primaryLight,
            ),
          ),
        ],
      ),
    );
  }

  void _showIncrementSnackBar(BuildContext context, WidgetRef ref, Sticker sticker, int newCount, int newGoldCount) {
    final state = ref.read(albumProvider);
    final team = state.teams.firstWhere((t) => t.id == sticker.teamId);
    final bool isTeamConfirmed = team.isConfirmed;

    final updateMode = state.updateSetMode;
    final bool isUncalledPlayer = isTeamConfirmed && !sticker.isCalledUp;
    final bool isMcdonalds13 = state.isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC';

    String message = "";
    Color bgColor = AppTheme.primary;
    IconData icon = Icons.info_outline;

    if (isMcdonalds13) {
      final int total = newCount + newGoldCount;
      if (total == 1) {
        message = "¡Pegar! Pégala en el álbum.";
        bgColor = AppTheme.normalGreen;
        icon = Icons.check_circle_outline_rounded;
      } else {
        message = "¡Repetida! Disponible para intercambio.";
        bgColor = AppTheme.primaryLight;
        icon = Icons.copy_all_rounded;
      }
    } else if (isUncalledPlayer && updateMode == UpdateSetMode.quarantine) {
      if (sticker.hasUpdateSetCopy) {
        if (newCount == 1) {
          message = "¡Guardar! Mantén esta lámina en cuarentena intacta.";
          bgColor = AppTheme.normalGreen;
          icon = Icons.verified_rounded;
        } else {
          message = "¡Repetida! Disponible para intercambio.";
          bgColor = AppTheme.primaryLight;
          icon = Icons.copy_all_rounded;
        }
      } else {
        if (newCount == 1) {
          message = "¡Guardar! Mantén esta lámina en cuarentena (no pegar).";
          bgColor = AppTheme.warningOrange;
          icon = Icons.lock_rounded;
        } else if (newCount == 2) {
          message = "¡Pegar! Pégala en el álbum (ya tienes la de cuarentena).";
          bgColor = AppTheme.normalGreen;
          icon = Icons.check_circle_rounded;
        } else {
          message = "¡Repetida! Disponible para intercambio.";
          bgColor = AppTheme.primaryLight;
          icon = Icons.copy_all_rounded;
        }
      }
    } else if (isUncalledPlayer && updateMode == UpdateSetMode.quarantineSimple) {
      if (newCount == 1) {
        message = "¡Advertencia! No pegues esta lámina, el jugador no fue convocado.";
        bgColor = AppTheme.warningOrange;
        icon = Icons.lock_clock_rounded;
      } else {
        message = "¡Repetida! Disponible para intercambio.";
        bgColor = AppTheme.primaryLight;
        icon = Icons.copy_all_rounded;
      }
    } else if (isUncalledPlayer && updateMode == UpdateSetMode.exclusion) {
      message = "¡Excluido! Este jugador ya no va en el álbum.";
      bgColor = AppTheme.dangerRed;
      icon = Icons.block_flipped;
    } else {
      if (newCount == 1) {
        message = "¡Pegar! Pégala en el álbum.";
        bgColor = AppTheme.normalGreen;
        icon = Icons.check_circle_outline_rounded;
      } else {
        message = "¡Repetida! Disponible para intercambio.";
        bgColor = AppTheme.primaryLight;
        icon = Icons.copy_all_rounded;
      }
    }

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "${sticker.id}: $message",
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: bgColor,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _handleIncrementSticker(BuildContext context, WidgetRef ref, Sticker sticker, bool isMcdonaldsEnabled) {
    if (isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC') {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Registrar Foto de Equipo (${sticker.id})'),
            content: const Text('¿Qué tipo de lámina estás registrando?'),
            actionsPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        ref.read(albumProvider.notifier).incrementSticker(sticker.id);
                        _showIncrementSnackBar(context, ref, sticker, sticker.count + 1, sticker.goldCount);
                      },
                      child: const Text('Celeste'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        ref.read(albumProvider.notifier).incrementGoldSticker(sticker.id);
                        _showIncrementSnackBar(context, ref, sticker, sticker.count, sticker.goldCount + 1);
                      },
                      child: const Text('Dorada'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    } else {
      ref.read(albumProvider.notifier).incrementSticker(sticker.id);
      _showIncrementSnackBar(context, ref, sticker, sticker.count + 1, sticker.goldCount);
    }
  }

  void _handleDecrementSticker(BuildContext context, WidgetRef ref, Sticker sticker, bool isMcdonaldsEnabled) {
    if (isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC') {
      if (sticker.count > 0 && sticker.goldCount > 0) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text('Restar Foto de Equipo (${sticker.id})'),
              content: const Text('¿Qué tipo de lámina deseas restar?'),
              actionsPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          ref.read(albumProvider.notifier).decrementSticker(sticker.id);
                        },
                        child: const Text('Celeste'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          ref.read(albumProvider.notifier).decrementGoldSticker(sticker.id);
                        },
                        child: const Text('Dorada'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      } else if (sticker.goldCount > 0) {
        ref.read(albumProvider.notifier).decrementGoldSticker(sticker.id);
      } else {
        ref.read(albumProvider.notifier).decrementSticker(sticker.id);
      }
    } else {
      ref.read(albumProvider.notifier).decrementSticker(sticker.id);
    }
  }

  Widget _buildStickerCard(BuildContext context, Sticker sticker, bool isTeamConfirmed, {String? overrideName, bool isSubCard = false}) {
    // Determine visual colors
    Color cardBg = AppTheme.surfaceLight;
    Color borderCol = AppTheme.surfaceLight;
    Widget? stateIcon;
    String stateText = "";
    Color stateTextColor = AppTheme.textSecondary;

    final albumState = ref.read(albumProvider);
    final bool applyQuarantine = albumState.updateSetMode == UpdateSetMode.quarantine && isTeamConfirmed && !sticker.isCalledUp;
    final bool applyQuarantineSimple = albumState.updateSetMode == UpdateSetMode.quarantineSimple && isTeamConfirmed && !sticker.isCalledUp;
    final bool applyExclusion = albumState.updateSetMode == UpdateSetMode.exclusion && isTeamConfirmed && !sticker.isCalledUp;
    final bool isMcdonalds13 = albumState.isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC';
    final bool isTargetTeam = Sticker.isMcdonaldsTargetTeam(sticker.teamId);

    if (isMcdonalds13) {
      stateText = ('🟦' * sticker.count) + ('🟨' * sticker.goldCount);
      if (sticker.isNotPastedYet && (sticker.count > 0 || sticker.goldCount > 0)) {
        stateText += " (No pegada)";
      }
      stateIcon = null;
      if (sticker.count == 0 && sticker.goldCount == 0) {
        cardBg = AppTheme.surfaceLight.withOpacity(0.4);
        borderCol = AppTheme.surfaceLight;
        stateText = "Faltante";
      } else if (sticker.isNotPastedYet) {
        cardBg = AppTheme.warningOrange.withOpacity(0.06);
        borderCol = AppTheme.warningOrange.withOpacity(0.3);
        stateTextColor = AppTheme.warningOrange;
      } else if (sticker.count > 0 && sticker.goldCount > 0) {
        final int total = sticker.count + sticker.goldCount;
        if (total > (isTargetTeam ? 2 : 1)) {
          cardBg = AppTheme.primary.withOpacity(0.08);
          borderCol = AppTheme.primaryLight.withOpacity(0.4);
        } else {
          cardBg = AppTheme.normalGreen.withOpacity(0.08);
          borderCol = AppTheme.normalGreen.withOpacity(0.4);
        }
      } else {
        if (isTargetTeam) {
          cardBg = AppTheme.warningOrange.withOpacity(0.12);
          borderCol = AppTheme.warningOrange.withOpacity(0.5);
        } else {
          if (sticker.count == 1) {
            cardBg = AppTheme.normalGreen.withOpacity(0.05);
            borderCol = AppTheme.normalGreen.withOpacity(0.25);
          } else {
            cardBg = AppTheme.warningOrange.withOpacity(0.12);
            borderCol = AppTheme.warningOrange.withOpacity(0.5);
          }
        }
      }
    } else if (applyQuarantine) {
      // Color scheme for No Convocado (Orange/Red tints)
      if (sticker.count == 0) {
        cardBg = AppTheme.dangerRed.withOpacity(0.08);
        borderCol = AppTheme.dangerRed.withOpacity(0.3);
        stateIcon = const Icon(Icons.warning_amber_rounded, color: AppTheme.dangerRed, size: 16);
        stateText = "Faltante (No Convocado)";
        stateTextColor = AppTheme.dangerRed;
      } else if (sticker.count == 1) {
        if (sticker.isPastedPrematurely) {
          cardBg = AppTheme.normalGreen.withOpacity(0.08);
          borderCol = AppTheme.normalGreen.withOpacity(0.4);
          stateIcon = const Icon(Icons.check_circle_rounded, color: AppTheme.normalGreen, size: 16);
          stateText = "Pegada prematuramente (Sin repuesto)";
          stateTextColor = AppTheme.normalGreen;
        } else {
          cardBg = AppTheme.warningOrange.withOpacity(0.12);
          borderCol = AppTheme.warningOrange.withOpacity(0.5);
          stateIcon = const Icon(Icons.lock_rounded, color: AppTheme.warningOrange, size: 16);
          stateText = "En Cuarentena (x1)";
          stateTextColor = AppTheme.warningOrange;
        }
      } else {
        // count >= 2
        cardBg = AppTheme.savedBlue.withOpacity(0.08);
        borderCol = AppTheme.savedBlue.withOpacity(0.4);
        stateIcon = const Icon(Icons.bookmark_rounded, color: AppTheme.savedBlue, size: 16);
        stateText = sticker.isNotPastedYet
            ? "No pegada aún (x${sticker.count})"
            : (sticker.count > 2 ? "Lista + Repetida" : "Lista para pegar (x2)");
        stateTextColor = AppTheme.savedBlue;
      }
    } else if (applyExclusion) {
      if (sticker.count == 0) {
        cardBg = AppTheme.surfaceLight.withOpacity(0.2);
        borderCol = AppTheme.surfaceLight.withOpacity(0.5);
        stateIcon = const Icon(Icons.block_flipped, color: AppTheme.textSecondary, size: 16);
        stateText = "Excluido";
        stateTextColor = AppTheme.textSecondary;
      } else {
        cardBg = AppTheme.dangerRed.withOpacity(0.08);
        borderCol = AppTheme.dangerRed.withOpacity(0.4);
        stateIcon = const Icon(Icons.block_flipped, color: AppTheme.dangerRed, size: 16);
        stateText = "Excluido (x${sticker.count})";
        stateTextColor = AppTheme.dangerRed;
      }
    } else if (applyQuarantineSimple) {
      if (sticker.count == 0) {
        cardBg = AppTheme.surfaceLight.withOpacity(0.4);
        borderCol = AppTheme.surfaceLight;
        stateText = "Faltante";
      } else {
        cardBg = AppTheme.warningOrange.withOpacity(0.08);
        borderCol = AppTheme.warningOrange.withOpacity(0.4);
        stateIcon = const Icon(Icons.lock_clock_rounded, color: AppTheme.warningOrange, size: 16);
        stateText = "Retenida (x${sticker.count})";
        stateTextColor = AppTheme.warningOrange;
      }
    } else {
      // Normal Sticker colors
      if (sticker.isPastedWithContext(isTeamConfirmed, ref.watch(albumProvider).updateSetMode) && sticker.count == 0) {
        cardBg = AppTheme.normalGreen.withOpacity(0.05);
        borderCol = AppTheme.normalGreen.withOpacity(0.25);
        stateIcon = const Icon(Icons.check_circle_outline_rounded, color: AppTheme.normalGreen, size: 16);
        stateText = "Set Actualización";
        stateTextColor = AppTheme.normalGreen;
      } else if (sticker.count == 0) {
        cardBg = AppTheme.surfaceLight.withOpacity(0.4);
        borderCol = AppTheme.surfaceLight;
        stateText = "Faltante";
      } else if (sticker.count == 1) {
        if (sticker.isNotPastedYet) {
          cardBg = AppTheme.warningOrange.withOpacity(0.06);
          borderCol = AppTheme.warningOrange.withOpacity(0.3);
          stateIcon = const Icon(Icons.info_outline_rounded, color: AppTheme.warningOrange, size: 16);
          stateText = "Lo tengo pero no lo he pegado";
          stateTextColor = AppTheme.warningOrange;
        } else {
          cardBg = AppTheme.normalGreen.withOpacity(0.05);
          borderCol = AppTheme.normalGreen.withOpacity(0.25);
          stateIcon = const Icon(Icons.check_circle_outline_rounded, color: AppTheme.normalGreen, size: 16);
          stateText = "En Álbum (x1)";
          stateTextColor = AppTheme.normalGreen;
        }
      } else {
        cardBg = AppTheme.primary.withOpacity(0.08);
        borderCol = AppTheme.primaryLight.withOpacity(0.4);
        stateIcon = const Icon(Icons.copy_all_rounded, color: AppTheme.primaryLight, size: 16);
        stateText = sticker.isNotPastedYet
            ? "No pegada aún (x${sticker.count})"
            : "Repetida (x${sticker.count})";
        stateTextColor = AppTheme.primaryLight;
      }
    }

    return GestureDetector(
      onLongPress: () => _showEditStickerDialog(context, sticker),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderCol, width: 1.2),
        ),
        padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: isSubCard ? 6.0 : 8.0),
        child: Row(
          children: [
            // Code badge
            Container(
              width: 55,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  sticker.id,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Name and status details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          overrideName ?? sticker.effectivePlayerName(ref.read(albumProvider).updateSetMode),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      if (stateIcon != null) ...[
                        const SizedBox(width: 6),
                        stateIcon,
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stateText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: stateTextColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Incrementor/Decrementor Row
            Row(
              children: [
                _buildCountButton(
                  icon: Icons.remove,
                  onTap: (sticker.count > 0 || (albumState.isMcdonaldsEnabled && sticker.number == 13 && sticker.goldCount > 0))
                      ? () => _handleDecrementSticker(context, ref, sticker, albumState.isMcdonaldsEnabled)
                      : null,
                ),
                Container(
                  width: 32,
                  alignment: Alignment.center,
                  child: Text(
                    isMcdonalds13 ? (sticker.count + sticker.goldCount).toString() : sticker.count.toString(),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                _buildCountButton(
                  icon: Icons.add,
                  onTap: () => _handleIncrementSticker(context, ref, sticker, albumState.isMcdonaldsEnabled),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpdateSetPair(BuildContext context, WidgetRef ref, Sticker sticker, bool isTeamConfirmed, String replacementName) {
    if (sticker.hasUpdateSetCopy) {
      // Main: Updated Player (No +/-, Has Ticket)
      // Sub: Original Player (Indented, Has +/-)
      return Column(
        children: [
          _buildSpecialUpdateCard(context, sticker, replacementName, true),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 32.0),
            child: _buildStickerCard(context, sticker, isTeamConfirmed, overrideName: sticker.playerName, isSubCard: true),
          ),
        ],
      );
    } else {
      // Main: Original Player (Has +/-)
      // Sub: Updated Player (Indented, No +/-, Has 'X')
      return Column(
        children: [
          _buildStickerCard(context, sticker, isTeamConfirmed, overrideName: sticker.playerName),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 32.0),
            child: _buildSpecialUpdateCard(context, sticker, replacementName, false),
          ),
        ],
      );
    }
  }

  Widget _buildSpecialUpdateCard(BuildContext context, Sticker sticker, String playerName, bool isObtained) {
    return Container(
      decoration: BoxDecoration(
        color: isObtained ? AppTheme.normalGreen.withOpacity(0.05) : AppTheme.surfaceLight.withOpacity(0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isObtained ? AppTheme.normalGreen.withOpacity(0.25) : AppTheme.surfaceLight,
          width: 1.2,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      child: Row(
        children: [
          Container(
            width: 55,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                sticker.id,
                style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        playerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isObtained ? Icons.check_circle_outline_rounded : Icons.close_rounded, 
                      color: isObtained ? AppTheme.normalGreen : AppTheme.textSecondary, 
                      size: 16
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isObtained ? "Set Actualización (Obtenido)" : "Set Actualización (No obtenido)",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isObtained ? AppTheme.normalGreen : AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountButton({required IconData icon, VoidCallback? onTap}) {
    final bool disabled = onTap == null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: disabled ? Colors.transparent : AppTheme.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: disabled ? AppTheme.background : AppTheme.surfaceLight,
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: disabled ? AppTheme.textSecondary.withOpacity(0.3) : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  void _showEditStickerDialog(BuildContext context, Sticker sticker) {
    final state = ref.read(albumProvider);
    final team = state.teams.firstWhere(
      (t) => t.id == sticker.teamId,
      orElse: () => Team(id: '', name: '', group: '', isConfirmed: true, flagEmoji: ''),
    );
    final bool isTeamConfirmed = team.isConfirmed;
    final bool applyQuarantine = state.updateSetMode == UpdateSetMode.quarantine && isTeamConfirmed && !sticker.isCalledUp;
    
    bool isMcdonalds13 = state.isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC';
    bool hasBoth = isMcdonalds13 && sticker.count > 0 && sticker.goldCount > 0;

    bool celesteNotPasted = sticker.isNotPastedYet;
    bool goldNotPasted = sticker.isGoldNotPastedYet;
    bool celesteExchangeable = sticker.isExchangeableWhenNotPasted;
    bool goldExchangeable = sticker.isGoldExchangeableWhenNotPasted;
    bool celesteNotToExchange = sticker.isNotToExchange;
    bool goldNotToExchange = sticker.isGoldNotToExchange;
    bool isPastedPrematurelyVal = sticker.isPastedPrematurely;
    bool wantsExtraCopyVal = sticker.wantsExtraCopy;

    String extraLabel(bool c, bool g) {
      if (hasBoth) {
        if (c && g) return ' (Ambas)';
        if (c) return ' (Solo Celeste)';
        if (g) return ' (Solo Dorada)';
      }
      return '';
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final int totalCopies = sticker.count + sticker.goldCount;
            final bool showNotPasted = totalCopies >= 1;
            final int dups = sticker.duplicateCountWithContext(
              isTeamConfirmed: isTeamConfirmed,
              updateSetMode: state.updateSetMode,
              isMcdonaldsEnabled: state.isMcdonaldsEnabled,
            );
            final bool canNotExchange = totalCopies > 1 || dups > 0;
            final bool showPastedPrematurely = applyQuarantine && totalCopies == 1;
            
            bool isNotPastedYetVal = celesteNotPasted || goldNotPasted;
            bool isExchangeableWhenNotPastedVal = celesteExchangeable || goldExchangeable;
            bool isNotToExchangeVal = celesteNotToExchange || goldNotToExchange;

            Future<void> handleCheckChange(
              String title,
              bool currentVal,
              bool? newVal,
              void Function(bool applyCeleste, bool applyGold) applyState,
            ) async {
              if (newVal == null) return;
              if (!newVal) {
                applyState(false, false);
                return;
              }
              
              if (hasBoth) {
                int? choice = await showDialog<int>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    title: const Text('¿A cuál aplicar?'),
                    content: Text('Tienes ambas versiones. ¿A cuál deseas aplicar "$title"?'),
                    actions: [
                      TextButton(child: const Text('A la Celeste', style: TextStyle(color: AppTheme.primaryLight)), onPressed: () => Navigator.of(ctx).pop(1)),
                      TextButton(child: const Text('A la Dorada', style: TextStyle(color: AppTheme.warningOrange)), onPressed: () => Navigator.of(ctx).pop(2)),
                      TextButton(child: const Text('A ambas', style: TextStyle(color: AppTheme.textPrimary)), onPressed: () => Navigator.of(ctx).pop(3)),
                    ],
                  )
                );
                if (choice == null) return;
                applyState(choice == 1 || choice == 3, choice == 2 || choice == 3);
              } else {
                if (isMcdonalds13 && sticker.goldCount > 0 && sticker.count == 0) {
                   applyState(false, true);
                } else {
                   applyState(true, false);
                }
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text('Lámina ${sticker.id}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sticker.effectivePlayerName(state.updateSetMode),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  if (showNotPasted) ...[
                    const SizedBox(height: 16),
                    const Text(
                      '📁 TU COPIA DEL ÁLBUM',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryLight,
                      ),
                    ),
                    RadioListTile<bool>(
                      title: Text('Pegada en el álbum' + extraLabel(!celesteNotPasted, !goldNotPasted)),
                      subtitle: const Text('La copia base ya está pegada físicamente en tu colección.'),
                      value: false,
                      groupValue: isNotPastedYetVal,
                      activeColor: AppTheme.primary,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        if (val != null) {
                          handleCheckChange("Pegada en el álbum", isNotPastedYetVal, val, (c, g) {
                            setStateDialog(() {
                              celesteNotPasted = c;
                              goldNotPasted = g;
                            });
                          });
                        }
                      },
                    ),
                    RadioListTile<bool>(
                      title: Text('Sin pegar (Guardada)' + extraLabel(celesteNotPasted, goldNotPasted)),
                      subtitle: const Text('Tienes la lámina pero no la has pegado. (Añade a Guardadas).'),
                      value: true,
                      groupValue: isNotPastedYetVal,
                      activeColor: AppTheme.warningOrange,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        if (val != null) {
                          handleCheckChange("Sin pegar", isNotPastedYetVal, val, (c, g) {
                            setStateDialog(() {
                              celesteNotPasted = c;
                              goldNotPasted = g;
                              if (!c) celesteExchangeable = false;
                              if (!g) goldExchangeable = false;
                            });
                          });
                        }
                      },
                    ),
                    if (isNotPastedYetVal)
                      Padding(
                        padding: const EdgeInsets.only(left: 32.0),
                        child: CheckboxListTile(
                          title: Text('Ofrecer en intercambios' + extraLabel(celesteExchangeable, goldExchangeable)),
                          subtitle: const Text('Ofrecer a pesar de no estar pegada. (Pasa a Intercambiables).'),
                          value: isExchangeableWhenNotPastedVal,
                          activeColor: AppTheme.primaryLight,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            handleCheckChange("Ofrecer en intercambios", isExchangeableWhenNotPastedVal, val, (c, g) {
                              setStateDialog(() {
                                if (celesteNotPasted) celesteExchangeable = c;
                                if (goldNotPasted) goldExchangeable = g;
                              });
                            });
                          },
                        ),
                      ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.0),
                      child: Divider(color: AppTheme.surfaceLight),
                    ),
                    const Text(
                      '🔁 TUS COPIAS REPETIDAS',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryLight,
                      ),
                    ),
                    CheckboxListTile(
                      title: Text('Ocultar de intercambios' + extraLabel(celesteNotToExchange, goldNotToExchange)),
                      subtitle: Text(canNotExchange 
                          ? 'Reserva una copia extra para ti. (Añade a Guardadas).' 
                          : 'Reserva una copia extra. (Bloqueado: no tienes repetidas)'),
                      value: isNotToExchangeVal,
                      activeColor: AppTheme.primaryLight,
                      contentPadding: EdgeInsets.zero,
                      enabled: canNotExchange,
                      onChanged: canNotExchange ? (val) {
                        handleCheckChange("Ocultar de intercambios", isNotToExchangeVal, val, (c, g) {
                          setStateDialog(() {
                            celesteNotToExchange = c;
                            goldNotToExchange = g;
                          });
                        });
                      } : null,
                    ),
                    CheckboxListTile(
                      title: const Text('Conseguir una copia extra'),
                      subtitle: const Text('Márcala como faltante para guardarte una extra.'),
                      value: wantsExtraCopyVal,
                      activeColor: AppTheme.primaryLight,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        if (val != null) {
                          setStateDialog(() {
                            wantsExtraCopyVal = val;
                          });
                        }
                      },
                    ),
                  ],
                  if (showPastedPrematurely) ...[
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      title: const Text('Pegada por error (Falta repuesto)'),
                      subtitle: const Text('Ya la pegaste y necesitas recuperar la copia de colección.'),
                      value: isPastedPrematurelyVal,
                      activeColor: AppTheme.normalGreen,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        if (val != null) {
                          setStateDialog(() {
                            isPastedPrematurelyVal = val;
                          });
                        }
                      },
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                TextButton(
                  child: const Text('Guardar', style: TextStyle(color: AppTheme.primaryLight)),
                  onPressed: () {
                    final notifier = ref.read(albumProvider.notifier);
                    if (sticker.isNotPastedYet != celesteNotPasted) notifier.toggleNotPastedYet(sticker.id);
                    if (sticker.isGoldNotPastedYet != goldNotPasted) notifier.toggleGoldNotPastedYet(sticker.id);
                    
                    if (sticker.isExchangeableWhenNotPasted != celesteExchangeable) notifier.toggleExchangeableWhenNotPasted(sticker.id);
                    if (sticker.isGoldExchangeableWhenNotPasted != goldExchangeable) notifier.toggleGoldExchangeableWhenNotPasted(sticker.id);
                    
                    if (sticker.isNotToExchange != celesteNotToExchange) notifier.toggleNotToExchange(sticker.id);
                    if (sticker.isGoldNotToExchange != goldNotToExchange) notifier.toggleGoldNotToExchange(sticker.id);
                    
                    if (sticker.isPastedPrematurely != isPastedPrematurelyVal) notifier.togglePastedPrematurely(sticker.id);
                    if (sticker.wantsExtraCopy != wantsExtraCopyVal) notifier.toggleWantsExtraCopy(sticker.id);
                    
                    Navigator.of(context).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }


  Widget _buildStickerSquare(Sticker sticker, Team team) {
    final bool isActive = _activeStickerId == sticker.id;
    final state = ref.watch(albumProvider);
    
    // Status text
    String statusText = '';
    Color statusColor = AppTheme.textSecondary;
    IconData? statusIcon;
    String statusEmoji = '';

    final bool isMcdonalds13 = state.isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC';

    int duplicates = sticker.duplicateCountWithContext(
      isTeamConfirmed: team.isConfirmed,
      updateSetMode: ref.watch(albumProvider).updateSetMode,
      isMcdonaldsEnabled: state.isMcdonaldsEnabled,
    );

    final bool isUpdateSticker = UpdateSetData.replacements.containsKey(sticker.id);
    final bool isPurchased = sticker.hasUpdateSetCopy;
    final bool isSplitLayout = isUpdateSticker && state.updateSetMode != UpdateSetMode.none && team.isConfirmed;

    if (isMcdonalds13) {
      if (sticker.count > 0 && sticker.goldCount == 0) {
        statusEmoji = '🟦';
        statusText = 'Celeste';
      } else if (sticker.count == 0 && sticker.goldCount > 0) {
        statusEmoji = '🟨';
        statusText = 'Dorada';
      } else if (sticker.count > 0 && sticker.goldCount > 0) {
        statusEmoji = '🟦🟨';
        statusText = 'Ambas';
      }
    } else {

      if (ref.watch(albumProvider).updateSetMode == UpdateSetMode.quarantine && !sticker.isCalledUp && team.isConfirmed && sticker.count == 1 && !sticker.isPastedPrematurely) {
        statusText = 'Cuarentena';
        statusIcon = Icons.lock_rounded; // 🔒
        statusColor = AppTheme.warningOrange;
      } else if (sticker.isPastedPrematurely) {
        statusText = 'PrePegada';
        statusIcon = Icons.warning_rounded; // ⚠️
        statusColor = AppTheme.dangerRed;
      } else if (sticker.count > 0 && sticker.isNotToExchange) {
        statusText = 'Guardada';
        statusIcon = Icons.bookmark_rounded; // 🔖
        statusColor = AppTheme.primaryLight;
      } else if (sticker.count > 0 && sticker.isNotPastedYet) {
        statusText = 'A Pegar';
        statusIcon = Icons.library_add_check_rounded; // ✅
        statusColor = AppTheme.normalGreen;
      } else if (duplicates > 0) {
        statusText = 'Repetida';
        statusIcon = Icons.swap_horiz_rounded; // 🔁
        statusColor = AppTheme.primary;
      } else if (sticker.count > 0 && !sticker.isNotPastedYet) {
        statusText = 'Pegado';
      } else if (sticker.isPastedWithContext(team.isConfirmed, ref.watch(albumProvider).updateSetMode) && sticker.count == 0) {
        if (!isSplitLayout) {
          statusText = 'Actualizado';
          statusIcon = Icons.check_circle_outline_rounded; // ✅
          statusColor = AppTheme.normalGreen;
        }
      }
    }

    Color backgroundColor = AppTheme.surface;
    Color borderColor = AppTheme.surfaceLight;

    bool isQuarantine = ref.watch(albumProvider).updateSetMode == UpdateSetMode.quarantine && !sticker.isCalledUp && team.isConfirmed && sticker.count == 1 && !sticker.isPastedPrematurely;

    if (isQuarantine) {
      backgroundColor = Colors.amber.withValues(alpha: 0.2);
      borderColor = Colors.amber;
    } else if (sticker.count > 0 || sticker.isPastedWithContext(team.isConfirmed, ref.watch(albumProvider).updateSetMode)) {
      backgroundColor = AppTheme.normalGreen.withValues(alpha: 0.2);
      borderColor = AppTheme.normalGreen;
    }

    if (isActive) {
      backgroundColor = AppTheme.surfaceLight;
      borderColor = AppTheme.primaryLight;
    }

    Color topBorderColor = AppTheme.surfaceLight;
    Color bottomBorderColor = AppTheme.surfaceLight;
    Color topBackgroundColor = Colors.transparent;
    Color bottomBackgroundColor = Colors.transparent;

    if (isSplitLayout) {
      Color oldPlayerBorder = AppTheme.surfaceLight;
      Color oldPlayerBg = Colors.transparent;
      Color newPlayerBorder = AppTheme.surfaceLight;
      Color newPlayerBg = Colors.transparent;

      bool isQuarantine = ref.watch(albumProvider).updateSetMode == UpdateSetMode.quarantine && !sticker.isCalledUp && team.isConfirmed && sticker.count == 1 && !sticker.isPastedPrematurely;
      bool isQuarantineSimple = ref.watch(albumProvider).updateSetMode == UpdateSetMode.quarantineSimple && !sticker.isCalledUp && team.isConfirmed && sticker.count > 0;
      bool isExclusion = ref.watch(albumProvider).updateSetMode == UpdateSetMode.exclusion && !sticker.isCalledUp && team.isConfirmed;

      if (isQuarantine || isQuarantineSimple) {
        oldPlayerBorder = Colors.amber;
        oldPlayerBg = Colors.amber.withValues(alpha: 0.2);
      } else if (isExclusion) {
        if (sticker.count > 0) {
          oldPlayerBorder = AppTheme.dangerRed;
          oldPlayerBg = AppTheme.dangerRed.withValues(alpha: 0.2);
        }
      } else if (sticker.count > 0) {
        oldPlayerBorder = AppTheme.normalGreen;
        oldPlayerBg = AppTheme.normalGreen.withValues(alpha: 0.2);
      }

      if (isPurchased) {
        newPlayerBorder = AppTheme.normalGreen;
        newPlayerBg = AppTheme.normalGreen.withValues(alpha: 0.2);
      }

      if (isPurchased) {
        topBorderColor = newPlayerBorder;
        topBackgroundColor = newPlayerBg;
        bottomBorderColor = oldPlayerBorder;
        bottomBackgroundColor = oldPlayerBg;
      } else {
        topBorderColor = oldPlayerBorder;
        topBackgroundColor = oldPlayerBg;
        bottomBorderColor = newPlayerBorder;
        bottomBackgroundColor = newPlayerBg;
      }
    }

    Color outerBorderColor = (isSplitLayout && !isActive) ? Colors.transparent : borderColor;
    if (isSplitLayout && !isActive) {
      backgroundColor = Colors.transparent;
    }

    Widget innerContent;
    if (isActive) {
      innerContent = _buildActiveState(sticker);
    } else if (isSplitLayout) {
      innerContent = _buildSplitInactiveState(sticker, isPurchased, topBorderColor, bottomBorderColor, topBackgroundColor, bottomBackgroundColor);
    } else {
      innerContent = _buildInactiveState(sticker);
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _activeStickerId = isActive ? null : sticker.id;
        });
      },
      onLongPress: () {
        _showEditStickerDialog(context, sticker);
      },
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: outerBorderColor,
                width: isActive ? 2 : 1,
              ),
            ),
            child: innerContent,
          ),
          if (isSplitLayout && !isActive) ...[
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: topBorderColor, width: 1.2),
                ),
              ),
            ),
            IgnorePointer(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      Positioned(
                        left: 0, right: 0, bottom: 0,
                        height: constraints.maxHeight / 3,
                        child: ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.bottomCenter,
                            maxHeight: constraints.maxHeight,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: bottomBorderColor, width: 1.2),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          if (statusEmoji.isNotEmpty || statusIcon != null)
            Positioned(
              left: -6,
              bottom: -6,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: statusEmoji.isNotEmpty ? AppTheme.surfaceLight : statusColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(1, 2)),
                  ],
                ),
                child: statusEmoji.isNotEmpty
                    ? Text(statusEmoji, style: const TextStyle(fontSize: 16))
                    : Icon(statusIcon, size: 18, color: Colors.white),
              ),
            ),
          if (duplicates > 0)
            Positioned(
              right: 0,
              top: -6,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: duplicates >= 3 ? AppTheme.dangerRed : Colors.amber,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(-1, 2)),
                  ],
                ),
                child: Text(
                  '$duplicates',
                  style: TextStyle(
                    color: duplicates >= 3 ? Colors.white : Colors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _forceTwoLines(String name, int number) {
    if (number == 1 || (number == 13 && name.toLowerCase().contains('equipo'))) return name;
    
    final parts = name.split(' ');
    if (parts.length <= 1) return name;
    
    return '${parts[0]}\n${parts.sublist(1).join(' ')}';
  }

  Widget _buildSplitInactiveState(Sticker sticker, bool isPurchased, Color topBorderColor, Color bottomBorderColor, Color topBackgroundColor, Color bottomBackgroundColor) {
    final displayId = sticker.id == '00' ? '00' : '${sticker.teamId}${sticker.number}';
    final oldPlayerName = sticker.playerName;
    final newPlayerName = UpdateSetData.getReplacementName(sticker.id) ?? 'Jugador Actualizado';
    
    final topName = isPurchased ? newPlayerName : oldPlayerName;
    final bottomName = isPurchased ? oldPlayerName : newPlayerName;

    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 2,
            child: Container(
              color: AppTheme.surface,
              child: Container(
                color: topBackgroundColor,
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    const SizedBox(height: 6),
                    Text(
                      displayId,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.1, color: AppTheme.textPrimary),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          _forceTwoLines(topName, sticker.number),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, height: 1.1, color: AppTheme.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(height: 1.2, color: bottomBorderColor != AppTheme.surfaceLight ? bottomBorderColor : topBorderColor),
          Expanded(
            flex: 1,
            child: Container(
              color: AppTheme.surface,
              child: Container(
                color: bottomBackgroundColor,
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Center(
                  child: Text(
                    bottomName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 8, color: AppTheme.textSecondary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInactiveState(Sticker sticker) {
    final playerName = sticker.effectivePlayerName(ref.read(albumProvider).updateSetMode);
    return Stack(
      children: [
        Positioned(
          top: 10,
          left: 4, 
          right: 4, 
          child: Text(
            sticker.id == '00' ? '00' : '${sticker.teamId}${sticker.number}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
        ),
        Positioned(
          top: 30,
          bottom: 4, 
          left: 4,
          right: 4,
          child: Center(
            child: Text(
              _forceTwoLines(playerName, sticker.number),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveState(Sticker sticker) {
    final state = ref.watch(albumProvider);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Botón -
        Expanded(
          child: InkWell(
            onTap: () {
              _handleDecrementSticker(context, ref, sticker, state.isMcdonaldsEnabled);
              setState(() => _activeStickerId = null);
            },
            child: Container(
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppTheme.dangerRed,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(10),
                  bottomLeft: Radius.circular(10),
                ),
              ),
              child: const Icon(Icons.remove, color: Colors.white),
            ),
          ),
        ),
        // Botón +
        Expanded(
          child: InkWell(
            onTap: () {
              _handleIncrementSticker(context, ref, sticker, state.isMcdonaldsEnabled);
              setState(() => _activeStickerId = null);
            },
            child: Container(
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppTheme.normalGreen,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
              ),
              child: const Icon(Icons.add, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  void _showLegendDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Leyenda de Íconos', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLegendItem(Icons.library_add_check_rounded, AppTheme.normalGreen, 'A Pegar', 'Tienes la lámina pero aún no la pegas.'),
                _buildLegendItem(Icons.swap_horiz_rounded, AppTheme.primary, 'Repetida', 'Tienes más de una copia. El círculo en la esquina indicará cuántas repes.'),
                _buildLegendItem(Icons.bookmark_rounded, AppTheme.primaryLight, 'Guardada', 'Reservaste esta copia para no intercambiarla.'),
                _buildLegendItem(Icons.lock_rounded, AppTheme.warningOrange, 'Cuarentena', 'Lámina de jugador no convocado, guardada.'),
                _buildLegendItem(Icons.warning_rounded, AppTheme.dangerRed, 'PrePegada', 'Lámina pegada por error de un jugador no convocado.'),
                const Divider(height: 32),
                _buildLegendEmoji('🟦', 'Celeste', 'Lámina normal.'),
                _buildLegendEmoji('🟨', 'Dorada', 'Versión especial de McDonalds.'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Entendido', style: TextStyle(color: AppTheme.primaryLight)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLegendItem(IconData icon, Color color, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendEmoji(String emoji, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: AppTheme.surfaceLight, shape: BoxShape.circle),
            child: Text(emoji, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FastFlagScroller extends StatefulWidget {
  final List<Team> teams;
  final Function(String) onScrollToTeam;
  final Function(Team?, double?) onHoverTeam;

  const _FastFlagScroller({
    required this.teams,
    required this.onScrollToTeam,
    required this.onHoverTeam,
  });

  @override
  State<_FastFlagScroller> createState() => _FastFlagScrollerState();
}

class _FastFlagScrollerState extends State<_FastFlagScroller> {
  int? _hoveredIndex;
  bool _isTapping = false;
  Timer? _tapTimer;

  void _updateHover(Offset localPosition, double totalHeight) {
    if (widget.teams.isEmpty) return;
    
    _tapTimer?.cancel();
    if (_isTapping) {
      setState(() => _isTapping = false);
    }

    final double itemHeight = totalHeight / widget.teams.length;
    int index = (localPosition.dy / itemHeight).floor();
    index = index.clamp(0, widget.teams.length - 1);
    
    if (_hoveredIndex != index) {
      setState(() => _hoveredIndex = index);
      widget.onScrollToTeam(widget.teams[index].id);
    }
    widget.onHoverTeam(widget.teams[index], localPosition.dy);
  }

  void _handleTap(Offset localPosition, double totalHeight) {
    if (widget.teams.isEmpty) return;
    
    _tapTimer?.cancel();
    
    final double itemHeight = totalHeight / widget.teams.length;
    int index = (localPosition.dy / itemHeight).floor();
    index = index.clamp(0, widget.teams.length - 1);
    
    widget.onScrollToTeam(widget.teams[index].id);
    
    setState(() {
      _hoveredIndex = index;
      _isTapping = true;
    });
    
    widget.onHoverTeam(widget.teams[index], localPosition.dy);
    
    _tapTimer = Timer(const Duration(seconds: 1), () {
      if (mounted && _isTapping) {
        setState(() {
          _hoveredIndex = null;
          _isTapping = false;
        });
        widget.onHoverTeam(null, null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalHeight = constraints.maxHeight;
        final double itemHeight = widget.teams.isNotEmpty ? totalHeight / widget.teams.length : 0;
        
        return GestureDetector(
          onTapDown: (details) => _handleTap(details.localPosition, totalHeight),
          onPanStart: (details) => _updateHover(details.localPosition, totalHeight),
          onPanUpdate: (details) => _updateHover(details.localPosition, totalHeight),
          onPanEnd: (_) {
            if (!_isTapping) {
              setState(() => _hoveredIndex = null);
              widget.onHoverTeam(null, null);
            }
          },
          onPanCancel: () {
            if (!_isTapping) {
              setState(() => _hoveredIndex = null);
              widget.onHoverTeam(null, null);
            }
          },
          behavior: HitTestBehavior.opaque,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Lista base con todas las banderas en tamaño pequeño
              Column(
                children: List.generate(widget.teams.length, (index) {
                  final team = widget.teams[index];
                  // Ocultamos las banderas si están siendo tapadas por el "Pill" activo
                  final bool isHidden = _hoveredIndex != null && (index - _hoveredIndex!).abs() <= 1;

                  return Expanded(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 100),
                      opacity: isHidden ? 0.0 : 1.0,
                      child: Container(
                        alignment: Alignment.center,
                        child: Text(
                          team.flagEmoji,
                          style: const TextStyle(fontSize: 12.0),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              
              // "Pill" flotante con las 3 banderas activas
              if (_hoveredIndex != null)
                Builder(
                  builder: (context) {
                    final bool hasTop = !_isTapping && _hoveredIndex! > 0;
                    final bool hasBottom = !_isTapping && _hoveredIndex! < widget.teams.length - 1;
                    
                    final double topOffset = hasTop ? (8.0 + 18.0 + 4.0 + 16.0) : (8.0 + 16.0);
                    final double bottomOffset = hasBottom ? (16.0 + 4.0 + 18.0 + 8.0) : (16.0 + 8.0);
                    final double pillHeight = topOffset + bottomOffset;
                    
                    final double centerY = (_hoveredIndex! * itemHeight) + (itemHeight / 2);
                    final double topPos = (centerY - topOffset).clamp(0.0, totalHeight - pillHeight);

                    return Positioned(
                      top: topPos,
                      right: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: const [
                            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(-1, 1))
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasTop) ...[
                              SizedBox(
                                height: 18.0,
                                child: Center(
                                  child: Text(
                                    widget.teams[_hoveredIndex! - 1].flagEmoji,
                                    style: const TextStyle(fontSize: 18.0, height: 1.0),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4.0),
                            ],
                            SizedBox(
                              height: 32.0,
                              child: Center(
                                child: Text(
                                  widget.teams[_hoveredIndex!].flagEmoji,
                                  style: const TextStyle(fontSize: 32.0, height: 1.0),
                                ),
                              ),
                            ),
                            if (hasBottom) ...[
                              const SizedBox(height: 4.0),
                              SizedBox(
                                height: 18.0,
                                child: Center(
                                  child: Text(
                                    widget.teams[_hoveredIndex! + 1].flagEmoji,
                                    style: const TextStyle(fontSize: 18.0, height: 1.0),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
                
              // Sincronizar Tooltip con el Pill
              if (_hoveredIndex != null)
                Builder(
                  builder: (context) {
                    final bool hasTop = !_isTapping && _hoveredIndex! > 0;
                    final bool hasBottom = !_isTapping && _hoveredIndex! < widget.teams.length - 1;
                    
                    final double topOffset = hasTop ? (8.0 + 18.0 + 4.0 + 16.0) : (8.0 + 16.0);
                    final double bottomOffset = hasBottom ? (16.0 + 4.0 + 18.0 + 8.0) : (16.0 + 8.0);
                    final double pillHeight = topOffset + bottomOffset;
                    
                    final double centerY = (_hoveredIndex! * itemHeight) + (itemHeight / 2);
                    final double topPos = (centerY - topOffset).clamp(0.0, totalHeight - pillHeight);

                    final double tooltipCenterY = topPos + topOffset;
                    final double tooltipTop = tooltipCenterY - 20.0;

                    return Positioned(
                      right: 65,
                      top: tooltipTop,
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(-2, 2)),
                            ],
                          ),
                          child: Row(
                            children: [
                              Text(
                                widget.teams[_hoveredIndex!].flagEmoji,
                                style: const TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                widget.teams[_hoveredIndex!].name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
