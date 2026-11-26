import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_theme.dart';
import '../services/update_set_data.dart';
import '../providers/sticker_provider.dart';
import '../models/sticker.dart';

class GridPlaygroundScreen extends ConsumerStatefulWidget {
  const GridPlaygroundScreen({super.key});

  @override
  ConsumerState<GridPlaygroundScreen> createState() => _GridPlaygroundScreenState();
}

class _GridPlaygroundScreenState extends ConsumerState<GridPlaygroundScreen> {
  // Dummy state
  final Map<String, int> _counts = {};
  final Map<String, bool> _obtainedUpdates = {};
  String? _activeStickerId;
  bool _purchasedUpdateSet = false;

  void _incrementCount(String id) {
    setState(() {
      _counts[id] = (_counts[id] ?? 0) + 1;
      if ((_counts[id] ?? 0) > 3) _counts[id] = 0; // Cycle back to 0 for testing
    });
  }

  void _decrementCount(String id) {
    setState(() {
      int current = _counts[id] ?? 0;
      if (current > 0) {
        _counts[id] = current - 1;
      }
    });
  }

  void _toggleUpdate(String id) {
    setState(() {
      _obtainedUpdates[id] = !(_obtainedUpdates[id] ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prueba de Diseños (Grid)'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Toca las láminas para simular sumar copias (cambiarán de color y mostrarán emojis). '
              'Toca las áreas de "Actualización" (íconos) para simular que ya la conseguiste.',
              style: TextStyle(fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primaryLight.withOpacity(0.5)),
              ),
              child: SwitchListTile(
                title: const Text('Compré el Set de Actualización', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Simula tener todas las actualizaciones.', style: TextStyle(fontSize: 12)),
                value: _purchasedUpdateSet,
                activeColor: AppTheme.normalGreen,
                onChanged: (val) {
                  setState(() {
                    _purchasedUpdateSet = val;
                    // Reset individual obtained states if global changes
                    _obtainedUpdates.clear();
                  });
                },
              ),
            ),
            const SizedBox(height: 32),

            // OPTION 2
            _buildSectionHeader('Opción 2: Cuadrado Dividido (Seleccionada)'),
            const Text(
              'Un cuadrado dividido en 60/40. El color y distribución cambia si has comprado el set, aplicando las interacciones al jugador correcto.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            _buildTeamGrid('ARG', [15], 2),
            const SizedBox(height: 16),
            _buildTeamGrid('GHA', [3, 4, 6, 11, 14, 17, 18, 19], 2),
            const SizedBox(height: 40),

            // OPTION 1
            _buildSectionHeader('Opción 1: Badge (Ícono en la esquina)'),
            const Text(
              'Un solo cuadrado (como siempre), pero con un ícono que indica que tiene actualización. Al mantener presionado se abre el popup para gestionar ambas.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            _buildTeamGrid('ARG', [15], 1),
            const SizedBox(height: 16),
            _buildTeamGrid('GHA', [3, 4, 6, 11, 14, 17, 18, 19], 1),
            const SizedBox(height: 40),

            // OPTION 3
            _buildSectionHeader('Opción 3: Cuadrado Doble Rectangular'),
            const Text(
              'Rompe la forma cuadrada para hacer un rectángulo que contiene ambos estados lado a lado. Reduce la cantidad de láminas por fila en la vista general.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            _buildTeamGrid('ARG', [15], 3),
            const SizedBox(height: 16),
            _buildTeamGrid('GHA', [3, 4, 6, 11, 14, 17, 18, 19], 3),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
      ),
    );
  }

  Widget _buildTeamGrid(String prefix, List<int> updateIndices, int option) {
    // Generate some fake stats for the progress bar based on _counts
    int obtained = 0;
    for (int i = 1; i <= 20; i++) {
      if ((_counts['$prefix$i'] ?? 0) > 0 || (updateIndices.contains(i) && _purchasedUpdateSet)) {
        obtained++;
      }
    }
    final double percent = (obtained / 20) * 100;

    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      clipBehavior: Clip.antiAlias,
      color: AppTheme.surface,
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        backgroundColor: Colors.transparent,
        collapsedBackgroundColor: Colors.transparent,
        title: Text(
          'Selección: $prefix',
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
                      value: obtained / 20.0,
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
                  '$obtained/20 (${percent.toStringAsFixed(0)}%)',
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
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: option == 3 ? 2 : 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: option == 3 ? 2.0 : 1.0,
              ),
              itemCount: 20,
              itemBuilder: (context, index) {
                final number = index + 1;
                final displayId = '$prefix$number';
                final hasUpdate = updateIndices.contains(number);

                if (!hasUpdate) {
                  return GestureDetector(
                    onTap: () {
                      setState(() => _activeStickerId = _activeStickerId == displayId ? null : displayId);
                    },
                    child: _buildDummySquare(prefix, number, false),
                  );
                }

                if (option == 1) return _buildOption1Square(prefix, number);
                if (option == 2) return _buildOption2Square(prefix, number);
                return _buildOption3Square(prefix, number);
              },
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

  Widget _buildDummySquare(String prefix, int number, bool isUpdateCard, {bool isHalfSize = false, bool isOption2 = false}) {
    final displayId = '$prefix$number';
    final rawId = '$prefix$number';
    final count = _counts[displayId] ?? 0;
    
    Color backgroundColor = AppTheme.surface;
    Color borderColor = AppTheme.surfaceLight;
    
    IconData? statusIcon;
    Color statusColor = Colors.transparent;
    
    Color topBorderColor = AppTheme.surfaceLight;
    Color bottomBorderColor = AppTheme.surfaceLight;

    if (count == 1 && isUpdateCard) {
      backgroundColor = Colors.amber.withOpacity(0.2);
      borderColor = Colors.amber;
      bottomBorderColor = Colors.amber;
      topBorderColor = _purchasedUpdateSet ? AppTheme.normalGreen : Colors.amber;
      statusIcon = Icons.lock_rounded;
      statusColor = AppTheme.warningOrange;
    } else if (count > 0 || (isOption2 && _purchasedUpdateSet)) {
      backgroundColor = (count > 0) ? AppTheme.normalGreen.withOpacity(0.2) : AppTheme.surface;
      borderColor = AppTheme.normalGreen;
      bottomBorderColor = (count > 0) ? AppTheme.normalGreen : AppTheme.surfaceLight;
      topBorderColor = AppTheme.normalGreen;
      if (count > 1) {
        statusIcon = Icons.swap_horiz_rounded;
        statusColor = AppTheme.primary;
      }
    }

    final int duplicates = count > 1 ? count - 1 : 0;
    final bool isActive = _activeStickerId == displayId;
    
    if (isActive) {
      backgroundColor = AppTheme.surfaceLight;
      borderColor = AppTheme.primaryLight;
    }
    
    // Fetch real player name
    final sticker = ref.watch(albumProvider).stickers.firstWhere(
      (s) => s.teamId == prefix && s.number == number,
      orElse: () => Sticker(id: rawId, teamId: prefix, number: number, playerName: 'Jugador $number', count: 0),
    );
    
    String playerName = sticker.playerName;
    
    if (isUpdateCard && _purchasedUpdateSet && !isOption2) {
      playerName = UpdateSetData.getReplacementName(rawId) ?? 'Jugador Actualizado';
    }

    Widget innerContent;
    if (isActive) {
      innerContent = _buildActiveState(displayId);
    } else if (isUpdateCard && isOption2) {
      final oldPlayerName = sticker.playerName;
      final newPlayerName = UpdateSetData.getReplacementName(rawId) ?? 'Jugador Actualizado';
      
      final topName = _purchasedUpdateSet ? newPlayerName : oldPlayerName;
      final bottomName = _purchasedUpdateSet ? oldPlayerName : newPlayerName;

      int topMaxLines = 2;
      int bottomMaxLines = 1;

      innerContent = ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 2, // 66.6% (2/3)
              child: Container(
                color: _purchasedUpdateSet ? AppTheme.surface : Colors.transparent,
                child: Container(
                  color: _purchasedUpdateSet ? AppTheme.normalGreen.withOpacity(0.2) : Colors.transparent,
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
                          topMaxLines == 2 ? _forceTwoLines(topName, number) : topName,
                          textAlign: TextAlign.center,
                          maxLines: topMaxLines,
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
              flex: 1, // 33.3% (1/3)
              child: Container(
                color: !_purchasedUpdateSet ? AppTheme.surface : Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Center(
                  child: Text(
                    bottomMaxLines == 2 ? _forceTwoLines(bottomName, number) : bottomName,
                    textAlign: TextAlign.center,
                    maxLines: bottomMaxLines,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 8, color: AppTheme.textSecondary),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      innerContent = Stack(
        children: [
          Positioned(
            top: 10, // lowered from 4
            left: 4, 
            right: 4, 
            child: Text(
              displayId,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: isHalfSize ? 10 : 14, color: AppTheme.textPrimary),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
          Positioned(
            top: 30, // lowered from 24 to match code movement
            bottom: 4, 
            left: 4,
            right: 4,
            child: Center(
              child: Text(
                _forceTwoLines(playerName, number),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: isHalfSize ? 8 : 10, color: AppTheme.textSecondary),
              ),
            ),
          ),
        ],
      );
    }

    Color outerBorderColor = (isUpdateCard && isOption2 && !isActive) ? Colors.transparent : borderColor;

    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: outerBorderColor, width: 1),
          ),
          child: innerContent,
        ),
        if (isUpdateCard && isOption2 && !isActive) ...[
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
        if (statusIcon != null)
          Positioned(
            left: -6,
            bottom: -6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(1, 2))],
              ),
              child: Icon(statusIcon, size: isHalfSize ? 14 : 18, color: Colors.white),
            ),
          ),
        if (duplicates > 0 && !isHalfSize)
          Positioned(
            right: 0,
            top: -6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: duplicates >= 2 ? AppTheme.dangerRed : Colors.amber,
                shape: BoxShape.circle,
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(-1, 2))],
              ),
              child: Text(
                '$duplicates',
                style: TextStyle(
                  color: duplicates >= 2 ? Colors.white : Colors.black,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActiveState(String id) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Expanded(
          child: InkWell(
            onTap: () {
              _decrementCount(id);
              setState(() => _activeStickerId = null);
            },
            child: Container(
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppTheme.dangerRed,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(10), bottomLeft: Radius.circular(10)),
              ),
              child: const Icon(Icons.remove, color: Colors.white),
            ),
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: () {
              _incrementCount(id);
              setState(() => _activeStickerId = null);
            },
            child: Container(
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppTheme.normalGreen,
                borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)),
              ),
              child: const Icon(Icons.add, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  // --- OPTION 1 ---
  Widget _buildOption1Square(String prefix, int number) {
    final displayId = '$prefix$number';
    final obtained = _purchasedUpdateSet || (_obtainedUpdates[displayId] ?? false);
    return GestureDetector(
      onTap: () {
        setState(() => _activeStickerId = _activeStickerId == displayId ? null : displayId);
      },
      onLongPress: () => _toggleUpdate(displayId),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _buildDummySquare(prefix, number, true),
          Positioned(
            top: -4,
            right: -4,
            child: GestureDetector(
              onTap: () => _toggleUpdate(displayId),
              child: Icon(
                obtained ? Icons.stars_rounded : Icons.change_circle_rounded,
                size: 20,
                color: obtained ? AppTheme.normalGreen : AppTheme.warningOrange,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- OPTION 2 ---
  Widget _buildOption2Square(String prefix, int number) {
    final displayId = '$prefix$number';

    return GestureDetector(
      onTap: () {
        setState(() => _activeStickerId = _activeStickerId == displayId ? null : displayId);
      },
      child: _buildDummySquare(prefix, number, true, isOption2: true),
    );
  }

  // --- OPTION 3 ---
  Widget _buildOption3Square(String prefix, int number) {
    final displayId = '$prefix$number';
    final obtained = _purchasedUpdateSet || (_obtainedUpdates[displayId] ?? false);
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryLight.withOpacity(0.5), width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: GestureDetector(
                onTap: () {
                  setState(() => _activeStickerId = _activeStickerId == displayId ? null : displayId);
                },
                child: _buildDummySquare(prefix, number, true), // Inside row
              ),
            ),
            Container(width: 1, color: AppTheme.primaryLight.withOpacity(0.5)),
            Expanded(
              flex: 4,
              child: GestureDetector(
                onTap: () => _toggleUpdate(displayId),
                child: Container(
                  color: obtained ? AppTheme.normalGreen.withOpacity(0.15) : AppTheme.background,
                  child: Center(
                    child: Icon(
                      obtained ? Icons.check_circle_rounded : Icons.circle_outlined,
                      size: 16,
                      color: obtained ? AppTheme.normalGreen : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
