import '../services/update_set_data.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/team.dart';
import '../models/sticker.dart';
import '../models/transaction.dart';
import '../models/swap_transaction.dart';
import 'mock_data.dart';

class StorageService {
  static const String _teamsBoxName = 'teams_box';
  static const String _stickersBoxName = 'stickers_box';
  static const String _settingsBoxName = 'settings_box';
  static const String _transactionsBoxName = 'transactions_box';
  static const String _swapTransactionsBoxName = 'swap_transactions_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_teamsBoxName);
    await Hive.openBox(_stickersBoxName);
    await Hive.openBox(_settingsBoxName);
    await Hive.openBox(_transactionsBoxName);
    await Hive.openBox(_swapTransactionsBoxName);
    
    // Seed initial data if database is empty
    if (Hive.box(_teamsBoxName).isEmpty || Hive.box(_stickersBoxName).isEmpty) {
      await seedInitialData();
    }

    // One-time migration to update Egypt's defaults in existing databases
    final settingsBox = Hive.box(_settingsBoxName);
    final migratedEgypt = settingsBox.get('migrated_egypt_uncalled_v4', defaultValue: false) as bool;
    if (!migratedEgypt) {
      final stickersBox = Hive.box(_stickersBoxName);
      if (stickersBox.isNotEmpty) {
        final List<String> egyptUncalled = ['EGY4', 'EGY6', 'EGY16', 'EGY18'];
        for (final key in stickersBox.keys) {
          final val = stickersBox.get(key);
          if (val != null) {
            final Map<String, dynamic> map = Map<String, dynamic>.from(val as Map);
            final id = map['id'] as String;
            if (id.startsWith('EGY')) {
              final isCalledUp = !egyptUncalled.contains(id);
              if (map['isCalledUp'] != isCalledUp) {
                map['isCalledUp'] = isCalledUp;
                await stickersBox.put(key, map);
              }
            }
          }
        }
      }
      await settingsBox.put('migrated_egypt_uncalled_v4', true);
    }

