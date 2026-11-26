import '../services/update_set_data.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sticker.dart';
import '../models/team.dart';
import '../models/swap_transaction.dart';
import '../providers/sticker_provider.dart';
import '../services/export_service.dart';
import '../services/storage_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'scanner_screen.dart';

class _StickerMetrics {
  final int totalOwned;
  final int p; // Pasted
  final int q; // Quarantine
  final int g; // Saved (Reservadas)
  final int r; // Repeated (Cambiar)

  const _StickerMetrics({
    required this.totalOwned,
    required this.p,
    required this.q,
    required this.g,
    required this.r,
  });
}

class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  String? _selectedCategory;

  _StickerMetrics _calculateStickerMetrics(
    Sticker s,
    Team? team,
    AlbumState state,
  ) {
    final bool isTeamConfirmed = team?.isConfirmed ?? true;
    final bool applyQuarantine =
        state.updateSetMode == UpdateSetMode.quarantine && isTeamConfirmed && !s.isCalledUp;
    final bool isMcdonalds13 =
        state.isMcdonaldsEnabled && s.number == 13 && s.teamId != 'FWC';

    int sTotalOwned = s.count + s.goldCount;
    if (!s.isCalledUp && isTeamConfirmed && s.hasUpdateSetCopy) {
      sTotalOwned += 1;
    }

    // R (Repeated / Cambiar)
    int rBase = s.duplicateCountWithContext(
      isTeamConfirmed: isTeamConfirmed,
      updateSetMode: state.updateSetMode,
      isMcdonaldsEnabled: state.isMcdonaldsEnabled,
    );
    int r = rBase;
    int blocked = s.blockedForExchangeCount;
    if (blocked > 0 && r > 0) {
      r = r > blocked ? r - blocked : 0;
    }

    // Q (Quarantine)
    int q = 0;
    if (state.updateSetMode == UpdateSetMode.quarantine) {
      if (applyQuarantine) {
        if (!s.hasUpdateSetCopy) {
          if (s.count >= 2) {
            q = 1;
          } else if (s.count == 1 && !s.isPastedPrematurely) {
            q = 1;
          }
        } else {
          // Si ya tenemos el set de actualización, la original que nos quede va a cuarentena
          if (s.count >= 1) {
            q = 1;
          }
        }
      }
    } else if (state.updateSetMode == UpdateSetMode.quarantineSimple) {
      if (isTeamConfirmed && !s.isCalledUp) {
        if (s.count >= 1) {
          q = 1;
        }
      }
    }
    

    // P (Pasted)
    int p = s.pastedCountWithContext(
      isTeamConfirmed: isTeamConfirmed,
      updateSetMode: state.updateSetMode,
      isMcdonaldsEnabled: state.isMcdonaldsEnabled,
    );

    // G (Saved / Reservadas)
    int g = sTotalOwned - p - q - r;
    if (g < 0) g = 0;

    return _StickerMetrics(totalOwned: sTotalOwned, p: p, q: q, g: g, r: r);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(albumProvider);
    final teams = state.teams;
    final stickers = state.stickers;

    final teamsMap = {for (var t in state.teams) t.id: t};

    int totalOwnedSum = 0;
    int pastedCountSum = 0;
    int repeatedCountSum = 0;
    int quarantineCountSum = 0;
    int savedCountSum = 0;

    for (final sticker in stickers) {
      final team = teamsMap[sticker.teamId];
      final metrics = _calculateStickerMetrics(sticker, team, state);
      totalOwnedSum += metrics.totalOwned;
      pastedCountSum += metrics.p;
      repeatedCountSum += metrics.r;
      quarantineCountSum += metrics.q;
      savedCountSum += metrics.g;
    }

    // Generate text dynamically
    final generatedText = ExportService.generateSwapText(
      teams: teams,
      stickers: stickers,
      takeCallUpIntoAccount: state.updateSetMode == UpdateSetMode.quarantine,
      updateSetMode: state.updateSetMode,
      isMcdonaldsEnabled: state.isMcdonaldsEnabled,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Generador de Intercambio')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Stats Cards Panel (Top)
            Text(
              'Resumen de Colección',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontSize: 16),
            ),

            const SizedBox(height: 12),
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildMiniMetricCard(
                        context: context,
                        title: 'Pegadas',
                        value: pastedCountSum.toString(),
                        icon: Icons.check_circle_outline_rounded,
                        color: AppTheme.normalGreen,
                        isSelected: _selectedCategory == 'pasted',
                        onTap: () => _onMetricCardTap('pasted', state, teamsMap),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMiniMetricCard(
                        context: context,
                        title: 'Intercambiables',
                        value: repeatedCountSum.toString(),
                        icon: Icons.swap_horiz_rounded,
                        color: AppTheme.primary,
                        isSelected: _selectedCategory == 'repeated',
                        onTap: () => _onMetricCardTap('repeated', state, teamsMap),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (state.updateSetMode == UpdateSetMode.quarantine || state.updateSetMode == UpdateSetMode.quarantineSimple || state.isMcdonaldsEnabled) ...[
                      Expanded(
                        child: _buildMiniMetricCard(
                          context: context,
                          title: 'En Cuarentena',
                          value: quarantineCountSum.toString(),
                          icon: Icons.lock_clock_rounded,
                          color: AppTheme.warningOrange,
                          isSelected: _selectedCategory == 'quarantine',
                          onTap: () => _onMetricCardTap('quarantine', state, teamsMap),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: _buildMiniMetricCard(
                        context: context,
                        title: 'Guardadas',
                        value: savedCountSum.toString(),
                        icon: Icons.bookmark_rounded,
                        color: Colors.amber,
                        isSelected: _selectedCategory == 'saved',
                        onTap: () => _onMetricCardTap('saved', state, teamsMap),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Text Preview Expandable Card
            Card(
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: false,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.text_snippet_rounded,
                      size: 20,
                      color: AppTheme.primaryLight,
                    ),
                  ),
                  title: Text(
                    'Vista Previa del Texto',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(fontSize: 16),
                  ),
                  childrenPadding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: 16,
                  ),
                  children: [
                    Container(
                      height: 280,
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.surfaceLight,
                          width: 1.5,
                        ),
                      ),
                      child: Scrollbar(
                        child: SingleChildScrollView(
                          child: SelectableText(
                            generatedText,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              color: AppTheme.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _copyToClipboard(context, generatedText),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.copy_all_rounded),
                      label: const Text(
                        'COPIAR AL PORTAPAPELES',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 35),
            const Divider(color: AppTheme.surfaceLight, height: 1),
            const SizedBox(height: 20),
            Text(
              'Realizar intercambio',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 12),
            // Figuritas App QR Card
            Card(
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.normalGreen.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.qr_code_2_rounded,
                            size: 28,
                            color: AppTheme.normalGreen,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Intercambio por QR',
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Intercambia por QR con otros usuarios de Laminitas y otras aplicaciones.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: QrImageView(
                          data: ExportService.generateFiguritasAppQrText(
                            teams: teams,
                            stickers: stickers,
                            updateSetMode: state.updateSetMode,
                            isMcdonaldsEnabled: state.isMcdonaldsEnabled,
                          ),
                          version: QrVersions.auto,
                          size: 200.0,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryLight,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text('Escanear Intercambio'),
                      onPressed: _scanFiguritasAppQr,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _showExchangeDialog(context, stickers, teams, isFreeExchange: true),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.warningOrange.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.handshake_rounded,
                          size: 28,
                          color: AppTheme.warningOrange,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Intercambio Libre',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Crea un intercambio seleccionando libremente entre todas tus repetidas y faltantes.',
                              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Exchange Card (Intercambio por texto)
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _showExchangeDialog(context, stickers, teams),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.swap_horizontal_circle_outlined,
                          size: 28,
                          color: AppTheme.primaryLight,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Intercambio por texto',
                              style: Theme.of(
                                context,
                              ).textTheme.titleLarge?.copyWith(fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Compara tu colección con la lista de otro coleccionista para ver qué láminas pueden intercambiar.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 35),
            const Divider(color: AppTheme.surfaceLight, height: 1),
            const SizedBox(height: 20),
            Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  color: AppTheme.primaryLight,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Historial de Intercambios',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppTheme.normalGreen,
                  ),
                  onPressed: () => _showImportSwapDialog(context),
                  tooltip: 'Importar Intercambio',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (state.swapTransactions.isEmpty)
              Container(
                width: double.maxFinite,
                padding: const EdgeInsets.symmetric(
                  vertical: 30,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.surfaceLight, width: 1),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.swap_horizontal_circle_outlined,
                      size: 40,
                      color: AppTheme.textSecondary,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Aún no has registrado ningún intercambio.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.swapTransactions.length,
                separatorBuilder: (context, idx) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final tx = state.swapTransactions[idx];
                  final formattedDate =
                      '${tx.date.day.toString().padLeft(2, '0')}/${tx.date.month.toString().padLeft(2, '0')}/${tx.date.year}';
                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      onTap:
                          () => _showHistoryDetailDialog(
                            context,
                            tx,
                            stickers,
                            teams,
                          ),
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primary.withOpacity(0.12),
                        child: const Icon(
                          Icons.swap_horiz_rounded,
                          color: AppTheme.primaryLight,
                        ),
                      ),
                      title: Text(
                        'Intercambio con ${tx.collectorName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Diste ${tx.stickersGiven.length} | Recibiste ${tx.stickersReceived.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppTheme.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildWideMetricCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.08) : AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppTheme.surfaceLight,
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: color.withOpacity(0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Total de láminas que tienes en posesión',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMetricCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Stack(
      children: [
        AnimatedContainer(
          height: 72,
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.08) : AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? color : AppTheme.surfaceLight,
              width: isSelected ? 2.0 : 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 0),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: color.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 18),
                  const Spacer(),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: isSelected ? color : AppTheme.textSecondary.withOpacity(0.5),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
            ),
          ),
        ),
      ],
    );
  }

  List<Sticker> _getFilteredStickers(
    AlbumState state,
    Map<String, Team> teamsMap,
  ) {
    if (_selectedCategory == null) return [];

    final List<Sticker> result = [];

    for (final sticker in state.stickers) {
      final team = teamsMap[sticker.teamId];
      final metrics = _calculateStickerMetrics(sticker, team, state);

      switch (_selectedCategory) {
        case 'total':
          if (metrics.totalOwned > 0) {
            result.add(sticker);
          }
          break;
        case 'pasted':
          if (metrics.p > 0) {
            result.add(sticker);
          }
          break;
        case 'repeated':
          if (metrics.r > 0) {
            result.add(sticker);
          }
          break;
        case 'quarantine':
          if (metrics.q > 0) {
            result.add(sticker);
          }
          break;
        case 'saved':
          if (metrics.g > 0) {
            result.add(sticker);
          }
          break;
      }
    }

    final Map<String, int> teamOrderMap = {
      for (int i = 0; i < state.teams.length; i++) state.teams[i].id: i,
    };

    result.sort((a, b) {
      final indexA = teamOrderMap[a.teamId] ?? 999;
      final indexB = teamOrderMap[b.teamId] ?? 999;
      if (indexA != indexB) {
        return indexA.compareTo(indexB);
      }
      return a.number.compareTo(b.number);
    });

    return result;
  }

  int _getTeamMetricCount(
    String category,
    List<Sticker> teamStickers,
    AlbumState state,
    Team team,
  ) {
    int count = 0;
    for (final sticker in teamStickers) {
      final metrics = _calculateStickerMetrics(sticker, team, state);
      switch (category) {
        case 'total':
          count += metrics.totalOwned;
          break;
        case 'pasted':
          count += metrics.p;
          break;
        case 'repeated':
          count += metrics.r;
          break;
        case 'quarantine':
          count += metrics.q;
          break;
        case 'saved':
          count += metrics.g;
          break;
      }
    }
    return count;
  }

  Future<void> _scanFiguritasAppQr() async {
    final result = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const ScannerScreen()));
    if (result != null && result.isNotEmpty) {
      final state = ref.read(albumProvider);
      final stickers = state.stickers;

      final tx = ExportService.parseFiguritasAppTransactionQr(
        qrText: result,
        allStickers: stickers,
        collectorName: '',
      );

      if (tx != null) {
        if (tx.stickersGiven.isEmpty && tx.stickersReceived.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'El código escaneado no contiene láminas para intercambiar.',
                ),
              ),
            );
          }
          return;
        }

        if (mounted) {
          final nameController = TextEditingController();
          showDialog(
            context: context,
            builder: (ctx) {
              return AlertDialog(
                title: const Text('Guardar Intercambio'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Ingresa el nombre del coleccionista para este intercambio:',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre o Contacto',
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.words,
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _showConfirmSwapSummaryDialog(
                        context,
                        nameController.text.trim(),
                        tx.stickersGiven,
                        tx.stickersReceived,
                        stickers,
                        closeParentContext: false,
                        showQr: false,
                      );
                    },
                    child: const Text('Continuar'),
                  ),
                ],
              );
            },
          );
        }
      } else {
        final profileMap = ExportService.parseFiguritasAppProfileQr(
          qrText: result,
          allStickers: stickers,
        );

        if (profileMap != null) {
          if (mounted) {
            _showExchangeDialog(
              context,
              stickers,
              state.teams,
              prefilledProfileMap: profileMap,
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Código QR inválido o formato incorrecto.'),
              ),
            );
          }
        }
      }
    }
  }

  void _onMetricCardTap(
    String category,
    AlbumState state,
    Map<String, Team> teamsMap,
  ) {
    setState(() {
      _selectedCategory = category;
    });
    _showStickersPopup(context, category, state, teamsMap);
  }

  void _showStickersPopup(
    BuildContext context,
    String category,
    AlbumState state,
    Map<String, Team> teamsMap,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        final filtered = _getFilteredStickers(state, teamsMap);

        String categoryTitle = '';
        Color categoryColor = AppTheme.primaryLight;
        IconData categoryIcon = Icons.collections_bookmark_rounded;
        if (category == 'total') {
          categoryTitle = 'Total Láminas';
          categoryColor = AppTheme.primaryLight;
          categoryIcon = Icons.collections_bookmark_rounded;
        } else if (category == 'pasted') {
          categoryTitle = 'Pegadas';
          categoryColor = AppTheme.normalGreen;
          categoryIcon = Icons.check_circle_outline_rounded;
        } else if (category == 'repeated') {
          categoryTitle = 'Intercambiables';
          categoryColor = AppTheme.primary;
          categoryIcon = Icons.swap_horiz_rounded;
        } else if (category == 'quarantine') {
          categoryTitle = 'En Cuarentena';
          categoryColor = AppTheme.warningOrange;
          categoryIcon = Icons.lock_clock_rounded;
        } else if (category == 'saved') {
          categoryTitle = 'Guardadas';
          categoryColor = Colors.amber;
          categoryIcon = Icons.bookmark_rounded;
        }

        if (filtered.isEmpty) {
          return Container(
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            padding: const EdgeInsets.symmetric(
              vertical: 40.0,
              horizontal: 20.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'No hay láminas en la categoría "$categoryTitle"',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.surfaceLight,
                    foregroundColor: AppTheme.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar'),
                ),
              ],
            ),
          );
        }

        final Map<String, List<Sticker>> groupedStickers = {};
        for (final s in filtered) {
          groupedStickers.putIfAbsent(s.teamId, () => []).add(s);
        }

        final orderedTeamsWithStickers =
            state.teams
                .where((t) => groupedStickers.containsKey(t.id))
                .toList();

        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(categoryIcon, color: categoryColor, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$categoryTitle (${filtered.length})',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: categoryColor,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    color: AppTheme.textSecondary,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(color: AppTheme.surfaceLight, height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: orderedTeamsWithStickers.length,
                  separatorBuilder:
                      (context, idx) => const SizedBox(height: 16),
                  itemBuilder: (context, idx) {
                    final team = orderedTeamsWithStickers[idx];
                    final teamStickers = groupedStickers[team.id]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${team.flagEmoji}  ${team.name}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '(${team.group})',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: categoryColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: categoryColor.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                _getTeamMetricCount(
                                  category,
                                  teamStickers,
                                  state,
                                  team,
                                ).toString(),
                                style: TextStyle(
                                  color: categoryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children:
                              teamStickers.map((sticker) {
                                final bool isMcdonalds13 =
                                    state.isMcdonaldsEnabled &&
                                    sticker.number == 13 &&
                                    sticker.teamId != 'FWC';
                                final metrics = _calculateStickerMetrics(
                                  sticker,
                                  team,
                                  state,
                                );

                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 4.0,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10.0,
                                    vertical: 8.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.background,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppTheme.surfaceLight,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 55,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.surface,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            sticker.id,
                                            style: const TextStyle(
                                              fontFamily: 'monospace',
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          (category == 'pasted' && sticker.hasUpdateSetCopy)
                                              ? (UpdateSetData.getReplacementName(sticker.id) ?? sticker.effectivePlayerName(state.updateSetMode))
                                              : sticker.effectivePlayerName(state.updateSetMode),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (isMcdonalds13) ...[
                                        Builder(
                                          builder: (context) {
                                            final int p = metrics.p;
                                            final int q = metrics.q;
                                            final int g = metrics.g;
                                            final bool consumeGoldFirst =
                                                Sticker.isMcdonaldsTargetTeam(sticker.teamId);

                                            if (category == 'total') {
                                              return Text(
                                                ('🟦' * sticker.count) +
                                                    ('🟨' * sticker.goldCount),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              );
                                            } else if (category == 'pasted') {
                                              final int usedGold =
                                                  consumeGoldFirst
                                                      ? (sticker.goldCount < p
                                                          ? sticker.goldCount
                                                          : p)
                                                      : (p -
                                                          (sticker.count < p
                                                              ? sticker.count
                                                              : p));
                                              final int usedWhite =
                                                  p - usedGold;
                                              return Text(
                                                ('🟦' * usedWhite) +
                                                    ('🟨' * usedGold),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              );
                                            } else if (category == 'repeated') {
                                              final int nonDuplicates =
                                                  p + q + g;
                                              final int usedGold =
                                                  consumeGoldFirst
                                                      ? (sticker.goldCount <
                                                              nonDuplicates
                                                          ? sticker.goldCount
                                                          : nonDuplicates)
                                                      : (nonDuplicates -
                                                          (sticker.count <
                                                                  nonDuplicates
                                                              ? sticker.count
                                                              : nonDuplicates));
                                              final int usedWhite =
                                                  nonDuplicates - usedGold;
                                              final int availWhite =
                                                  sticker.count - usedWhite;
                                              final int availGold =
                                                  sticker.goldCount - usedGold;
                                              return Text(
                                                ('🟦' * availWhite) +
                                                    ('🟨' * availGold),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              );
                                            } else if (category ==
                                                'quarantine') {
                                              final int usedGoldPQ =
                                                  consumeGoldFirst
                                                      ? (sticker.goldCount <
                                                              (p + q)
                                                          ? sticker.goldCount
                                                          : (p + q))
                                                      : ((p + q) -
                                                          (sticker.count <
                                                                  (p + q)
                                                              ? sticker.count
                                                              : (p + q)));
                                              final int usedWhitePQ =
                                                  (p + q) - usedGoldPQ;

                                              final int usedGoldP =
                                                  consumeGoldFirst
                                                      ? (sticker.goldCount < p
                                                          ? sticker.goldCount
                                                          : p)
                                                      : (p -
                                                          (sticker.count < p
                                                              ? sticker.count
                                                              : p));
                                              final int usedWhiteP =
                                                  p - usedGoldP;

                                              final int qWhite =
                                                  usedWhitePQ - usedWhiteP;
                                              final int qGold =
                                                  usedGoldPQ - usedGoldP;
                                              return Text(
                                                ('🟦' * qWhite) +
                                                    ('🟨' * qGold),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              );
                                            } else if (category == 'saved') {
                                              final int usedGoldPQG =
                                                  consumeGoldFirst
                                                      ? (sticker.goldCount <
                                                              (p + q + g)
                                                          ? sticker.goldCount
                                                          : (p + q + g))
                                                      : ((p + q + g) -
                                                          (sticker.count <
                                                                  (p + q + g)
                                                              ? sticker.count
                                                              : (p + q + g)));
                                              final int usedWhitePQG =
                                                  (p + q + g) - usedGoldPQG;

                                              final int usedGoldPQ =
                                                  consumeGoldFirst
                                                      ? (sticker.goldCount <
                                                              (p + q)
                                                          ? sticker.goldCount
                                                          : (p + q))
                                                      : ((p + q) -
                                                          (sticker.count <
                                                                  (p + q)
                                                              ? sticker.count
                                                              : (p + q)));
                                              final int usedWhitePQ =
                                                  (p + q) - usedGoldPQ;

                                              final int gWhite =
                                                  usedWhitePQG - usedWhitePQ;
                                              final int gGold =
                                                  usedGoldPQG - usedGoldPQ;
                                              return Text(
                                                ('🟦' * gWhite) +
                                                    ('🟨' * gGold),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              );
                                            }
                                            return const SizedBox.shrink();
                                          },
                                        ),
                                      ] else ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: categoryColor.withOpacity(
                                              0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (category == 'quarantine') ...[
                                                Icon(
                                                  Icons.lock_clock_rounded,
                                                  size: 12,
                                                  color: categoryColor,
                                                ),
                                                const SizedBox(width: 4),
                                              ] else if (category ==
                                                  'saved') ...[
                                                Icon(
                                                  Icons.bookmark_rounded,
                                                  size: 12,
                                                  color: categoryColor,
                                                ),
                                                const SizedBox(width: 4),
                                              ] else if (category ==
                                                  'pasted') ...[
                                                Icon(
                                                  Icons
                                                      .check_circle_outline_rounded,
                                                  size: 12,
                                                  color: categoryColor,
                                                ),
                                                const SizedBox(width: 4),
                                              ],
                                              Text(
                                                category == 'total'
                                                    ? 'x${metrics.totalOwned}'
                                                    : category == 'pasted'
                                                    ? 'x${metrics.p}'
                                                    : category == 'repeated'
                                                    ? 'x${metrics.r}'
                                                    : category == 'quarantine'
                                                    ? 'x${metrics.q}'
                                                    : 'x${metrics.g}',
                                                style: TextStyle(
                                                  color: categoryColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }).toList(),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      setState(() {
        _selectedCategory = null;
      });
    });
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Text('¡Lista copiada al portapapeles!'),
          ],
        ),
        backgroundColor: AppTheme.normalGreen,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showExchangeDialog(
    BuildContext context,
    List<Sticker> myStickers,
    List<Team> teams, {
    Map<String, int>? prefilledProfileMap,
    bool isFreeExchange = false,
  }) {
    final textController = TextEditingController();
    final contactController = TextEditingController();
    bool showResults = false;
    ParsedExchangeResult? result;

    final Set<String> selectedGiveIds = {};
    final Set<String> selectedReceiveIds = {};

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            if (isFreeExchange && result == null) {
              final albumState = ref.read(albumProvider);
              final List<Sticker> giveList = [];
              final List<Sticker> receiveList = [];
              for (final s in myStickers) {
                final team = teams.firstWhere((t) => t.id == s.teamId, orElse: () => Team(id: '', name: '', flagEmoji: '', group: '', isConfirmed: true));
                int dups = s.duplicateCountWithContext(isTeamConfirmed: team.isConfirmed, updateSetMode: albumState.updateSetMode, isMcdonaldsEnabled: albumState.isMcdonaldsEnabled);
                int blocked = s.blockedForExchangeCount;
                if (blocked > 0 && dups > 0) {
                  dups = dups > blocked ? dups - blocked : 0;
                }
                
                if (dups > 0) giveList.add(s);
                int missing = s.missingCountForExchangeWithContext(isTeamConfirmed: team.isConfirmed, updateSetMode: albumState.updateSetMode, isMcdonaldsEnabled: albumState.isMcdonaldsEnabled);
                if (missing > 0) receiveList.add(s);
              }
              result = ParsedExchangeResult(iCanGive: giveList, theyCanGive: receiveList);
              showResults = true;
            }
            if (!showResults) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                title: const Row(
                  children: [
                    Icon(
                      Icons.swap_calls_rounded,
                      color: AppTheme.primaryLight,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Realizar un Intercambio',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (prefilledProfileMap != null) ...[
                        const Text(
                          'Perfil escaneado correctamente.\nIngresa el nombre del coleccionista:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: contactController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            hintText: 'Ej: Juan Pérez',
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppTheme.primaryLight,
                                width: 2,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppTheme.surfaceLight,
                                width: 1.5,
                              ),
                            ),
                            filled: true,
                            fillColor: AppTheme.background,
                          ),
                        ),
                      ] else ...[
                        const Text(
                          'Nombre del contacto/coleccionista:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: contactController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            hintText: 'Ej: Juan Pérez',
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppTheme.primaryLight,
                                width: 2,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppTheme.surfaceLight,
                                width: 1.5,
                              ),
                            ),
                            filled: true,
                            fillColor: AppTheme.background,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Pega aquí la lista de Laminitas (y otras apps) o de esta aplicación:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: textController,
                          maxLines: 6,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Pegar texto aquí...',
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppTheme.primaryLight,
                                width: 2,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppTheme.surfaceLight,
                                width: 1.5,
                              ),
                            ),
                            filled: true,
                            fillColor: AppTheme.background,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      if (prefilledProfileMap != null) {
                        final albumState = ref.read(albumProvider);
                        final Set<String> otherMissing = {};
                        final Set<String> otherDuplicates = {};
                        prefilledProfileMap.forEach((id, count) {
                          if (count == 0) {
                            otherMissing.add(id);
                          } else if (count > 1) {
                            otherDuplicates.add(id);
                          }
                        });
                        final parsed = ExportService.compareExchangeFromMaps(
                          otherMissing: otherMissing,
                          otherDuplicates: otherDuplicates,
                          myStickers: myStickers,
                          teams: teams,
                          takeCallUpIntoAccount: albumState.updateSetMode == UpdateSetMode.quarantine,
                          updateSetMode: albumState.updateSetMode,
                          isMcdonaldsEnabled: albumState.isMcdonaldsEnabled,
                        );
                        setStateDialog(() {
                          result = parsed;
                          selectedGiveIds.clear();
                          selectedReceiveIds.clear();
                          showResults = true;
                        });
                      } else {
                        final input = textController.text.trim();
                        if (input.isNotEmpty) {
                          if (input.startsWith('SWAP_V1:')) {
                            try {
                              final b64 = input.substring(8);
                              final jsonStr = utf8.decode(base64Decode(b64));
                              final data = jsonDecode(jsonStr);
                              final senderName = data['senderName'] as String;
                              final given = List<String>.from(data['given']);
                              final received = List<String>.from(
                                data['received'],
                              );
                              final date = DateTime.parse(data['date']);
                              Navigator.of(context).pop();
                              _showConfirmSwapSummaryDialog(
                                context,
                                senderName,
                                received, // What the sender received is what I give
                                given, // What the sender gave is what I receive
                                myStickers,
                                closeParentContext: false,
                                showQr: false,
                                overrideDate: date,
                              );
                              return;
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Código de intercambio inválido.',
                                  ),
                                  backgroundColor: AppTheme.dangerRed,
                                ),
                              );
                              return;
                            }
                          }
                          final albumState = ref.read(albumProvider);
                          final parsed = ExportService.compareExchange(
                            text: input,
                            myStickers: myStickers,
                            teams: teams,
                            takeCallUpIntoAccount:
                                albumState.updateSetMode == UpdateSetMode.quarantine,
                            updateSetMode: albumState.updateSetMode,
                            isMcdonaldsEnabled: albumState.isMcdonaldsEnabled,
                          );
                          setStateDialog(() {
                            result = parsed;
                            selectedGiveIds.clear();
                            selectedReceiveIds.clear();
                            showResults = true;
                          });
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Por favor, pega un texto válido.'),
                              backgroundColor: AppTheme.dangerRed,
                            ),
                          );
                        }
                      }
                    },
                    child: Text(
                      prefilledProfileMap != null ? 'Continuar' : 'Comparar',
                    ),
                  ),
                ],
              );
            } else {
              final giveCount = result?.iCanGive.length ?? 0;
              final receiveCount = result?.theyCanGive.length ?? 0;

              return Dialog.fullscreen(
                child: Scaffold(
                  appBar: AppBar(
                    title: const Text('Resumen de Intercambio'),
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    actions: [
                      IconButton(
                        tooltip: 'Confirmar Cambio',
                        icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.white),
                        onPressed: () {
                          if (selectedGiveIds.isEmpty && selectedReceiveIds.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Selecciona al menos una lámina para realizar el intercambio.',
                                ),
                                backgroundColor: AppTheme.warningOrange,
                              ),
                            );
                            return;
                          }
                          _showConfirmSwapSummaryDialog(
                            context,
                            contactController.text.trim(),
                            selectedGiveIds.toList(),
                            selectedReceiveIds.toList(),
                            myStickers,
                            closeParentContext: true,
                          );
                        },
                      ),
                    ],
                  ),
                  body: Column(
                    children: [
                      // Top Half: Entregar
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              color: AppTheme.normalGreen.withOpacity(0.15),
                              width: double.infinity,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.upload_rounded, color: AppTheme.normalGreen, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Entregar (${selectedGiveIds.length}/$giveCount)',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.normalGreen, fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: _buildExchangeTabListSelectable(
                                result?.iCanGive ?? [],
                                teams,
                                isGive: true,
                                selectedIds: selectedGiveIds,
                                onToggle: (id, selected) {
                                  setStateDialog(() {
                                    if (selected) {
                                      selectedGiveIds.add(id);
                                    } else {
                                      selectedGiveIds.remove(id);
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 3, color: AppTheme.surfaceLight),
                      // Bottom Half: Recibir
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              color: AppTheme.primaryLight.withOpacity(0.15),
                              width: double.infinity,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.download_rounded, color: AppTheme.primaryLight, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Recibir (${selectedReceiveIds.length}/$receiveCount)',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryLight, fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: _buildExchangeTabListSelectable(
                                result?.theyCanGive ?? [],
                                teams,
                                isGive: false,
                                selectedIds: selectedReceiveIds,
                                onToggle: (id, selected) {
                                  setStateDialog(() {
                                    if (selected) {
                                      selectedReceiveIds.add(id);
                                    } else {
                                      selectedReceiveIds.remove(id);
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }

  Widget _buildExchangeTabListSelectable(
    List<Sticker> list,
    List<Team> teams, {
    required bool isGive,
    required Set<String> selectedIds,
    required Function(String, bool) onToggle,
  }) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isGive
                  ? Icons.check_circle_outline_rounded
                  : Icons.info_outline_rounded,
              size: 48,
              color:
                  isGive
                      ? AppTheme.normalGreen.withOpacity(0.5)
                      : AppTheme.primaryLight.withOpacity(0.5),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                isGive
                    ? 'No tienes repetidas que le sirvan.'
                    : 'No tiene repetidas que te falten.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final sortedList = List<Sticker>.from(list)..sort((a, b) {
      final indexA = StorageService.teamOrder.indexOf(a.teamId);
      final indexB = StorageService.teamOrder.indexOf(b.teamId);
      if (indexA != indexB) return indexA.compareTo(indexB);
      return a.number.compareTo(b.number);
    });

    final Set<String> uniqueTeams = {};
    for (final s in sortedList) {
      uniqueTeams.add(s.teamId);
    }
    
    final Map<String, Color> teamColors = {};
    bool isLightGray = true;
    for (final teamId in uniqueTeams) {
      teamColors[teamId] = isLightGray ? Colors.grey[200]! : Colors.grey[400]!;
      isLightGray = !isLightGray;
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.0,
      ),
      itemCount: sortedList.length,
      itemBuilder: (context, idx) {
        final sticker = sortedList[idx];
        final isSelected = selectedIds.contains(sticker.id);
        final baseColor = teamColors[sticker.teamId]!;
        final team = teams.firstWhere((t) => t.id == sticker.teamId, orElse: () => Team(id: '', name: '', group: '', isConfirmed: true, flagEmoji: ''));
        return _buildExchangeSquare(
          sticker,
          isSelected,
          baseColor,
          team.flagEmoji,
          () {
            onToggle(sticker.id, !isSelected);
          },
        );
      },
    );
  }

  Widget _buildExchangeSquare(
    Sticker sticker,
    bool isSelected,
    Color baseColor,
    String flagEmoji,
    VoidCallback onTap,
  ) {
    final textLabel = sticker.id;
    final backgroundColor = isSelected ? AppTheme.normalGreen : baseColor;

    return Tooltip(
      message: sticker.effectivePlayerName(ref.watch(albumProvider).updateSetMode),
      preferBelow: false,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (flagEmoji.isNotEmpty)
                Text(
                  flagEmoji,
                  style: const TextStyle(fontSize: 16),
                ),
              Text(
                textLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showConfirmSwapSummaryDialog(
    BuildContext parentContext,
    String collectorName,
    List<String> giveIds,
    List<String> receiveIds,
    List<Sticker> stickers, {
    bool closeParentContext = false,
    bool showQr = true,
    DateTime? overrideDate,
  }) {
    final name = collectorName.isEmpty ? 'Coleccionista' : collectorName;

    bool copyToClipboard = true;
    final String transactionQrText =
        showQr
            ? ExportService.generateFiguritasAppTransactionQr(
              receiveIds: receiveIds,
              giveIds: giveIds,
              allStickers: stickers,
            )
            : '';

    showDialog(
      context: parentContext,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppTheme.normalGreen,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Confirmar Movimiento',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Text(
                      'Se realizará el siguiente intercambio con $name:',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (giveIds.isNotEmpty) ...[
                      const Text(
                        'Láminas que entregas (se restarán):',
                        style: TextStyle(
                          color: AppTheme.dangerRed,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        giveIds.join(', '),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (receiveIds.isNotEmpty) ...[
                      const Text(
                        'Láminas que recibes (se sumarán y marcarán como "Lo tengo pero no lo he pegado"):',
                        style: TextStyle(
                          color: AppTheme.normalGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        receiveIds.join(', '),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                    if (showQr) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Código QR de Intercambio:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Container(
                          width: 216,
                          height: 216,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: QrImageView(
                            data: transactionQrText,
                            version: QrVersions.auto,
                            size: 200.0,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Copiar intercambio al portapapeles',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: const Text(
                        'Para que la otra persona lo importe automáticamente.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      value: copyToClipboard,
                      activeColor: AppTheme.normalGreen,
                      onChanged: (val) {
                        setStateDialog(() {
                          copyToClipboard = val ?? false;
                        });
                      },
                    ),
                  ],
                ),
              ),
              ),
              actions: [
                TextButton(
                  child: const Text(
                    'Volver a elegir',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.normalGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Confirmar'),
                  onPressed: () {
                    ref
                        .read(albumProvider.notifier)
                        .executeSwap(
                          givenIds: giveIds,
                          receivedIds: receiveIds,
                        );

                    final tx = SwapTransaction(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      collectorName: name,
                      date: overrideDate ?? DateTime.now(),
                      stickersGiven: giveIds,
                      stickersReceived: receiveIds,
                      stickersPasted: [],
                    );
                    ref.read(albumProvider.notifier).addSwapTransaction(tx);

                    if (copyToClipboard) {
                      final state = ref.read(albumProvider);
                      final Map<String, dynamic> swapData = {
                        'senderName': state.username,
                        'given': giveIds,
                        'received': receiveIds,
                        'date': tx.date.toIso8601String(),
                      };
                      final jsonString = jsonEncode(swapData);
                      final base64String = base64Encode(
                        utf8.encode(jsonString),
                      );
                      Clipboard.setData(
                        ClipboardData(text: 'SWAP_V1:$base64String'),
                      );
                    }

                    Navigator.of(context).pop(); // Close confirm dialog
                    if (closeParentContext) {
                      Navigator.of(parentContext).pop(); // Close results dialog
                    }

                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      SnackBar(
                        content: Text(
                          copyToClipboard
                              ? '¡Intercambio completado y copiado al portapapeles!'
                              : '¡Intercambio con $name completado con éxito!',
                        ),
                        backgroundColor: AppTheme.normalGreen,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showHistoryDetailDialog(
    BuildContext context,
    SwapTransaction tx,
    List<Sticker> stickers,
    List<Team> teams,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Consumer(
          builder: (context, ref, child) {
            final state = ref.watch(albumProvider);
            final currentTx = state.swapTransactions.firstWhere(
              (t) => t.id == tx.id,
              orElse: () => tx,
            );

            final formattedDate =
                '${currentTx.date.day.toString().padLeft(2, '0')}/${currentTx.date.month.toString().padLeft(2, '0')}/${currentTx.date.year} ${currentTx.date.hour.toString().padLeft(2, '0')}:${currentTx.date.minute.toString().padLeft(2, '0')}';

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    color: AppTheme.primaryLight,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Intercambio con ${currentTx.collectorName}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.dangerRed,
                    ),
                    tooltip: 'Eliminar intercambio',
                    onPressed: () => _showDeleteSwapDialog(context, currentTx),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: MediaQuery.of(context).size.height * 0.55,
                child: DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      TabBar(
                        indicatorColor: AppTheme.primaryLight,
                        labelColor: AppTheme.textPrimary,
                        unselectedLabelColor: AppTheme.textSecondary,
                        tabs: [
                          Tab(
                            text: 'Diste (${currentTx.stickersGiven.length})',
                          ),
                          Tab(
                            text:
                                'Recibiste (${currentTx.stickersReceived.length})',
                          ),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildHistoryList(
                              currentTx.stickersGiven,
                              stickers,
                              teams,
                              isReceive: false,
                              txId: currentTx.id,
                            ),
                            _buildHistoryList(
                              currentTx.stickersReceived,
                              stickers,
                              teams,
                              isReceive: true,
                              txId: currentTx.id,
                              stickersPasted: currentTx.stickersPasted,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton.icon(
                  onPressed: () {
                    final transactionQrText =
                        ExportService.generateFiguritasAppTransactionQr(
                          giveIds: currentTx.stickersGiven,
                          receiveIds: currentTx.stickersReceived,
                          allStickers: stickers,
                        );
                    showDialog(
                      context: context,
                      builder:
                          (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            title: const Text(
                              'Código QR de Intercambio',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 250,
                                  height: 250,
                                  alignment: Alignment.center,
                                  child: QrImageView(
                                    data: transactionQrText,
                                    version: QrVersions.auto,
                                    size: 200.0,
                                    backgroundColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primaryLight,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () {
                                    final Map<String, dynamic> swapData = {
                                      'senderName': state.username,
                                      'given': currentTx.stickersGiven,
                                      'received': currentTx.stickersReceived,
                                      'date': currentTx.date.toIso8601String(),
                                    };
                                    final jsonString = jsonEncode(swapData);
                                    final base64String = base64Encode(
                                      utf8.encode(jsonString),
                                    );
                                    final copyText = 'SWAP_V1:$base64String';
                                    Clipboard.setData(
                                      ClipboardData(text: copyText),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Intercambio copiado al portapapeles.',
                                        ),
                                        backgroundColor: AppTheme.normalGreen,
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Copiar Intercambio'),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text(
                                  'Cerrar',
                                  style: TextStyle(
                                    color: AppTheme.primaryLight,
                                  ),
                                ),
                              ),
                            ],
                          ),
                    );
                  },
                  icon: const Icon(
                    Icons.qr_code_2_rounded,
                    color: AppTheme.primaryLight,
                  ),
                  label: const Text(
                    'Mostrar QR',
                    style: TextStyle(color: AppTheme.primaryLight),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHistoryList(
    List<String> stickerIds,
    List<Sticker> stickers,
    List<Team> teams, {
    required bool isReceive,
    required String txId,
    List<String> stickersPasted = const [],
  }) {
    if (stickerIds.isEmpty) {
      return const Center(
        child: Text(
          'Ninguna lámina en esta categoría.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      );
    }

    final Map<String, Sticker> stickerMap = {for (var s in stickers) s.id: s};
    final Map<String, Team> teamsMap = {for (var t in teams) t.id: t};
    final state = ref.read(albumProvider);

    final Map<String, List<String>> grouped = {};
    for (final id in stickerIds) {
      final s = stickerMap[id];
      if (s != null) {
        grouped.putIfAbsent(s.teamId, () => []).add(id);
      }
    }

    final sortedTeamIds =
        grouped.keys.toList()..sort((a, b) {
          final indexA = StorageService.teamOrder.indexOf(a);
          final indexB = StorageService.teamOrder.indexOf(b);
          return indexA.compareTo(indexB);
        });

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      itemCount: sortedTeamIds.length,
      separatorBuilder: (context, idx) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final teamId = sortedTeamIds[idx];
        final team = teamsMap[teamId];
        final ids = grouped[teamId]!;
        ids.sort((a, b) {
          final numA = stickerMap[a]?.number ?? 0;
          final numB = stickerMap[b]?.number ?? 0;
          return numA.compareTo(numB);
        });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${team?.flagEmoji ?? "🏳️"}  ${team?.name ?? teamId}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            ...ids.map((id) {
              final s = stickerMap[id];
              if (s == null) return const SizedBox.shrink();

              final bool isTeamConfirmed = team?.isConfirmed ?? true;
              final bool applyQuarantine =
                  state.updateSetMode == UpdateSetMode.quarantine && isTeamConfirmed && !s.isCalledUp;

              String actionText = 'Pegada';

              if (applyQuarantine) {
                if (s.count <= 1) {
                  actionText = 'Guardada';
                } else {
                  if (!s.isNotPastedYet) {
                    actionText = 'Guardada';
                  }
                }
              }

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 3.0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.surfaceLight, width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          s.id,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.effectivePlayerName(state.updateSetMode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (isReceive) ...[
                      Text(
                        actionText,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      // Checkbox removed as per user request
                    ],
                  ],
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  }

  void _showDeleteSwapDialog(BuildContext context, SwapTransaction tx) {
    bool revertMovements = false;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text('¿Eliminar Intercambio?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Se eliminará este registro del historial.',
                    style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    title: const Text(
                      '¿Revertir movimientos?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'Devuelve las láminas entregadas y resta las recibidas del inventario.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    value: revertMovements,
                    activeColor: AppTheme.dangerRed,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      if (val != null) {
                        setStateDialog(() {
                          revertMovements = val;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.dangerRed,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (revertMovements) {
                      ref
                          .read(albumProvider.notifier)
                          .revertSwap(
                            givenIds: tx.stickersGiven,
                            receivedIds: tx.stickersReceived,
                          );
                    }
                    ref
                        .read(albumProvider.notifier)
                        .deleteSwapTransaction(tx.id);
                    Navigator.of(
                      context,
                    ).pop(); // Close delete confirmation dialog
                    Navigator.of(context).pop(); // Close detail history dialog
                  },
                  child: const Text('Eliminar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showImportSwapDialog(BuildContext context) {
    final textController = TextEditingController();
    String errorMsg = '';
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Row(
                children: [
                  Icon(Icons.download_rounded, color: AppTheme.normalGreen),
                  SizedBox(width: 10),
                  Text(
                    'Importar Intercambio',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pega aquí el código del intercambio (SWAP_V1:...):',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: textController,
                      maxLines: 4,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      decoration: InputDecoration(
                        hintText: 'SWAP_V1:...',
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppTheme.primaryLight,
                            width: 2,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppTheme.surfaceLight,
                            width: 1.5,
                          ),
                        ),
                        filled: true,
                        fillColor: AppTheme.background,
                      ),
                      onChanged: (val) {
                        if (errorMsg.isNotEmpty) {
                          setStateDialog(() => errorMsg = '');
                        }
                      },
                    ),
                    if (errorMsg.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorMsg,
                        style: const TextStyle(
                          color: AppTheme.dangerRed,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.normalGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Importar'),
                  onPressed: () {
                    final text = textController.text.trim();
                    if (!text.startsWith('SWAP_V1:')) {
                      setStateDialog(
                        () =>
                            errorMsg =
                                'Formato no válido. Debe empezar con SWAP_V1:',
                      );
                      return;
                    }

                    try {
                      final base64String = text.substring('SWAP_V1:'.length);
                      final jsonString = utf8.decode(
                        base64Decode(base64String),
                      );
                      final data =
                          jsonDecode(jsonString) as Map<String, dynamic>;

                      final senderName =
                          data['senderName'] as String? ?? 'Coleccionista';
                      final givenBySender = List<String>.from(
                        data['given'] as List? ?? [],
                      );
                      final receivedBySender = List<String>.from(
                        data['received'] as List? ?? [],
                      );
                      final dateStr = data['date'] as String?;

                      // INVERSIÓN DE ROLES:
                      // Lo que el emisor entregó, yo lo recibo.
                      // Lo que el emisor recibió, yo lo entrego.
                      final myReceiveIds = givenBySender;
                      final myGiveIds = receivedBySender;

                      ref
                          .read(albumProvider.notifier)
                          .executeSwap(
                            givenIds: myGiveIds,
                            receivedIds: myReceiveIds,
                          );

                      final tx = SwapTransaction(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        collectorName: senderName,
                        date:
                            dateStr != null
                                ? DateTime.parse(dateStr)
                                : DateTime.now(),
                        stickersGiven: myGiveIds,
                        stickersReceived: myReceiveIds,
                        stickersPasted: [],
                      );

                      ref.read(albumProvider.notifier).addSwapTransaction(tx);

                      Navigator.of(context).pop();

                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            '¡Intercambio de $senderName importado con éxito!',
                          ),
                          backgroundColor: AppTheme.normalGreen,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    } catch (e) {
                      setStateDialog(
                        () => errorMsg = 'Error al decodificar el intercambio.',
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}
