import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/sticker_provider.dart';
import '../theme/app_theme.dart';
import '../services/export_service.dart';
import 'quarantine_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(albumProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil y Ajustes'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Sección de Usuario
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Usuario',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryLight,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_rounded, color: AppTheme.textPrimary),
            title: const Text('Nombre de usuario'),
            subtitle: Text(state.username.isEmpty ? 'No configurado' : state.username),
            trailing: const Icon(Icons.edit_rounded, color: AppTheme.textSecondary, size: 20),
            onTap: () => showUsernameDialog(context, ref, canCancel: true),
          ),
          const Divider(height: 32),

          // Sección de Set de Actualización
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Set de Actualización',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryLight,
              ),
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppTheme.warningOrange),
            ),
            color: AppTheme.surfaceLight,
            child: ListTile(
              leading: const Icon(Icons.sync_rounded, color: AppTheme.warningOrange),
              title: const Text('Set de Actualización'),
              subtitle: const Text('Gestiona cómo coleccionas a los nuevos convocados.'),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppTheme.textSecondary),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const QuarantineScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Sección de Preferencias
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Preferencias',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryLight,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: _buildViewOptionCard(
                    context: context,
                    title: 'Vista Clásica',
                    description: 'Lista detallada',
                    isSelected: !state.isCodesViewEnabled,
                    miniImage: _buildListMiniImage(),
                    onTap: () => ref.read(albumProvider.notifier).setCodesViewEnabled(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildViewOptionCard(
                    context: context,
                    title: 'Vista Códigos',
                    description: 'Cuadrícula rápida',
                    isSelected: state.isCodesViewEnabled,
                    miniImage: _buildGridMiniImage(),
                    onTap: () => ref.read(albumProvider.notifier).setCodesViewEnabled(true),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 32),

          // Sección de Datos
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Datos y Respaldo',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryLight,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.file_download_outlined, color: AppTheme.normalGreen),
            title: const Text('Exportar Álbum'),
            subtitle: const Text('Copia un respaldo de tu progreso al portapapeles.'),
            onTap: () {
              final backupText = ExportService.generateFullBackupText(
                username: state.username,
                updateSetMode: state.updateSetMode,
                isMcdonaldsEnabled: state.isMcdonaldsEnabled,
                stickers: state.stickers,
                teams: state.teams,
                transactions: state.transactions,
                swapTransactions: state.swapTransactions,
              );
              Clipboard.setData(ClipboardData(text: backupText));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Copia de seguridad copiada al portapapeles.'),
                  backgroundColor: AppTheme.normalGreen,
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.file_upload_outlined, color: AppTheme.warningOrange),
            title: const Text('Importar Álbum'),
            subtitle: const Text('Restaura tu progreso pegando un texto de respaldo.'),
            onTap: () => _showImportAlbumFromTextDialog(context, ref, state.username),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.delete_forever_rounded, color: AppTheme.dangerRed),
            title: const Text('Reiniciar Colección', style: TextStyle(color: AppTheme.dangerRed)),
            subtitle: const Text('Borrará todo tu progreso. No se puede deshacer.', style: TextStyle(color: AppTheme.dangerRed)),
            onTap: () => _showResetDialog(context, ref),
          ),
          const SizedBox(height: 32),
          const Center(
            child: Text(
              'Laminitas v1.9.0\nDesarrollado por cristobal.nan',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  static Widget _buildViewOptionCard({
    required BuildContext context,
    required String title,
    required String description,
    required bool isSelected,
    required Widget miniImage,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryLight.withValues(alpha: 0.1) : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryLight : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            miniImage,
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppTheme.primaryLight : AppTheme.textPrimary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildListMiniImage() {
    return Container(
      width: 60,
      height: 60,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(3, (index) => Row(
          children: [
            Container(width: 12, height: 12, color: AppTheme.primaryLight.withValues(alpha: 0.8)),
            const SizedBox(width: 6),
            Expanded(child: Container(height: 8, color: AppTheme.textSecondary.withValues(alpha: 0.3))),
          ],
        )),
      ),
    );
  }

  static Widget _buildGridMiniImage() {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(8),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        physics: const NeverScrollableScrollPhysics(),
        children: List.generate(9, (index) => Container(color: AppTheme.primaryLight.withValues(alpha: 0.8))),
      ),
    );
  }

  static void _showResetDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('¿Reiniciar Colección?'),
          content: const Text(
            'Se restablecerán todas las cantidades a 0 y se recargarán los equipos por defecto. Esta acción no se puede deshacer.',
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text('Reiniciar', style: TextStyle(color: AppTheme.dangerRed)),
              onPressed: () async {
                Navigator.of(context).pop();
                await ref.read(albumProvider.notifier).resetAllData();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Base de datos restablecida correctamente.'),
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
  }

  static void showUsernameDialog(BuildContext context, WidgetRef ref, {required bool canCancel}) {
    final controller = TextEditingController(
      text: ref.read(albumProvider).username,
    );
    showDialog(
      context: context,
      barrierDismissible: canCancel,
      builder: (BuildContext dialogContext) {
        return PopScope(
          canPop: canCancel,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              canCancel ? 'Cambiar Nombre' : '¡Bienvenido!',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!canCancel) ...[
                  const Text(
                    'Para comenzar a seguir tu colección, por favor ingresa tu nombre:',
                    style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Nombre de usuario',
                    labelStyle: const TextStyle(color: AppTheme.textSecondary),
                    hintText: 'Ej: Cristián',
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.primaryLight, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.surfaceLight, width: 1.5),
                    ),
                    filled: true,
                    fillColor: AppTheme.background,
                  ),
                ),
                if (!canCancel) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        _showImportAlbumFromTextDialog(dialogContext, ref, controller.text.trim(), closeParentOnSuccess: true);
                      },
                      icon: const Icon(Icons.file_open_outlined, color: AppTheme.primaryLight),
                      label: const Text(
                        '¿Importar desde texto?',
                        style: TextStyle(color: AppTheme.primaryLight, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ]
              ],
            ),
            actions: [
              if (canCancel)
                TextButton(
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                child: Text(canCancel ? 'Guardar' : 'Empezar'),
                onPressed: () {
                  final name = controller.text.trim();
                  if (name.isNotEmpty) {
                    ref.read(albumProvider.notifier).setUsername(name);
                    Navigator.of(dialogContext).pop();
                    if (!canCancel) {
                      _showViewSelectionDialog(context, ref);
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Por favor, ingresa un nombre válido.'),
                        backgroundColor: AppTheme.dangerRed,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  static void _showImportAlbumFromTextDialog(BuildContext parentContext, WidgetRef ref, String typedUsername, {bool closeParentOnSuccess = false}) {
    final textController = TextEditingController();
    showDialog(
      context: parentContext,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppTheme.warningOrange),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Importar Álbum',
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
                const Text(
                  '¿Quieres importar este álbum? Sobrescribirá todo.',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerRed, fontSize: 14),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pega el texto exportado de Laminitas (y otras apps) o de esta aplicación:',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: textController,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  decoration: InputDecoration(
                    hintText: 'Pegar texto aquí...',
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.primaryLight, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.surfaceLight, width: 1.5),
                    ),
                    filled: true,
                    fillColor: AppTheme.background,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.dangerRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Importar'),
              onPressed: () async {
                final input = textController.text.trim();
                if (input.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('El texto está vacío.'),
                      backgroundColor: AppTheme.dangerRed,
                    ),
                  );
                  return;
                }

                try {
                  await ref.read(albumProvider.notifier).importAlbumFromText(input);

                  final finalUsername = typedUsername.isNotEmpty ? typedUsername : ref.read(albumProvider).username;
                  if (finalUsername.isNotEmpty) {
                    ref.read(albumProvider.notifier).setUsername(finalUsername);
                  } else {
                    ref.read(albumProvider.notifier).setUsername('Coleccionista');
                  }

                  if (context.mounted) {
                    Navigator.of(context).pop();
                    if (closeParentOnSuccess) {
                      Navigator.of(parentContext).pop();
                    }
                    
                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      const SnackBar(
                        content: Text('¡Colección importada con éxito!'),
                        backgroundColor: AppTheme.normalGreen,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Error al importar: formato incorrecto.'),
                        backgroundColor: AppTheme.dangerRed,
                      ),
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  static void _showViewSelectionDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Elige tu vista', style: TextStyle(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '¿Cómo prefieres ver tu álbum?',
                  style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildViewOptionCard(
                        context: dialogContext,
                        title: 'Vista Clásica',
                        description: 'Lista detallada',
                        isSelected: !ref.read(albumProvider).isCodesViewEnabled,
                        miniImage: _buildListMiniImage(),
                        onTap: () {
                          ref.read(albumProvider.notifier).setCodesViewEnabled(false);
                          Navigator.of(dialogContext).pop();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildViewOptionCard(
                        context: dialogContext,
                        title: 'Vista Códigos',
                        description: 'Cuadrícula rápida',
                        isSelected: ref.read(albumProvider).isCodesViewEnabled,
                        miniImage: _buildGridMiniImage(),
                        onTap: () {
                          ref.read(albumProvider.notifier).setCodesViewEnabled(true);
                          Navigator.of(dialogContext).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
