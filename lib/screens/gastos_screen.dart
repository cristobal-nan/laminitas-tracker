import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction.dart';
import '../providers/sticker_provider.dart';
import '../theme/app_theme.dart';

class GastosScreen extends ConsumerWidget {
  const GastosScreen({super.key});

  String _formatCurrency(double amount, {bool showDecimals = false}) {
    final String sign = amount < 0 ? '-' : '';
    final double value = amount.abs();
    final String valueStr = showDecimals ? value.toStringAsFixed(2) : value.toStringAsFixed(0);
    final List<String> parts = valueStr.split('.');
    final String integerPart = parts[0];
    final String decimalPart = parts.length > 1 ? parts[1] : '';

    final StringBuffer buffer = StringBuffer();
    int count = 0;
    for (int i = integerPart.length - 1; i >= 0; i--) {
      buffer.write(integerPart[i]);
      count++;
      if (count == 3 && i > 0) {
        buffer.write(',');
        count = 0;
      }
    }
    final String reversedInteger = buffer.toString();
    final String formattedInteger = reversedInteger.split('').reversed.join();
    if (showDecimals && decimalPart.isNotEmpty) {
      return '\$$sign$formattedInteger.$decimalPart';
    } else {
      return '\$$sign$formattedInteger';
    }
  }

