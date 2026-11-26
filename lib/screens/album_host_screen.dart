import 'package:flutter/material.dart';
import 'inventory_screen.dart';
import 'quarantine_screen.dart';
import '../theme/app_theme.dart';

class AlbumHostScreen extends StatelessWidget {
  const AlbumHostScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Álbum y Cuarentena'),
          bottom: const TabBar(
            indicatorColor: AppTheme.primaryLight,
            labelColor: AppTheme.primaryLight,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs: [
              Tab(
                text: 'Álbum',
                icon: Icon(Icons.view_list_rounded),
              ),
              Tab(
                text: 'Cuarentena',
                icon: Icon(Icons.lock_rounded),
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            InventoryScreen(),
            QuarantineScreen(),
          ],
        ),
      ),
    );
  }
}
