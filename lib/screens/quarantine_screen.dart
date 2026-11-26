import '../services/update_set_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/team.dart';
import '../models/sticker.dart';
import '../providers/sticker_provider.dart';
import '../theme/app_theme.dart';

class QuarantineScreen extends ConsumerWidget {
  const QuarantineScreen({super.key});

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

  void _showExplanationDialog(BuildContext context, WidgetRef ref, bool isCurrentlyEnabled) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.stars_rounded, color: Colors.amber, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Colección McDonald\'s',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: const SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Esta función te permite coleccionar las fotos de equipo (número 13) con borde dorado de los sobres de McDonald\'s.',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                SizedBox(height: 12),
                Text(
                  '¿Cómo funciona la regla?',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.primaryLight,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'El objetivo es tener en el álbum las versiones doradas de Argentina (campeón 2022) y España (campeón 2026). Para lograrlo, coleccionaremos tanto la versión normal como la dorada de estas dos selecciones.\n',
                  style: TextStyle(fontSize: 13, height: 1.3),
                ),
                Text(
                  'Para el resto de las selecciones del álbum, solo necesitas la versión normal (celeste). Las doradas que obtengas de ellas se marcarán como repetidas para intercambio inmediatamente.',
                  style: TextStyle(fontSize: 13, height: 1.3),
                ),
              ],
            ),
          ),
          actions: [
            if (!isCurrentlyEnabled) ...[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  ref.read(albumProvider.notifier).setMcdonaldsEnabled(true);
                  Navigator.of(context).pop();
                },
                child: const Text('Activar'),
              ),
            ] else ...[
              TextButton(
                onPressed: () {
                  ref.read(albumProvider.notifier).setMcdonaldsEnabled(false);
                  Navigator.of(context).pop();
                },
                child: const Text('Desactivar', style: TextStyle(color: AppTheme.dangerRed)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Entendido'),
              ),
            ]
          ],
        );
      },
    );
  }

  
  Widget _buildMcdonaldsHeaderCard(BuildContext context, WidgetRef ref, bool isMcdonaldsEnabled) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isMcdonaldsEnabled
                ? Colors.amber.withOpacity(0.4)
                : AppTheme.surfaceLight,
            width: 1.5,
          ),
        ),
        color: isMcdonaldsEnabled
            ? Colors.amber.withOpacity(0.05)
            : AppTheme.surface,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            _showExplanationDialog(context, ref, isMcdonaldsEnabled);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: [
                Transform.scale(
                  scale: 0.9,
                  child: Checkbox(
                    value: isMcdonaldsEnabled,
                    activeColor: Colors.amber,
                    checkColor: Colors.black,
                    onChanged: (bool? value) {
                      if (value == true) {
                        _showExplanationDialog(context, ref, false);
                      } else {
                        ref.read(albumProvider.notifier).setMcdonaldsEnabled(false);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.stars_rounded, color: Colors.amber, size: 24),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'McDonald\'s',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Toca para ver explicación de la regla especial de doble versión.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.info_outline_rounded,
                  color: isMcdonaldsEnabled ? Colors.amber : AppTheme.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
      ),
    );
  }

  
  void _showModeExplanationDialog(BuildContext context, WidgetRef ref, UpdateSetMode mode) {
    String title = '';
    String explanation = '';
    Color color = AppTheme.primary;
    IconData icon = Icons.info_outline;

    switch (mode) {
      case UpdateSetMode.quarantine:
        title = 'Cuarentena Avanzada';
        color = AppTheme.warningOrange;
        icon = Icons.lock_rounded;
        explanation = 'Este modo es ideal si quieres mantener tu álbum impecable pero sin dejar huecos vacíos temporalmente.\n\nConsiste en conseguir 2 copias de cada jugador que será actualizado. La primera copia la pegas en tu álbum de forma normal para ir llenándolo. La segunda copia la guardas intacta (en cuarentena).\n\nCuando consigas el Set de Actualización de Panini, pegarás la lámina actualizada directamente sobre la primera copia que pegaste, y te quedarás con la segunda copia guardada como recuerdo de la lámina original.';
        break;
      case UpdateSetMode.quarantineSimple:
        title = 'Cuarentena Simple';
        color = AppTheme.primaryLight;
        icon = Icons.lock_clock_rounded;
        explanation = 'Este modo es para quienes solo quieren conservar una copia de la lámina original por colección y no les molesta dejar el espacio vacío en el álbum temporalmente.\n\nConsiste en conseguir solo 1 copia física de cada jugador, la cual debes guardar intacta sin pegarla. El espacio en tu álbum quedará vacío hasta que consigas el Set de Actualización de Panini y pegues la lámina actualizada directamente en su lugar.';
        break;
      case UpdateSetMode.exclusion:
        title = 'Exclusión';
        color = AppTheme.dangerRed;
        icon = Icons.block_flipped;
        explanation = 'Este modo asume que no te interesa coleccionar o guardar las láminas originales de los jugadores que no fueron convocados.\n\nCualquier copia física original de estos jugadores que te salga en los sobres será marcada automáticamente como repetida para que la intercambies. Solo te enfocarás en adquirir el Set de Actualización de Panini para llenar esos espacios.';
        break;
      default:
        return;
    }

    final currentMode = ref.read(albumProvider).updateSetMode;
    final bool isAlreadyActive = currentMode == mode;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 18))),
          ],
        ),
        content: Text(explanation, style: const TextStyle(fontSize: 14, height: 1.4)),
        actions: [
          if (isAlreadyActive)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cerrar'),
            )
          else ...[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                ref.read(albumProvider.notifier).setUpdateSetMode(mode);
                Navigator.of(ctx).pop();
              },
              child: const Text('Activar Modo'),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildModeSelectionState(BuildContext context, WidgetRef ref) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.sync_rounded, size: 64, color: AppTheme.primaryLight),
            const SizedBox(height: 16),
            const Text(
              'Configurar Set de Actualización',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Elige cómo quieres gestionar las láminas de los jugadores que no fueron convocados oficialmente.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 32),
            _buildModeCard(
              context: context,
              title: 'Cuarentena Avanzada',
              description: 'Requiere 2 copias físicas del jugador. Una se pega en el álbum y la otra se guarda intacta.',
              icon: Icons.lock_rounded,
              color: AppTheme.warningOrange,
              onTap: () {
                _showModeExplanationDialog(context, ref, UpdateSetMode.quarantine);
              },
            ),
            const SizedBox(height: 16),
            _buildModeCard(
              context: context,
              title: 'Cuarentena Simple',
              description: 'Requiere 1 copia física, pero la app te advertirá que NO la pegues.',
              icon: Icons.lock_clock_rounded,
              color: AppTheme.primaryLight,
              onTap: () {
                _showModeExplanationDialog(context, ref, UpdateSetMode.quarantineSimple);
              },
            ),
            const SizedBox(height: 16),
            _buildModeCard(
              context: context,
              title: 'Exclusión',
              description: 'Ignora las láminas de los no convocados.',
              icon: Icons.block_flipped,
              color: AppTheme.dangerRed,
              onTap: () {
                _showModeExplanationDialog(context, ref, UpdateSetMode.exclusion);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withOpacity(0.5), width: 1.5),
      ),
      color: color.withOpacity(0.05),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, size: 36, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
                    const SizedBox(height: 4),
                    Text(description, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.3)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_ios_rounded, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }


  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(albumProvider);

    if (ref.read(albumProvider).updateSetMode == UpdateSetMode.none) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Set de Actualización'),
        ),
        body: _buildModeSelectionState(context, ref),
      );
    }

    final allStickers = state.stickers;
    final teams = state.teams;
    final isMcdonaldsEnabled = state.isMcdonaldsEnabled;

    final confirmedTeamIds = teams.where((t) => t.isConfirmed).map((t) => t.id).toSet();


    // 1. Regular quarantine players (isCalledUp == false && confirmed team)
    final regularQuarantine = allStickers
        .where((s) => !s.isCalledUp && confirmedTeamIds.contains(s.teamId))
        .toList();

    // 2. McDonald's target stickers (number == 13 && target team)
    final mcdonaldsStickers = isMcdonaldsEnabled
        ? allStickers
            .where((s) => s.number == 13 && Sticker.isMcdonaldsTargetTeam(s.teamId))
            .toList()
        : <Sticker>[];

    // Group into categories
    final List<Sticker> missingList = [];
    final List<Sticker> waitingList = [];
    final List<Sticker> completedList = [];

    // Regular players (Only process them if we are NOT in exclusion mode)
    if (state.updateSetMode != UpdateSetMode.exclusion) {
      for (final s in regularQuarantine) {
        if (state.updateSetMode == UpdateSetMode.quarantineSimple) {
          if (s.count == 0) {
            missingList.add(s);
          } else {
            completedList.add(s);
          }
        } else {
          // quarantine mode
          if (s.hasUpdateSetCopy) {
            final int target = s.wantsExtraCopy ? 2 : 1;
            if (s.count == 0) {
              missingList.add(s);
            } else if (s.count < target) {
              waitingList.add(s);
            } else {
              completedList.add(s);
            }
          } else {
            if (s.count == 0 || (s.count == 1 && s.isPastedPrematurely)) {
              missingList.add(s);
            } else if (s.count == 1) {
              waitingList.add(s);
            } else {
              completedList.add(s);
            }
          }
        }
      }
    }

    // McDonald's target stickers
    for (final s in mcdonaldsStickers) {
      if (s.count == 0 && s.goldCount == 0) {
        missingList.add(s);
      } else if ((s.count > 0 && s.goldCount == 0) || (s.count == 0 && s.goldCount > 0)) {
        waitingList.add(s);
      } else if (s.count >= 1 && s.goldCount >= 1) {
        completedList.add(s);
      }
    }

    final bool showMissingAndCompleted = state.updateSetMode != UpdateSetMode.exclusion || isMcdonaldsEnabled;
    final bool showWaiting = state.updateSetMode == UpdateSetMode.quarantine || isMcdonaldsEnabled;

    final List<Widget> tabs = [
      const Tab(text: 'Ajustes', icon: Icon(Icons.settings_outlined)),
      const Tab(text: 'Nóminas', icon: Icon(Icons.assignment_turned_in_outlined)),
    ];
    
    final List<Widget> tabViews = [
      _buildSettingsTabContent(context, ref, state),
      _buildNominasTabContent(context, ref, teams, allStickers),
    ];

    if (showMissingAndCompleted) {
      tabs.add(const Tab(text: 'Faltan', icon: Icon(Icons.help_outline_rounded)));
      tabViews.add(
        _buildTabContent(
          context: context,
          ref: ref,
          teams: teams,
          stickers: missingList,
          infoMessage: isMcdonaldsEnabled
              ? 'Jugadores no convocados (0 copias) o fotos McDonald\'s (faltan ambas Celeste y Dorada).'
              : '¡Alerta al abrir sobres! Estas láminas no están convocadas. Si te sale una, guárdala.',
          emptyMessage: 'No te falta ninguna lámina en esta categoría.',
          accentColor: AppTheme.dangerRed,
          isWaitingTab: false,
          isCompletedTab: false,
        ),
      );
    }

    if (showWaiting) {
      tabs.add(const Tab(text: 'En Espera', icon: Icon(Icons.lock_clock_rounded)));
      tabViews.add(
        _buildTabContent(
          context: context,
          ref: ref,
          teams: teams,
          stickers: waitingList,
          infoMessage: isMcdonaldsEnabled
              ? 'Jugadores no convocados con 1 copia (no pegar) o fotos McDonald\'s en espera de su otra versión.'
              : '¡NO PEGAR! Tienes 1 copia. Guárdala intacta en cuarentena hasta conseguir la segunda.',
          emptyMessage: 'No tienes láminas retenidas en espera.',
          accentColor: AppTheme.warningOrange,
          isWaitingTab: true,
          isCompletedTab: false,
        ),
      );
    }

    if (showMissingAndCompleted) {
      tabs.add(const Tab(text: 'Completo', icon: Icon(Icons.check_circle_outline)));
      tabViews.add(
        _buildTabContent(
          context: context,
          ref: ref,
          teams: teams,
          stickers: completedList,
          infoMessage: isMcdonaldsEnabled
              ? 'No convocados con copias suficientes o fotos McDonald\'s con ambas versiones.'
              : (state.updateSetMode == UpdateSetMode.quarantineSimple
                  ? 'Tienes 1 o más copias guardadas. Misión cumplida.'
                  : 'Pega una en el álbum y guarda la otra intacta. NO se intercambian a menos que tengas 3 o más.'),
          emptyMessage: 'Aún no has completado la regla de ninguna lámina.',
          accentColor: AppTheme.normalGreen,
          isWaitingTab: false,
          isCompletedTab: true,
        ),
      );
    }

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Set de Actualización'),
          bottom: TabBar(
            indicatorColor: AppTheme.primaryLight,
            labelColor: AppTheme.primaryLight,
            unselectedLabelColor: AppTheme.textSecondary,
            isScrollable: true,
            tabs: tabs,
          ),
        ),
        body: TabBarView(
          children: tabViews,
        ),
      ),
    );
  }

  Widget _buildSettingsTabContent(BuildContext context, WidgetRef ref, AlbumState state) {
    // Check if any update set sticker is marked as obtained (for the global switch)
    final bool isAnyObtained = state.stickers.any((s) => !s.isCalledUp && s.hasUpdateSetCopy);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section 1: Ya compré el set
          const Padding(
            padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Text(
              'ESTADO DE LA ACTUALIZACIÓN',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
            ),
          ),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: isAnyObtained ? AppTheme.normalGreen : AppTheme.surfaceLight, width: 1.5)),
            color: isAnyObtained ? AppTheme.normalGreen.withOpacity(0.05) : AppTheme.surface,
            child: CheckboxListTile(
              title: const Text('Ya compré el set', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Marca esto si ya tienes las láminas físicas de la actualización. Invierte la visualización en tu inventario.', style: TextStyle(fontSize: 12)),
              value: isAnyObtained,
              activeColor: AppTheme.normalGreen,
              onChanged: (val) {
                if (val != null) {
                  ref.read(albumProvider.notifier).toggleGlobalUpdateSetObtained(val);
                }
              },
            ),
          ),
          const SizedBox(height: 24),
          
          // Section 2: Mode Selection
          const Padding(
            padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Text(
              'MODO DE PROCEDIMIENTO',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
            ),
          ),
          _buildModeSelectionRadio(
            context: context,
            title: 'Cuarentena Avanzada',
            description: 'Requiere 2 copias físicas del jugador. Una se pega y otra se guarda.',
            icon: Icons.lock_rounded,
            color: AppTheme.warningOrange,
            isSelected: state.updateSetMode == UpdateSetMode.quarantine,
            onTap: () {
              _showModeExplanationDialog(context, ref, UpdateSetMode.quarantine);
            },
          ),
          const SizedBox(height: 12),
          _buildModeSelectionRadio(
            context: context,
            title: 'Cuarentena Simple',
            description: 'Requiere 1 copia física, pero la app te advertirá que NO la pegues.',
            icon: Icons.lock_clock_rounded,
            color: AppTheme.primaryLight,
            isSelected: state.updateSetMode == UpdateSetMode.quarantineSimple,
            onTap: () {
              _showModeExplanationDialog(context, ref, UpdateSetMode.quarantineSimple);
            },
          ),
          const SizedBox(height: 12),
          _buildModeSelectionRadio(
            context: context,
            title: 'Exclusión',
            description: 'Ignora las láminas de los no convocados.',
            icon: Icons.block_flipped,
            color: AppTheme.dangerRed,
            isSelected: state.updateSetMode == UpdateSetMode.exclusion,
            onTap: () {
              _showModeExplanationDialog(context, ref, UpdateSetMode.exclusion);
            },
          ),
          const SizedBox(height: 32),
          
          // Section 3: Opcional (McDonald's)
          const Padding(
            padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Text(
              'EXTRA',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
            ),
          ),
          _buildMcdonaldsHeaderCard(context, ref, state.isMcdonaldsEnabled),
          const SizedBox(height: 32),
          
          // Section 4: Deactivate
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.surfaceLight,
              foregroundColor: AppTheme.dangerRed,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.power_settings_new_rounded),
            label: const Text('Desactivar Funciones de Set', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              ref.read(albumProvider.notifier).setUpdateSetMode(UpdateSetMode.none);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelectionRadio({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isSelected ? color : AppTheme.surfaceLight, width: isSelected ? 2.0 : 1.0),
      ),
      color: isSelected ? color.withOpacity(0.08) : AppTheme.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                groupValue: isSelected,
                activeColor: color,
                onChanged: (_) => onTap(),
              ),
              Icon(icon, size: 28, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isSelected ? color : AppTheme.textPrimary)),
                    const SizedBox(height: 4),
                    Text(description, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary, height: 1.2)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent({
    required BuildContext context,
    required WidgetRef ref,
    required List<Team> teams,
    required List<Sticker> stickers,
    required String infoMessage,
    required String emptyMessage,
    required Color accentColor,
    required bool isWaitingTab,
    required bool isCompletedTab,
    Widget? headerWidget,
  }) {
    if (stickers.isEmpty) {
      return Column(
        children: [
          if (headerWidget != null) headerWidget,
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.done_all_rounded,
                      size: 64,
                      color: AppTheme.textSecondary.withOpacity(0.3),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      emptyMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Group stickers by team
    final Map<String, List<Sticker>> stickersByTeam = {};
    for (final sticker in stickers) {
      stickersByTeam.putIfAbsent(sticker.teamId, () => []).add(sticker);
    }

    // Filter teams that actually have stickers in this tab list
    final List<Team> teamsWithStickers = [];
    for (final team in teams) {
      if (stickersByTeam.containsKey(team.id)) {
        teamsWithStickers.add(team);
      }
    }

    // Group teams by group name
    final Map<String, List<Team>> teamsByGroup = {};
    for (final team in teamsWithStickers) {
      teamsByGroup.putIfAbsent(team.group, () => []).add(team);
    }

    // Extract sorted group names for these teams
    final List<String> groupNames = [];
    for (final team in teamsWithStickers) {
      if (!groupNames.contains(team.group)) {
        groupNames.add(team.group);
      }
    }

    return Column(
      children: [
        if (headerWidget != null) headerWidget,
        // Information Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.1),
            border: Border(
              bottom: BorderSide(color: accentColor.withOpacity(0.2), width: 1),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: accentColor, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  infoMessage,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textPrimary.withOpacity(0.9),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Stickers List Grouped by Group and Country
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: groupNames.length,
            itemBuilder: (context, gIdx) {
              final groupName = groupNames[gIdx];
              final groupTeams = teamsByGroup[groupName] ?? [];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Group Header (premium design)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 16.0,
                      bottom: 8.0,
                      left: 4.0,
                    ),
                    child: Text(
                      groupName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: AppTheme.primaryLight,
                      ),
                    ),
                  ),
                  ...groupTeams.map((team) {
                    final teamStickers = stickersByTeam[team.id] ?? [];
                    // Sort stickers by number to ensure correct order
                    teamStickers.sort((a, b) => a.number.compareTo(b.number));

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Country Header (e.g. 🇲🇽 México)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8.0,
                            horizontal: 4.0,
                          ),
                          child: Row(
                            children: [
                              Text(
                                team.flagEmoji,
                                style: const TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                team.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // List of stickers for this country
                        ListView.separated(
                          key: ValueKey(
                            'q_list_${team.id}_${isWaitingTab
                                ? "w"
                                : isCompletedTab
                                ? "c"
                                : "m"}',
                          ),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: teamStickers.length,
                          separatorBuilder:
                              (context, idx) => const SizedBox(height: 8),
                          itemBuilder: (context, idx) {
                            final sticker = teamStickers[idx];
                            return _buildQuarantineStickerCard(
                              context,
                              ref,
                              sticker,
                              accentColor,
                              isWaitingTab,
                              isCompletedTab,
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                    );
                  }),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuarantineStickerCard(
    BuildContext context,
    WidgetRef ref,
    Sticker sticker,
    Color accentColor,
    bool isWaiting,
    bool isCompleted,
  ) {
    final bool isMcd = sticker.number == 13 && Sticker.isMcdonaldsTargetTeam(sticker.teamId);

    final Color effectiveAccentColor = isMcd
        ? (isCompleted ? AppTheme.normalGreen : (isWaiting ? Colors.amber : AppTheme.dangerRed))
        : ((isWaiting && sticker.isPastedPrematurely)
            ? AppTheme.normalGreen
            : accentColor);

    String badgeText = "";
    IconData badgeIcon = Icons.help_outline;

    if (isMcd) {
      if (isCompleted) {
        badgeText = "Completada";
        badgeIcon = Icons.stars_rounded;
      } else if (isWaiting) {
        if (sticker.count > 0) {
          badgeText = "Falta Dorada";
          badgeIcon = Icons.star_border_rounded;
        } else {
          badgeText = "Falta Celeste";
          badgeIcon = Icons.circle_outlined;
        }
      } else {
        badgeText = "Falta Celeste y Dorada";
        badgeIcon = Icons.warning_amber_rounded;
      }
    } else {
      if (isWaiting) {
        badgeText = "Retenida (Cuarentena)";
        badgeIcon = Icons.lock_rounded;
      } else if (isCompleted) {
        if (sticker.hasUpdateSetCopy) {
          if (sticker.count == 1) {
            badgeText = "Guarda 1 (Actualización Pegada)";
            badgeIcon = Icons.verified_rounded;
          } else if (sticker.count > 1) {
            badgeText = "Guardada + ${sticker.count - 1} rep.";
            badgeIcon = Icons.swap_horizontal_circle;
          } else {
            badgeText = "Actualización Pegada";
            badgeIcon = Icons.verified_rounded;
          }
        } else if (sticker.count == 2) {
          badgeText = "Pega 1 / Guarda 1";
          badgeIcon = Icons.verified_rounded;
        } else {
          badgeText = "Pegada + ${sticker.count - 2} rep.";
          badgeIcon = Icons.swap_horizontal_circle;
        }
      } else {
        badgeText = "Faltante";
        badgeIcon = Icons.warning_amber_rounded;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: effectiveAccentColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: effectiveAccentColor.withOpacity(0.3), width: 1.2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: Row(
        children: [
          // Sticker ID badge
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
          // Player Name and badge text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isMcd ? 'Foto del Equipo' : sticker.effectivePlayerName(ref.read(albumProvider).updateSetMode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(badgeIcon, color: effectiveAccentColor, size: 16),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  badgeText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: effectiveAccentColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Adjust Counter Buttons
          if (isMcd)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Celeste Control
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'CEL',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    _buildCountButton(
                      icon: Icons.remove,
                      onTap: sticker.count > 0
                          ? () => ref.read(albumProvider.notifier).decrementSticker(sticker.id)
                          : null,
                    ),
                    Container(
                      width: 24,
                      alignment: Alignment.center,
                      child: Text(
                        sticker.count.toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    _buildCountButton(
                      icon: Icons.add,
                      onTap: () {
                        ref.read(albumProvider.notifier).incrementSticker(sticker.id);
                        _showIncrementSnackBar(context, ref, sticker, sticker.count + 1, sticker.goldCount);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Gold Control
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'DOR',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    _buildCountButton(
                      icon: Icons.remove,
                      onTap: sticker.goldCount > 0
                          ? () => ref.read(albumProvider.notifier).decrementGoldSticker(sticker.id)
                          : null,
                    ),
                    Container(
                      width: 24,
                      alignment: Alignment.center,
                      child: Text(
                        sticker.goldCount.toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    _buildCountButton(
                      icon: Icons.add,
                      onTap: () {
                        ref.read(albumProvider.notifier).incrementGoldSticker(sticker.id);
                        _showIncrementSnackBar(context, ref, sticker, sticker.count, sticker.goldCount + 1);
                      },
                    ),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                _buildCountButton(
                  icon: Icons.remove,
                  onTap:
                      sticker.count > 0
                          ? () => ref
                              .read(albumProvider.notifier)
                              .decrementSticker(sticker.id)
                          : null,
                ),
                Container(
                  width: 32,
                  alignment: Alignment.center,
                  child: Text(
                    sticker.count.toString(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                _buildCountButton(
                  icon: Icons.add,
                  onTap: () {
                    ref.read(albumProvider.notifier).incrementSticker(sticker.id);
                    _showIncrementSnackBar(context, ref, sticker, sticker.count + 1, sticker.goldCount);
                  },
                ),
              ],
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
            color:
                disabled
                    ? AppTheme.textSecondary.withOpacity(0.3)
                    : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildNominasTabContent(
    BuildContext context,
    WidgetRef ref,
    List<Team> teams,
    List<Sticker> stickers,
  ) {
    // Group teams by group name
    final Map<String, List<Team>> teamsByGroup = {};
    for (final team in teams) {
      teamsByGroup.putIfAbsent(team.group, () => []).add(team);
    }

    final List<String> groupNames = [];
    for (final team in teams) {
      if (!groupNames.contains(team.group)) {
        groupNames.add(team.group);
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: groupNames.length,
      itemBuilder: (context, gIdx) {
        final groupName = groupNames[gIdx];
        final groupTeams = teamsByGroup[groupName] ?? [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group Header
            Padding(
              padding: const EdgeInsets.only(top: 16.0, bottom: 8.0, left: 4.0),
              child: Text(
                groupName.toUpperCase(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: AppTheme.primaryLight,
                ),
              ),
            ),
            ...groupTeams.map((team) {
              final teamStickers =
                  stickers.where((s) => s.teamId == team.id).toList();

              return Card(
                margin: const EdgeInsets.only(bottom: 8.0),
                color: AppTheme.surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    children: [
                      Text(
                        team.flagEmoji,
                        style: const TextStyle(fontSize: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              team.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            if (team.group != 'Introducción') ...[
                              const SizedBox(height: 2),
                              Builder(
                                builder: (context) {
                                  if (team.isConfirmed) {
                                    final calledUpCount = teamStickers.where((s) => s.isCalledUp && s.number != 1 && s.number != 13).length;
                                    final percentage = ((calledUpCount / 18) * 100).round();
                                    return Text(
                                      '$calledUpCount/18 convocados correctos ($percentage%)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.normalGreen,
                                      ),
                                    );
                                  } else {
                                    return const Text(
                                      'Nómina Pendiente',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (team.group != 'Introducción')
                        IconButton(
                          icon: const Icon(Icons.visibility, color: AppTheme.primaryLight, size: 20),
                          tooltip: 'Ver Nómina',
                          onPressed: () {
                            _showConfirmSquadDialog(
                              context,
                              ref,
                              team,
                              teamStickers,
                            );
                          },
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  void _showConfirmSquadDialog(
    BuildContext context,
    WidgetRef ref,
    Team team,
    List<Sticker> teamStickers,
  ) {
    // Filter out the shield (1) and team photo (13) since they are not players
    final players =
        teamStickers.where((s) => s.number != 1 && s.number != 13).toList();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Ver Nómina - ${team.flagEmoji} ${team.name}'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jugadores marcados en naranja NO fueron convocados:',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: Scrollbar(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: players.length,
                      itemBuilder: (context, index) {
                        final sticker = players[index];
                        final isUncalled = !sticker.isCalledUp;

                        return ListTile(
                          title: Text(
                            '${sticker.id} - ${sticker.effectivePlayerName(ref.read(albumProvider).updateSetMode)}',
                            style: TextStyle(
                              fontSize: 14,
                              color: isUncalled ? AppTheme.warningOrange : AppTheme.textPrimary,
                              fontWeight: isUncalled ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          trailing: isUncalled 
                            ? const Icon(Icons.warning_amber_rounded, color: AppTheme.warningOrange, size: 20)
                            : const Icon(Icons.check_circle_outline, color: AppTheme.primaryLight, size: 20),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text(
                'Cerrar',
                style: TextStyle(color: AppTheme.primaryLight),
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}