  String _formatDate(DateTime date) {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String year = date.year.toString();
    return '$day/$month/$year';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(albumProvider);
    final stats = ref.watch(expenseStatsProvider);
    final transactions = state.transactions;

    int totalRealStickers = 0;
    int rawUniqueStickers = 0;
    int rawDuplicateStickers = 0;

    for (final s in state.stickers) {
      final int totalOfThis = s.count + s.goldCount;
      totalRealStickers += totalOfThis;
      if (totalOfThis > 0) {
        rawUniqueStickers += 1;
        rawDuplicateStickers += (totalOfThis - 1);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Control de Gastos'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gasto Neto Main Gradient Card
            _buildMainFinanceCard(context, stats),
            const SizedBox(height: 20),

            // Statistics Sections
            _buildSectionTitle(context, 'Métricas del Álbum'),
            const SizedBox(height: 10),
            _buildAlbumMetricsGrid(context, stats, totalRealStickers, rawDuplicateStickers, rawUniqueStickers),
            const SizedBox(height: 20),

            _buildSectionTitle(context, 'Costos Promedio'),
            const SizedBox(height: 10),
            _buildAverageCostsGrid(context, stats),
            const SizedBox(height: 24),

            // History Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionTitle(context, 'Historial de Movimientos'),
                Text(
                  '${transactions.length} registros',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // History List
            if (transactions.isEmpty)
              _buildEmptyHistory(context)
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: transactions.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final transaction = transactions[index];
                  return _buildTransactionCard(context, ref, transaction);
                },
              ),
            const SizedBox(height: 80), // bottom padding for FAB space
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Agregar Movimiento'),
        onPressed: () => _showAddEditTransactionDialog(context, ref),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _buildMainFinanceCard(BuildContext context, ExpenseStats stats) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.surfaceLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'GASTO NETO',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: AppTheme.primaryLight,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatCurrency(stats.netExpense),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const Divider(color: AppTheme.surfaceLight, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GASTO BRUTO',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatCurrency(stats.grossExpense),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.dangerRed,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'INGRESOS A FAVOR',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatCurrency(stats.revenue),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.normalGreen,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumMetricsGrid(BuildContext context, ExpenseStats stats, int totalReal, int duplicates, int uniques) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 2.8,
      children: [
        _buildMiniMetricCard(
          context: context,
          title: 'Avance del Álbum',
          value: '${stats.albumProgressPercent.toStringAsFixed(1)}%',
          icon: Icons.pie_chart_outline_rounded,
          color: Colors.amber,
        ),
        _buildMiniMetricCard(
          context: context,
          title: 'Totales Registradas',
          value: totalReal.toString(),
          icon: Icons.inventory_2_outlined,
          color: Colors.teal,
        ),
        _buildMiniMetricCard(
          context: context,
          title: 'Láminas Únicas',
          value: uniques.toString(),
          icon: Icons.check_circle_outline,
          color: AppTheme.normalGreen,
        ),
        _buildMiniMetricCard(
          context: context,
          title: 'Láminas Repetidas',
          value: duplicates.toString(),
          icon: Icons.copy_all_outlined,
          color: Colors.orange,
        ),
        _buildMiniMetricCard(
          context: context,
          title: 'Sobres Comprados',
          value: stats.packsBought.toString(),
          icon: Icons.markunread_mailbox_outlined,
          color: Colors.blue,
        ),
        _buildMiniMetricCard(
          context: context,
          title: 'Láminas Compradas',
          value: stats.stickersBought.toString(),
          icon: Icons.style_outlined,
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildAverageCostsGrid(BuildContext context, ExpenseStats stats) {
    return Row(
      children: [
        Expanded(
          child: _buildCostCard(
            line1: 'Costo por',
            line2: 'Sobre',
            value: _formatCurrency(stats.costPerPack, showDecimals: true),
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildCostCard(
            line1: 'Costo por',
            line2: 'Lámina',
            value: _formatCurrency(stats.costPerSticker, showDecimals: true),
            color: Colors.purple,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildCostCard(
            line1: 'Costo por',
            line2: 'Nueva',
            value: _formatCurrency(stats.costPerNewSticker, showDecimals: true),
            color: AppTheme.normalGreen,
          ),
        ),
      ],
    );
  }

  Widget _buildCostCard({
    required String line1,
    required String line2,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.surfaceLight, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$line1\n$line2',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetricCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.surfaceLight, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHistory(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 48,
              color: AppTheme.textSecondary.withOpacity(0.3),
            ),
            const SizedBox(height: 12),
            const Text(
              'No hay transacciones registradas',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Toca el botón de abajo para registrar tu primer gasto.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, WidgetRef ref, ExpenseMovement transaction) {
    IconData icon;
    Color iconColor;
    String typeLabel;
    Color amountColor;
    String amountPrefix;

    switch (transaction.type) {
      case MovementType.compraSobres:
        icon = Icons.markunread_mailbox_rounded;
        iconColor = Colors.blue;
        typeLabel = 'Compra de Sobres';
        amountColor = AppTheme.dangerRed;
        amountPrefix = '-';
        break;
      case MovementType.compraLaminas:
        icon = Icons.style_rounded;
        iconColor = Colors.purple;
        typeLabel = 'Compra de Láminas';
        amountColor = AppTheme.dangerRed;
        amountPrefix = '-';
        break;
      case MovementType.ventaLaminas:
        icon = Icons.sell_rounded;
        iconColor = AppTheme.normalGreen;
        typeLabel = 'Venta de Láminas';
        amountColor = AppTheme.normalGreen;
        amountPrefix = '+';
        break;
    }

    final detailText = transaction.type == MovementType.compraSobres
        ? '${transaction.quantity} sobres (${transaction.quantity * transaction.stickersPerPack} láminas)'
        : '${transaction.quantity} láminas';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.surfaceLight, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showAddEditTransactionDialog(context, ref, transaction: transaction),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          child: Row(
            children: [
              // Icon Circle
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      typeLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          _formatDate(transaction.date),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                         Expanded(
                          child: Text(
                            '• $detailText',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (transaction.note.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        transaction.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Price & Actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$amountPrefix${_formatCurrency(transaction.totalAmount)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: amountColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        color: AppTheme.textSecondary,
                        onPressed: () => _showAddEditTransactionDialog(context, ref, transaction: transaction),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        color: AppTheme.dangerRed.withOpacity(0.8),
                        onPressed: () => _showDeleteConfirmDialog(context, ref, transaction),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmDialog(BuildContext context, WidgetRef ref, ExpenseMovement transaction) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('¿Eliminar Movimiento?'),
          content: const Text(
            'Esta acción eliminará el registro de movimiento permanentemente y recalculará las estadísticas de gastos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            TextButton(
              onPressed: () {
                ref.read(albumProvider.notifier).deleteTransaction(transaction.id);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Movimiento eliminado correctamente.'),
                    backgroundColor: AppTheme.normalGreen,
                  ),
                );
              },
              child: const Text('Eliminar', style: TextStyle(color: AppTheme.dangerRed)),
            ),
          ],
        );
      },
    );
  }

  void _showAddEditTransactionDialog(BuildContext context, WidgetRef ref, {ExpenseMovement? transaction}) {
    final bool isEdit = transaction != null;
    
    // Form variables
    MovementType selectedType = transaction?.type ?? MovementType.compraSobres;
    DateTime selectedDate = transaction?.date ?? DateTime.now();
    
    final quantityController = TextEditingController(text: transaction?.quantity.toString() ?? '');
    final stickersPerPackController = TextEditingController(text: transaction?.stickersPerPack.toString() ?? '7');
    final totalAmountController = TextEditingController(text: transaction?.totalAmount.toString() ?? '');
    final noteController = TextEditingController(text: transaction?.note ?? '');

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final showStickersPerPack = selectedType == MovementType.compraSobres;

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(isEdit ? 'Editar Movimiento' : 'Agregar Movimiento'),
              content: SizedBox(
                width: double.maxFinite,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Dropdown Type
                        const Text(
                          'Tipo de movimiento',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<MovementType>(
                          value: selectedType,
                          decoration: InputDecoration(
                            fillColor: AppTheme.background,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: MovementType.compraSobres,
                              child: Text('Compra de Sobres'),
                            ),
                            DropdownMenuItem(
                              value: MovementType.compraLaminas,
                              child: Text('Compra de Láminas'),
                            ),
                            DropdownMenuItem(
                              value: MovementType.ventaLaminas,
                              child: Text('Venta de Láminas'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setStateDialog(() {
                                selectedType = val;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        // Date Selector
                        Row(
                          children: [
                            const Text(
                              'Fecha:',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.calendar_today, size: 14),
                              label: Text(_formatDate(selectedDate)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryLight,
                                side: const BorderSide(color: AppTheme.surfaceLight),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () async {
                                final DateTime? picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2030),
                                );
                                if (picked != null) {
                                  setStateDialog(() {
                                    selectedDate = picked;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Quantity Field
                        TextFormField(
                          controller: quantityController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: selectedType == MovementType.compraSobres ? 'Cantidad de sobres' : 'Cantidad de láminas',
                            hintText: 'Ej: 10',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa una cantidad';
                            }
                            final intVal = int.tryParse(value);
                            if (intVal == null || intVal <= 0) {
                              return 'Ingresa un número entero mayor a 0';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Stickers Per Pack (Only visible for sobres)
                        if (showStickersPerPack) ...[
                          TextFormField(
                            controller: stickersPerPackController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Láminas por sobre',
                              hintText: 'Por defecto: 7',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Por favor ingresa las figuras por sobre';
                              }
                              final intVal = int.tryParse(value);
                              if (intVal == null || intVal <= 0) {
                                return 'Ingresa un número entero mayor a 0';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Total Amount Field
                        TextFormField(
                          controller: totalAmountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Monto total (\$)',
                            hintText: 'Ej: 1500.00',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa el monto total';
                            }
                            final doubleVal = double.tryParse(value);
                            if (doubleVal == null || doubleVal < 0) {
                              return 'Ingresa un monto numérico válido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Notes Field
                        TextFormField(
                          controller: noteController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Nota (opcional)',
                            hintText: 'Ej: Comprado en kiosco central...',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(isEdit ? 'Guardar' : 'Agregar'),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      final newMovement = ExpenseMovement(
                        id: transaction?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                        type: selectedType,
                        date: selectedDate,
                        quantity: int.parse(quantityController.text),
                        stickersPerPack: showStickersPerPack ? int.parse(stickersPerPackController.text) : 5,
                        totalAmount: double.parse(totalAmountController.text),
                        note: noteController.text,
                      );

                      if (isEdit) {
                        ref.read(albumProvider.notifier).updateTransaction(newMovement);
                      } else {
                        ref.read(albumProvider.notifier).addTransaction(newMovement);
                      }
                      Navigator.of(context).pop();
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isEdit ? 'Movimiento actualizado correctamente.' : 'Movimiento agregado correctamente.'),
                          backgroundColor: AppTheme.normalGreen,
                        ),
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