    // Migration to force the official 118 uncalled players list and ignore user edits
    final migratedOfficial118 = settingsBox.get('migrated_official_118_uncalled_v5', defaultValue: false) as bool;
    if (!migratedOfficial118) {
      final stickersBox = Hive.box(_stickersBoxName);
      if (stickersBox.isNotEmpty) {
        final officialStickers = MockData.getStickers();
        final officialCalledUpMap = {for (var s in officialStickers) s.id: s.isCalledUp};
        
        for (final key in stickersBox.keys) {
          final val = stickersBox.get(key);
          if (val != null) {
            final Map<String, dynamic> map = Map<String, dynamic>.from(val as Map);
            final id = map['id'] as String;
            if (officialCalledUpMap.containsKey(id)) {
              final officialStatus = officialCalledUpMap[id]!;
              if (map['isCalledUp'] != officialStatus) {
                map['isCalledUp'] = officialStatus;
                await stickersBox.put(key, map);
              }
            }
          }
        }
      }
      await settingsBox.put('migrated_official_118_uncalled_v5', true);
    }
  }

  static Future<void> seedInitialData() async {
    final teams = MockData.getTeams();
    final stickers = MockData.getStickers();

    final teamsBox = Hive.box(_teamsBoxName);
    final stickersBox = Hive.box(_stickersBoxName);

    await teamsBox.clear();
    await stickersBox.clear();

    for (final team in teams) {
      await teamsBox.put(team.id, team.toJson());
    }

    for (final sticker in stickers) {
      await stickersBox.put(sticker.id, sticker.toJson());
    }
  }

  static const List<String> teamOrder = [
    'FWC',
    'MEX', 'RSA', 'KOR', 'CZE', // Grupo A
    'CAN', 'BIH', 'QAT', 'SUI', // Grupo B
    'BRA', 'MAR', 'HAI', 'SCO', // Grupo C
    'USA', 'PAR', 'AUS', 'TUR', // Grupo D
    'GER', 'CUW', 'CIV', 'ECU', // Grupo E
    'NED', 'JPN', 'SWE', 'TUN', // Grupo F
    'BEL', 'EGY', 'IRN', 'NZL', // Grupo G
    'ESP', 'CPV', 'KSA', 'URU', // Grupo H
    'FRA', 'SEN', 'IRQ', 'NOR', // Grupo I
    'ARG', 'ALG', 'AUT', 'JOR', // Grupo J
    'POR', 'COD', 'UZB', 'COL', // Grupo K
    'ENG', 'CRO', 'GHA', 'PAN', // Grupo L
  ];

  static List<Team> getTeams() {
    final box = Hive.box(_teamsBoxName);
    final List<Team> list = [];
    for (final key in box.keys) {
      final val = box.get(key);
      if (val != null) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(val as Map);
        list.add(Team.fromJson(map));
      }
    }
    // Sort teams by predefined official teamOrder list
    list.sort((a, b) {
      final indexA = teamOrder.indexOf(a.id);
      final indexB = teamOrder.indexOf(b.id);
      return indexA.compareTo(indexB);
    });
    return list;
  }

  static List<Sticker> getStickers() {
    final box = Hive.box(_stickersBoxName);
    final List<Sticker> list = [];
    for (final key in box.keys) {
      final val = box.get(key);
      if (val != null) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(val as Map);
        list.add(Sticker.fromJson(map));
      }
    }
    // Sort stickers by teamId, then by number (to keep numeric order ARG1, ARG2... ARG20)
    list.sort((a, b) {
      final teamCompare = a.teamId.compareTo(b.teamId);
      if (teamCompare != 0) return teamCompare;
      return a.number.compareTo(b.number);
    });
    return list;
  }

  static Future<void> saveSticker(Sticker sticker) async {
    final box = Hive.box(_stickersBoxName);
    await box.put(sticker.id, sticker.toJson());
  }

  static Future<void> saveTeam(Team team) async {
    final box = Hive.box(_teamsBoxName);
    await box.put(team.id, team.toJson());
  }

  static UpdateSetMode getUpdateSetMode() {
    final box = Hive.box(_settingsBoxName);
    final val = box.get('update_set_mode');
    if (val != null) {
      if (val is int) {
        return UpdateSetMode.values[val];
      } else if (val is String) {
        return UpdateSetMode.values.firstWhere((e) => e.toString() == val, orElse: () => UpdateSetMode.none);
      }
    }
    // Migration
    final oldQuarantine = box.get('quarantine_enabled');
    if (oldQuarantine == true) {
      return UpdateSetMode.quarantine;
    }
    return UpdateSetMode.none;
  }

  static Future<void> setUpdateSetMode(UpdateSetMode mode) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('update_set_mode', mode.index);
  }

  static bool isMcdonaldsEnabled() {
    final box = Hive.box(_settingsBoxName);
    return box.get('mcdonalds_enabled', defaultValue: false) as bool;
  }

  static Future<void> setMcdonaldsEnabled(bool enabled) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('mcdonalds_enabled', enabled);
  }

  static bool isCodesViewEnabled() {
    final box = Hive.box(_settingsBoxName);
    return box.get('codes_view_enabled', defaultValue: false) as bool;
  }

  static Future<void> setCodesViewEnabled(bool enabled) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('codes_view_enabled', enabled);
  }

  static String? getUsername() {
    final box = Hive.box(_settingsBoxName);
    return box.get('username') as String?;
  }

  static Future<void> setUsername(String username) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('username', username);
  }


  static List<ExpenseMovement> getTransactions() {
    final box = Hive.box(_transactionsBoxName);
    final List<ExpenseMovement> list = [];
    for (final key in box.keys) {
      final val = box.get(key);
      if (val != null) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(val as Map);
        list.add(ExpenseMovement.fromJson(map));
      }
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static Future<void> saveTransaction(ExpenseMovement transaction) async {
    final box = Hive.box(_transactionsBoxName);
    await box.put(transaction.id, transaction.toJson());
  }

  static Future<void> deleteTransaction(String id) async {
    final box = Hive.box(_transactionsBoxName);
    await box.delete(id);
  }

  static Future<void> resetAll() async {
    await seedInitialData();
    await setUpdateSetMode(UpdateSetMode.none);
    await setMcdonaldsEnabled(false);
    await Hive.box(_transactionsBoxName).clear();
    await Hive.box(_swapTransactionsBoxName).clear();
  }

  static List<SwapTransaction> getSwapTransactions() {
    final box = Hive.box(_swapTransactionsBoxName);
    final List<SwapTransaction> list = [];
    for (final key in box.keys) {
      final val = box.get(key);
      if (val != null) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(val as Map);
        list.add(SwapTransaction.fromJson(map));
      }
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static Future<void> saveSwapTransaction(SwapTransaction tx) async {
    final box = Hive.box(_swapTransactionsBoxName);
    await box.put(tx.id, tx.toJson());
  }

  static Future<void> deleteSwapTransaction(String id) async {
    final box = Hive.box(_swapTransactionsBoxName);
    await box.delete(id);
  }
}
