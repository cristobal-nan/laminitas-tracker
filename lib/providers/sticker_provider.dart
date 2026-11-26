import '../services/update_set_data.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/team.dart';
import '../models/sticker.dart';
import '../models/transaction.dart';
import '../models/swap_transaction.dart';
import '../services/storage_service.dart';
import '../services/export_service.dart';

class AlbumState {
  final List<Team> teams;
  final List<Sticker> stickers;
  final UpdateSetMode updateSetMode;
  final bool isMcdonaldsEnabled;
  final bool isCodesViewEnabled;
  final List<ExpenseMovement> transactions;
  final String username;
  final List<SwapTransaction> swapTransactions;

  AlbumState({
    required this.teams,
    required this.stickers,
    required this.updateSetMode,
    required this.isMcdonaldsEnabled,
    required this.isCodesViewEnabled,
    required this.transactions,
    required this.username,
    required this.swapTransactions,
  });

  AlbumState copyWith({
    List<Team>? teams,
    List<Sticker>? stickers,
    UpdateSetMode? updateSetMode,
    bool? isMcdonaldsEnabled,
    bool? isCodesViewEnabled,
    List<ExpenseMovement>? transactions,
    String? username,
    List<SwapTransaction>? swapTransactions,
  }) {
    return AlbumState(
      teams: teams ?? this.teams,
      stickers: stickers ?? this.stickers,
      updateSetMode: updateSetMode ?? this.updateSetMode,
      isMcdonaldsEnabled: isMcdonaldsEnabled ?? this.isMcdonaldsEnabled,
      isCodesViewEnabled: isCodesViewEnabled ?? this.isCodesViewEnabled,
      transactions: transactions ?? this.transactions,
      username: username ?? this.username,
      swapTransactions: swapTransactions ?? this.swapTransactions,
    );
  }
}

class AlbumNotifier extends Notifier<AlbumState> {
  @override
  AlbumState build() {
    final teams = StorageService.getTeams();
    final confirmedTeams = teams.map((t) {
      if (!t.isConfirmed) {
        final updated = t.copyWith(isConfirmed: true);
        StorageService.saveTeam(updated);
        return updated;
      }
      return t;
    }).toList();

    return AlbumState(
      teams: confirmedTeams,
      stickers: StorageService.getStickers(),
      updateSetMode: StorageService.getUpdateSetMode(),
      isMcdonaldsEnabled: StorageService.isMcdonaldsEnabled(),
      isCodesViewEnabled: StorageService.isCodesViewEnabled(),
      transactions: StorageService.getTransactions(),
      username: StorageService.getUsername() ?? '',
      swapTransactions: StorageService.getSwapTransactions(),
    );
  }

  void setUsername(String username) {
    StorageService.setUsername(username);
    state = state.copyWith(username: username);
  }

  void setCodesViewEnabled(bool enabled) {
    StorageService.setCodesViewEnabled(enabled);
    state = state.copyWith(isCodesViewEnabled: enabled);
  }

  // Action: Increment count of a sticker
  void incrementSticker(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final newCount = s.count + 1;
          final updated = s.copyWith(
            count: newCount,
            isNotPastedYet: (newCount == 2 && s.isPastedPrematurely) ? false : s.isNotPastedYet,
            isPastedPrematurely: newCount >= 2 ? false : s.isPastedPrematurely,
          );
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Decrement count of a sticker (minimum 0)
  void decrementSticker(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId && s.count > 0) {
          final newCount = s.count - 1;
          final resetNotPasted = (newCount == 0 && s.goldCount == 0);
          final updated = s.copyWith(
            count: newCount,
            isNotPastedYet: resetNotPasted ? false : s.isNotPastedYet,
          );
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Increment gold count of a sticker (for team photo 13)
  void incrementGoldSticker(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final bool isMcdonaldsGold = s.number == 13 && s.teamId != 'FWC';
          final bool shouldNotPasteYet = isMcdonaldsGold && s.teamId != 'ARG';
          final updated = s.copyWith(
            goldCount: s.goldCount + 1,
            isNotPastedYet: shouldNotPasteYet ? true : s.isNotPastedYet,
          );
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Decrement gold count of a sticker (for team photo 13)
  void decrementGoldSticker(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId && s.goldCount > 0) {
          final newGoldCount = s.goldCount - 1;
          final resetNotPasted = (s.count == 0 && newGoldCount == 0);
          final updated = s.copyWith(
            goldCount: newGoldCount,
            isNotPastedYet: resetNotPasted ? false : s.isNotPastedYet,
          );
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle isPastedPrematurely for quarantine stickers
  void togglePastedPrematurely(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(isPastedPrematurely: !s.isPastedPrematurely);
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle isNotPastedYet
  void toggleNotPastedYet(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(
            isNotPastedYet: !s.isNotPastedYet,
            isExchangeableWhenNotPasted: !s.isNotPastedYet ? s.isExchangeableWhenNotPasted : false, // Reset sub-option when unchecking
          );
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle isExchangeableWhenNotPasted
  void toggleExchangeableWhenNotPasted(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(isExchangeableWhenNotPasted: !s.isExchangeableWhenNotPasted);
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle isNotToExchange
  void toggleNotToExchange(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(isNotToExchange: !s.isNotToExchange);
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle wantsExtraCopy
  void toggleWantsExtraCopy(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(wantsExtraCopy: !s.wantsExtraCopy);
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle isGoldNotPastedYet
  void toggleGoldNotPastedYet(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(
            isGoldNotPastedYet: !s.isGoldNotPastedYet,
            isGoldExchangeableWhenNotPasted: !s.isGoldNotPastedYet ? s.isGoldExchangeableWhenNotPasted : false,
          );
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle isGoldExchangeableWhenNotPasted
  void toggleGoldExchangeableWhenNotPasted(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(isGoldExchangeableWhenNotPasted: !s.isGoldExchangeableWhenNotPasted);
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Toggle isGoldNotToExchange
  void toggleGoldNotToExchange(String stickerId) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (s.id == stickerId) {
          final updated = s.copyWith(isGoldNotToExchange: !s.isGoldNotToExchange);
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  // Action: Update team confirmation status
  void updateTeamConfirmation(String teamId, bool status) {
    state = state.copyWith(
      teams: state.teams.map((t) {
        if (t.id == teamId) {
          final updated = t.copyWith(isConfirmed: status);
          StorageService.saveTeam(updated);
          return updated;
        }
        return t;
      }).toList(),
    );
  }


  void setUpdateSetMode(UpdateSetMode enabled) {
    StorageService.setUpdateSetMode(enabled);
    state = state.copyWith(updateSetMode: enabled);
  }

  void setMcdonaldsEnabled(bool enabled) {
    StorageService.setMcdonaldsEnabled(enabled);
    state = state.copyWith(isMcdonaldsEnabled: enabled);
  }

  void addTransaction(ExpenseMovement transaction) {
    final updatedList = [...state.transactions, transaction];
    updatedList.sort((a, b) => b.date.compareTo(a.date));
    StorageService.saveTransaction(transaction);
    state = state.copyWith(transactions: updatedList);
  }

  void updateTransaction(ExpenseMovement transaction) {
    final updatedList = state.transactions.map((t) => t.id == transaction.id ? transaction : t).toList();
    updatedList.sort((a, b) => b.date.compareTo(a.date));
    StorageService.saveTransaction(transaction);
    state = state.copyWith(transactions: updatedList);
  }

  void deleteTransaction(String transactionId) {
    final updatedList = state.transactions.where((t) => t.id != transactionId).toList();
    StorageService.deleteTransaction(transactionId);
    state = state.copyWith(transactions: updatedList);
  }

  // Action: Reset all data to mocks
  Future<void> resetAllData() async {
    await StorageService.resetAll();
    state = AlbumState(
      teams: StorageService.getTeams(),
      stickers: StorageService.getStickers(),
      updateSetMode: UpdateSetMode.none,
      isMcdonaldsEnabled: false,
      isCodesViewEnabled: false,
      transactions: [],
      username: StorageService.getUsername() ?? '',
      swapTransactions: [],
    );
  }

  Future<void> importAlbumFromText(String text) async {
    if (text.startsWith('LAMINITAS_BACKUP_V3:') || text.startsWith('LAMINITAS_BACKUP_V4:') || text.startsWith('LAMINITAS_BACKUP_V5:')) {
      final prefix = text.startsWith('LAMINITAS_BACKUP_V3:') ? 'LAMINITAS_BACKUP_V3:' : (text.startsWith('LAMINITAS_BACKUP_V4:') ? 'LAMINITAS_BACKUP_V4:' : 'LAMINITAS_BACKUP_V5:');
      final content = text.substring(prefix.length).trim();
      final sections = content.split(';');

      String importedUsername = state.username;
      UpdateSetMode quarantine = UpdateSetMode.none;
      bool mcdonalds = false;
      final List<String> confirmedTeamsList = [];
      final Map<String, Map<String, dynamic>> stickerUpdates = {};
      final List<ExpenseMovement> importedTxs = [];
      final List<SwapTransaction> importedSwaps = [];

      for (final sec in sections) {
        if (sec.isEmpty) continue;
        final colonIdx = sec.indexOf(':');
        if (colonIdx == -1) continue;

        final key = sec.substring(0, colonIdx);
        final val = sec.substring(colonIdx + 1);

        if (key == 'CONFIG') {
          final pairs = val.split(',');
          for (final pair in pairs) {
            final eqIdx = pair.indexOf('=');
            if (eqIdx == -1) continue;
            final k = pair.substring(0, eqIdx).trim();
            final v = pair.substring(eqIdx + 1).trim();
            if (k == 'username') {
              importedUsername = v;
            } else if (k == 'q') {
              quarantine = UpdateSetMode.values[int.tryParse(v) ?? 0];
            } else if (k == 'm') {
              mcdonalds = v == '1';
            }
          }
        } else if (key == 'CONFIRMED') {
          if (val.isNotEmpty) {
            confirmedTeamsList.addAll(val.split(','));
          }
        } else if (key == 'STICKERS') {
          if (val.isNotEmpty) {
            void parsePropsAndSave(String id, String propsStr, {bool isV5 = false}) {
              int count = (isV5 && !propsStr.contains('c')) ? 1 : 0;
              int goldCount = 0;
              bool isCalledUp = true;
              bool isPastedPrematurely = false;
              bool isNotPastedYet = false;
              bool isNotToExchange = false;
              bool isExchangeableWhenNotPasted = false;
              bool isGoldNotPastedYet = false;
              bool isGoldNotToExchange = false;
              bool isGoldExchangeableWhenNotPasted = false;
              bool hasUpdateSetCopy = false;
              bool wantsExtraCopy = false;

              int idx = 0;
              while (idx < propsStr.length) {
                final char = propsStr[idx];
                if (char == 'c') {
                  idx++;
                  final numBuffer = StringBuffer();
                  while (idx < propsStr.length && RegExp(r'\d').hasMatch(propsStr[idx])) {
                    numBuffer.write(propsStr[idx]);
                    idx++;
                  }
                  count = int.tryParse(numBuffer.toString()) ?? 0;
                } else if (char == 'g') {
                  idx++;
                  final numBuffer = StringBuffer();
                  while (idx < propsStr.length && RegExp(r'\d').hasMatch(propsStr[idx])) {
                    numBuffer.write(propsStr[idx]);
                    idx++;
                  }
                  goldCount = int.tryParse(numBuffer.toString()) ?? 0;
                } else if (char == 'u') {
                  isCalledUp = false;
                  idx++;
                } else if (char == 'p') {
                  isPastedPrematurely = true;
                  idx++;
                } else if (char == 'y') {
                  isNotPastedYet = true;
                  idx++;
                } else if (char == 'e') {
                  isNotToExchange = true;
                  idx++;
                } else if (char == 'x') {
                  isExchangeableWhenNotPasted = true;
                  idx++;
                } else if (char == 'Y') {
                  isGoldNotPastedYet = true;
                  idx++;
                } else if (char == 'E') {
                  isGoldNotToExchange = true;
                  idx++;
                } else if (char == 'X') {
                  isGoldExchangeableWhenNotPasted = true;
                  idx++;
                } else if (char == 'h') {
                  hasUpdateSetCopy = true;
                  idx++;
                } else if (char == 'w') {
                  wantsExtraCopy = true;
                  idx++;
                } else {
                  idx++;
                }
              }

              final actualId = (id == 'FWC0' || id == 'FWC00') ? '00' : id;
              stickerUpdates[actualId] = {
                'c': count,
                'g': goldCount,
                'u': isCalledUp,
                'p': isPastedPrematurely,
                'y': isNotPastedYet,
                'e': isNotToExchange,
                'x': isExchangeableWhenNotPasted,
                'Y': isGoldNotPastedYet,
                'E': isGoldNotToExchange,
                'X': isGoldExchangeableWhenNotPasted,
                'h': hasUpdateSetCopy,
                'w': wantsExtraCopy,
              };
            }

            if (text.startsWith('LAMINITAS_BACKUP_V5:')) {
              final teamBlocks = val.split('|');
              for (final block in teamBlocks) {
                final parts = block.split(':');
                if (parts.length != 2) continue;
                final teamId = parts[0].trim();
                final items = parts[1].split(',');
                for (final item in items) {
                  final match = RegExp(r'^(\d+)(.*)$').firstMatch(item);
                  if (match == null) continue;
                  final numberStr = match.group(1)!;
                  final id = (teamId == 'FWC' && (numberStr == '0' || numberStr == '00')) ? '00' : '$teamId$numberStr';
                  final propsStr = match.group(2)!;
                  parsePropsAndSave(id, propsStr, isV5: true);
                }
              }
            } else if (text.startsWith('LAMINITAS_BACKUP_V4:')) {
              final teamBlocks = val.split('|');
              for (final block in teamBlocks) {
                final parts = block.split(':');
                if (parts.length != 2) continue;
                final teamId = parts[0].trim();
                final items = parts[1].split(',');
                for (final item in items) {
                  final parenIdx = item.indexOf('(');
                  if (parenIdx == -1) continue;
                  final numberStr = item.substring(0, parenIdx).trim();
                  final id = (teamId == 'FWC' && (numberStr == '0' || numberStr == '00')) ? '00' : '$teamId$numberStr';
                  final propsStr = item.substring(parenIdx + 1, item.length - 1).trim();
                  parsePropsAndSave(id, propsStr);
                }
              }
            } else {
              final items = val.split(',');
              for (final item in items) {
                final parenIdx = item.indexOf('(');
                if (parenIdx == -1) continue;
                var id = item.substring(0, parenIdx).trim();
                if (id == 'FWC0' || id == 'FWC00') id = '00';
                final propsStr = item.substring(parenIdx + 1, item.length - 1).trim();
                parsePropsAndSave(id, propsStr);
              }
            }
          }
        } else if (key == 'TRANSACTIONS') {
          if (val.isNotEmpty) {
            final items = val.split(',');
            for (final item in items) {
              final parts = item.split('|');
              if (parts.length < 7) continue;
              importedTxs.add(ExpenseMovement(
                id: parts[0],
                type: MovementType.values.byName(parts[1]),
                date: DateTime.parse(parts[2]),
                quantity: int.tryParse(parts[3]) ?? 0,
                stickersPerPack: int.tryParse(parts[4]) ?? 5,
                totalAmount: double.tryParse(parts[5]) ?? 0.0,
                note: parts[6],
              ));
            }
          }
        } else if (key == 'SWAPS') {
          if (val.isNotEmpty) {
            final items = val.split(',');
            for (final item in items) {
              final parts = item.split('|');
              if (parts.length < 6) continue;
              final given = parts[3].isEmpty ? <String>[] : parts[3].split(':');
              final received = parts[4].isEmpty ? <String>[] : parts[4].split(':');
              final pasted = parts[5].isEmpty ? <String>[] : parts[5].split(':');
              importedSwaps.add(SwapTransaction(
                id: parts[0],
                collectorName: parts[1],
                date: DateTime.parse(parts[2]),
                stickersGiven: given,
                stickersReceived: received,
                stickersPasted: pasted,
              ));
            }
          }
        }
      }

      await StorageService.resetAll();

      await StorageService.setUsername(importedUsername);
      await StorageService.setUpdateSetMode(quarantine);
      await StorageService.setMcdonaldsEnabled(mcdonalds);

      final defaultStickers = StorageService.getStickers();
      final List<Sticker> finalStickers = [];
      for (final s in defaultStickers) {
        final update = stickerUpdates[s.id] ?? (s.id == '00' ? (stickerUpdates['FWC0'] ?? stickerUpdates['FWC00']) : null);
        if (update != null) {
          final updated = s.copyWith(
            count: update['c'] as int,
            goldCount: update['g'] as int,
            isCalledUp: update['u'] as bool,
            isPastedPrematurely: update['p'] as bool,
            isNotPastedYet: update['y'] as bool,
            isNotToExchange: update['e'] as bool,
            isExchangeableWhenNotPasted: update['x'] as bool? ?? false,
            isGoldNotPastedYet: update['Y'] as bool? ?? false,
            isGoldNotToExchange: update['E'] as bool? ?? false,
            isGoldExchangeableWhenNotPasted: update['X'] as bool? ?? false,
            hasUpdateSetCopy: update['h'] as bool? ?? false,
            wantsExtraCopy: update['w'] as bool? ?? false,
          );
          await StorageService.saveSticker(updated);
          finalStickers.add(updated);
        } else {
          await StorageService.saveSticker(s);
          finalStickers.add(s);
        }
      }

      final defaultTeams = StorageService.getTeams();
      final List<Team> finalTeams = [];
      for (final t in defaultTeams) {
        final isConfirmed = confirmedTeamsList.contains(t.id);
        final updated = t.copyWith(isConfirmed: isConfirmed);
        await StorageService.saveTeam(updated);
        finalTeams.add(updated);
      }

      for (final tx in importedTxs) {
        await StorageService.saveTransaction(tx);
      }

      for (final sw in importedSwaps) {
        await StorageService.saveSwapTransaction(sw);
      }

      state = AlbumState(
        teams: finalTeams,
        stickers: finalStickers,
        updateSetMode: quarantine,
        isMcdonaldsEnabled: mcdonalds,
        isCodesViewEnabled: false,
        transactions: importedTxs..sort((a, b) => b.date.compareTo(a.date)),
        username: importedUsername,
        swapTransactions: importedSwaps..sort((a, b) => b.date.compareTo(a.date)),
      );
    } else if (text.startsWith('LAMINITAS_BACKUP_V2:')) {
      final base64Part = text.substring('LAMINITAS_BACKUP_V2:'.length).trim();
      final bytes = base64Decode(base64Part);
      final jsonStr = utf8.decode(bytes);
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      await StorageService.resetAll();

      final newUsername = data['username'] as String? ?? state.username;
      final quarantine = data['isQuarantineEnabled'] == true ? UpdateSetMode.quarantine : UpdateSetMode.none;
      final mcdonalds = data['isMcdonaldsEnabled'] as bool? ?? false;

      await StorageService.setUsername(newUsername);
      await StorageService.setUpdateSetMode(quarantine);
      await StorageService.setMcdonaldsEnabled(mcdonalds);

      // Restore stickers: first load all default stickers, then apply imported updates
      final defaultStickers = StorageService.getStickers();
      final importedStickersList = data['stickers'] as List<dynamic>? ?? [];
      final Map<String, Map<String, dynamic>> importedStickersMap = {};
      for (final sItem in importedStickersList) {
        final map = Map<String, dynamic>.from(sItem as Map);
        final id = map['id'] as String;
        importedStickersMap[id] = map;
      }

      final List<Sticker> finalStickers = [];
      for (final s in defaultStickers) {
        final updateMap = importedStickersMap[s.id] ?? (s.id == '00' ? (importedStickersMap['FWC0'] ?? importedStickersMap['FWC00']) : null);
        if (updateMap != null) {
          final updated = s.copyWith(
            count: updateMap['c'] as int? ?? 0,
            goldCount: updateMap['g'] as int? ?? 0,
            isCalledUp: updateMap['u'] as bool? ?? true,
            isPastedPrematurely: updateMap['p'] as bool? ?? false,
            isNotPastedYet: updateMap['y'] as bool? ?? false,
            isNotToExchange: updateMap['e'] as bool? ?? false,
          );
          await StorageService.saveSticker(updated);
          finalStickers.add(updated);
        } else {
          await StorageService.saveSticker(s);
          finalStickers.add(s);
        }
      }

      // Restore teams: first load all default teams, then set isConfirmed based on confirmedTeams list
      final defaultTeams = StorageService.getTeams();
      final confirmedTeamsList = List<String>.from(data['confirmedTeams'] as List? ?? []);
      final List<Team> finalTeams = [];
      for (final t in defaultTeams) {
        final isConfirmed = confirmedTeamsList.contains(t.id);
        final updated = t.copyWith(isConfirmed: isConfirmed);
        await StorageService.saveTeam(updated);
        finalTeams.add(updated);
      }

      // Restore transactions
      final txsJson = data['transactions'] as List<dynamic>? ?? [];
      final List<ExpenseMovement> importedTxs = [];
      for (final txJson in txsJson) {
        final map = Map<String, dynamic>.from(txJson as Map);
        final tx = ExpenseMovement(
          id: map['id'] as String,
          type: MovementType.values.byName(map['t'] as String),
          date: DateTime.parse(map['d'] as String),
          quantity: map['q'] as int,
          stickersPerPack: map['s'] as int? ?? 5,
          totalAmount: (map['a'] as num).toDouble(),
          note: map['n'] as String? ?? '',
        );
        await StorageService.saveTransaction(tx);
        importedTxs.add(tx);
      }

      // Restore swapTransactions
      final swapsJson = data['swapTransactions'] as List<dynamic>? ?? [];
      final List<SwapTransaction> importedSwaps = [];
      for (final swapJson in swapsJson) {
        final map = Map<String, dynamic>.from(swapJson as Map);
        final swap = SwapTransaction(
          id: map['id'] as String,
          collectorName: map['c'] as String,
          date: DateTime.parse(map['d'] as String),
          stickersGiven: List<String>.from(map['g'] as List? ?? []),
          stickersReceived: List<String>.from(map['r'] as List? ?? []),
          stickersPasted: List<String>.from(map['p'] as List? ?? []),
        );
        await StorageService.saveSwapTransaction(swap);
        importedSwaps.add(swap);
      }

      state = AlbumState(
        teams: finalTeams,
        stickers: finalStickers,
        updateSetMode: quarantine,
        isMcdonaldsEnabled: mcdonalds,
        isCodesViewEnabled: false,
        transactions: importedTxs..sort((a, b) => b.date.compareTo(a.date)),
        username: newUsername,
        swapTransactions: importedSwaps..sort((a, b) => b.date.compareTo(a.date)),
      );
    } else if (text.startsWith('LAMINITAS_BACKUP_V1:')) {
      final base64Part = text.substring('LAMINITAS_BACKUP_V1:'.length).trim();
      final bytes = base64Decode(base64Part);
      final jsonStr = utf8.decode(bytes);
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      await StorageService.resetAll();

      final newUsername = data['username'] as String? ?? state.username;
      final quarantine = data['isQuarantineEnabled'] == true ? UpdateSetMode.quarantine : UpdateSetMode.none;
      final mcdonalds = data['isMcdonaldsEnabled'] as bool? ?? false;

      await StorageService.setUsername(newUsername);
      await StorageService.setUpdateSetMode(quarantine);
      await StorageService.setMcdonaldsEnabled(mcdonalds);

      final stickersJson = data['stickers'] as List<dynamic>? ?? [];
      final List<Sticker> importedStickers = [];
      for (final sJson in stickersJson) {
        final rawMap = Map<String, dynamic>.from(sJson as Map);
        if (rawMap['id'] == 'FWC0' || rawMap['id'] == 'FWC00') {
          rawMap['id'] = '00';
        }
        final sticker = Sticker.fromJson(rawMap);
        await StorageService.saveSticker(sticker);
        importedStickers.add(sticker);
      }

      final teamsJson = data['teams'] as List<dynamic>? ?? [];
      final List<Team> importedTeams = [];
      for (final tJson in teamsJson) {
        final team = Team.fromJson(Map<String, dynamic>.from(tJson as Map));
        await StorageService.saveTeam(team);
        importedTeams.add(team);
      }

      final finalStickers = importedStickers.isNotEmpty ? importedStickers : StorageService.getStickers();
      final finalTeams = importedTeams.isNotEmpty ? importedTeams : StorageService.getTeams();

      final txsJson = data['transactions'] as List<dynamic>? ?? [];
      final List<ExpenseMovement> importedTxs = [];
      for (final txJson in txsJson) {
        final tx = ExpenseMovement.fromJson(Map<String, dynamic>.from(txJson as Map));
        await StorageService.saveTransaction(tx);
        importedTxs.add(tx);
      }

      final swapsJson = data['swapTransactions'] as List<dynamic>? ?? [];
      final List<SwapTransaction> importedSwaps = [];
      for (final swapJson in swapsJson) {
        final swap = SwapTransaction.fromJson(Map<String, dynamic>.from(swapJson as Map));
        await StorageService.saveSwapTransaction(swap);
        importedSwaps.add(swap);
      }

      state = AlbumState(
        teams: finalTeams,
        stickers: finalStickers,
        updateSetMode: quarantine,
        isMcdonaldsEnabled: mcdonalds,
        isCodesViewEnabled: false,
        transactions: importedTxs..sort((a, b) => b.date.compareTo(a.date)),
        username: newUsername,
        swapTransactions: importedSwaps..sort((a, b) => b.date.compareTo(a.date)),
      );
    } else {
      final countMap = ExportService.parseImportAlbumText(
        text: text,
        allStickers: state.stickers,
        teams: state.teams,
      );

      await StorageService.resetAll();
      
      final updatedStickers = StorageService.getStickers().map((s) {
        final newCount = countMap[s.id] ?? 0;
        final updated = s.copyWith(
          count: newCount,
          goldCount: 0,
          isNotPastedYet: false,
          isNotToExchange: false,
          isPastedPrematurely: false,
        );
        StorageService.saveSticker(updated);
        return updated;
      }).toList();

      state = AlbumState(
        teams: StorageService.getTeams(),
        stickers: updatedStickers,
        updateSetMode: UpdateSetMode.none,
        isMcdonaldsEnabled: false,
        isCodesViewEnabled: false,
        transactions: [],
        username: state.username,
        swapTransactions: [],
      );
    }
  }

  void addSwapTransaction(SwapTransaction tx) {
    StorageService.saveSwapTransaction(tx);
    final updatedList = [...state.swapTransactions, tx];
    updatedList.sort((a, b) => b.date.compareTo(a.date));
    state = state.copyWith(swapTransactions: updatedList);
  }

  void updateSwapTransaction(SwapTransaction tx) {
    StorageService.saveSwapTransaction(tx);
    final updatedList = state.swapTransactions.map((t) => t.id == tx.id ? tx : t).toList();
    updatedList.sort((a, b) => b.date.compareTo(a.date));
    state = state.copyWith(swapTransactions: updatedList);
  }

  void deleteSwapTransaction(String txId) {
    StorageService.deleteSwapTransaction(txId);
    final updatedList = state.swapTransactions.where((t) => t.id != txId).toList();
    state = state.copyWith(swapTransactions: updatedList);
  }

  
  void toggleGlobalUpdateSetObtained(bool obtained) {
    state = state.copyWith(
      stickers: state.stickers.map((s) {
        if (!s.isCalledUp) {
          int newCount = s.count;
          bool newIsPastedPrematurely = s.isPastedPrematurely;
          bool newIsNotPastedYet = s.isNotPastedYet;

          // Si estamos marcando como obtenido (y antes no lo estaba) en cuarentena avanzada:
          // Simulamos el "despegar y desechar" la copia original que estaba en el álbum.
          if (obtained && !s.hasUpdateSetCopy && state.updateSetMode == UpdateSetMode.quarantine) {
            if (s.count >= 2) {
              newCount = s.count - 1;
            } else if (s.count == 1 && s.isPastedPrematurely) {
              newCount = 0;
              newIsPastedPrematurely = false;
              newIsNotPastedYet = false;
            }
          }

          final updated = s.copyWith(
            hasUpdateSetCopy: obtained,
            count: newCount,
            isPastedPrematurely: newIsPastedPrematurely,
            isNotPastedYet: newIsNotPastedYet,
          );
          StorageService.saveSticker(updated);
          return updated;
        }
        return s;
      }).toList(),
    );
  }

  void executeSwap({
    required List<String> givenIds,
    required List<String> receivedIds,
  }) {
    final updatedStickers = state.stickers.map((s) {
      var updated = s;
      
      final int giveTimes = givenIds.where((id) => id == s.id).length;
      final int receiveTimes = receivedIds.where((id) => id == s.id).length;

      if (giveTimes > 0 || receiveTimes > 0) {
        int newCount = s.count;
        int newGoldCount = s.goldCount;
        bool newIsNotPastedYet = s.isNotPastedYet;

        for (int i = 0; i < giveTimes; i++) {
          final bool isMcdonalds13 = state.isMcdonaldsEnabled && s.number == 13 && s.teamId != 'FWC';
          if (isMcdonalds13) {
            final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(s.teamId);
            if (isMcdTarget) {
              // We want to keep 1 of each if possible.
              if (newCount > 1) {
                newCount--;
              } else if (newGoldCount > 1) {
                newGoldCount--;
              } else if (newCount > 0) {
                newCount--;
              } else if (newGoldCount > 0) {
                newGoldCount--;
              }
            } else {
              // Non-target teams: doradas are extra, subtract them first
              if (newGoldCount > 0) {
                newGoldCount--;
              } else if (newCount > 0) {
                newCount--;
              }
            }
          } else {
            if (newCount > 0) {
              newCount--;
            } else if (newGoldCount > 0) {
              newGoldCount--;
            }
          }
        }

        final team = state.teams.firstWhere((t) => t.id == s.teamId, orElse: () => Team(id: '', name: '', flagEmoji: '', group: '', isConfirmed: true));
        final bool applyQuarantine = state.updateSetMode == UpdateSetMode.quarantine && team.isConfirmed && !s.isCalledUp;

        for (int i = 0; i < receiveTimes; i++) {
          newCount++;
          if (newCount == 1) {
            newIsNotPastedYet = applyQuarantine;
          } else if (newCount == 2 && s.isPastedPrematurely) {
            newIsNotPastedYet = false;
          }
        }

        if (newCount == 0 && newGoldCount == 0) {
          newIsNotPastedYet = false;
        }

        updated = s.copyWith(
          count: newCount,
          goldCount: newGoldCount,
          isNotPastedYet: newIsNotPastedYet,
          isPastedPrematurely: newCount >= 2 ? false : s.isPastedPrematurely,
        );
        StorageService.saveSticker(updated);
      }
      return updated;
    }).toList();

    state = state.copyWith(stickers: updatedStickers);
  }

  void revertSwap({
    required List<String> givenIds,
    required List<String> receivedIds,
  }) {
    final updatedStickers = state.stickers.map((s) {
      var updated = s;
      
      final int giveTimes = givenIds.where((id) => id == s.id).length;
      final int receiveTimes = receivedIds.where((id) => id == s.id).length;

      if (giveTimes > 0 || receiveTimes > 0) {
        int newCount = s.count;
        int newGoldCount = s.goldCount;
        bool newIsNotPastedYet = s.isNotPastedYet;

        // Revert giving: add back the stickers we gave
        for (int i = 0; i < giveTimes; i++) {
          newCount++;
        }

        // Revert receiving: subtract the stickers we received
        for (int i = 0; i < receiveTimes; i++) {
          final bool isMcdonalds13 = state.isMcdonaldsEnabled && s.number == 13 && s.teamId != 'FWC';
          if (isMcdonalds13) {
            final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(s.teamId);
            if (isMcdTarget) {
              if (newCount > 1) {
                newCount--;
              } else if (newGoldCount > 1) {
                newGoldCount--;
              } else if (newCount > 0) {
                newCount--;
              } else if (newGoldCount > 0) {
                newGoldCount--;
              }
            } else {
              if (newGoldCount > 0) {
                newGoldCount--;
              } else if (newCount > 0) {
                newCount--;
              }
            }
          } else {
            if (newCount > 0) {
              newCount--;
            } else if (newGoldCount > 0) {
              newGoldCount--;
            }
          }
        }

        // If we no longer have any copies of the sticker, reset isNotPastedYet
        if (newCount == 0 && newGoldCount == 0) {
          newIsNotPastedYet = false;
        }

        updated = s.copyWith(
          count: newCount,
          goldCount: newGoldCount,
          isNotPastedYet: newIsNotPastedYet,
        );
        StorageService.saveSticker(updated);
      }
      return updated;
    }).toList();

    state = state.copyWith(stickers: updatedStickers);
  }

  // markReceivedStickerAsPasted removed as it is now automatically handled
}

// Global Provider for state

final albumProvider = NotifierProvider<AlbumNotifier, AlbumState>(AlbumNotifier.new);

final totalStickersCountProvider = Provider<int>((ref) {
  final state = ref.watch(albumProvider);
  return state.stickers.length;
});

final pastedStickersCountProvider = Provider<int>((ref) {
  final state = ref.watch(albumProvider);
  int count = 0;
  for (var s in state.stickers) {
    final team = state.teams.firstWhere((t) => t.id == s.teamId, orElse: () => Team(id:'', name:'', group:'', isConfirmed: true, flagEmoji:''));
    if (s.pastedCountWithContext(isTeamConfirmed: team.isConfirmed, updateSetMode: state.updateSetMode, isMcdonaldsEnabled: state.isMcdonaldsEnabled) > 0) {
      count++;
    }
  }
  return count;
});

final obtainedStickersCountProvider = Provider<int>((ref) {
  final state = ref.watch(albumProvider);
  int count = 0;
  for (var s in state.stickers) {
    final team = state.teams.firstWhere((t) => t.id == s.teamId, orElse: () => Team(id:'', name:'', group:'', isConfirmed: true, flagEmoji:''));
    if (s.missingCountWithContext(isTeamConfirmed: team.isConfirmed, updateSetMode: state.updateSetMode, isMcdonaldsEnabled: state.isMcdonaldsEnabled) == 0) {
      count++;
    }
  }
  return count;
});

final missingStickersCountProvider = Provider<int>((ref) {
  final state = ref.watch(albumProvider);
  int count = 0;
  for (var s in state.stickers) {
    final team = state.teams.firstWhere((t) => t.id == s.teamId, orElse: () => Team(id:'', name:'', group:'', isConfirmed: true, flagEmoji:''));
    if (s.missingCountWithContext(isTeamConfirmed: team.isConfirmed, updateSetMode: state.updateSetMode, isMcdonaldsEnabled: state.isMcdonaldsEnabled) > 0) {
      count++;
    }
  }
  return count;
});

final duplicateStickersCountProvider = Provider<int>((ref) {
  final state = ref.watch(albumProvider);
  int duplicates = 0;
  for (var s in state.stickers) {
    if (s.count > 1) {
       duplicates += s.count - 1;
    }
  }
  return duplicates;
});

final quarantineStickersCountProvider = Provider<int>((ref) {
  final state = ref.watch(albumProvider);
  return state.stickers.where((s) => s.isPastedPrematurely).length;
});

final selectedTeamFocusProvider = StateProvider<String?>((ref) => null);

class ExpenseStats {
  final double grossExpense;
  final double revenue;
  final double netExpense;
  final double albumProgressPercent;
  final int packsBought;
  final int stickersBought;
  final int stickersUnique;
  final double efficiencyPercent;
  final double costPerSticker;
  final double costPerNewSticker;
  final double costPerPack;

  ExpenseStats({
    required this.grossExpense,
    required this.revenue,
    required this.netExpense,
    required this.albumProgressPercent,
    required this.packsBought,
    required this.stickersBought,
    required this.stickersUnique,
    required this.efficiencyPercent,
    required this.costPerSticker,
    required this.costPerNewSticker,
    required this.costPerPack,
  });
}

final expenseStatsProvider = Provider<ExpenseStats>((ref) {
  final state = ref.watch(albumProvider);
  double grossExpense = 0;
  double revenue = 0;
  int packsBought = 0;
  int stickersBought = 0;

  for (var tx in state.transactions) {
    if (tx.type == MovementType.compraSobres || tx.type == MovementType.compraLaminas) {
      grossExpense += tx.totalAmount;
      packsBought += tx.type == MovementType.compraSobres ? tx.quantity : 0;
      stickersBought += tx.type == MovementType.compraSobres ? tx.quantity * tx.stickersPerPack : tx.quantity;
    } else if (tx.type == MovementType.ventaLaminas) {
      revenue += tx.totalAmount;
    }
  }

  final obtainedStickers = state.stickers.where((s) => s.count > 0 || s.goldCount > 0 || (!s.isCalledUp && s.hasUpdateSetCopy)).length;
  final totalStickers = state.stickers.length;
  
  final netExpense = grossExpense - revenue;
  final albumProgressPercent = totalStickers > 0 ? (obtainedStickers / totalStickers) * 100 : 0.0;
  final stickersUnique = obtainedStickers;
  final efficiencyPercent = stickersBought > 0 ? (stickersUnique / stickersBought) * 100 : 0.0;
  final costPerSticker = stickersBought > 0 ? grossExpense / stickersBought : 0.0;
  final costPerNewSticker = stickersUnique > 0 ? netExpense / stickersUnique : 0.0;
  final costPerPack = packsBought > 0 ? grossExpense / packsBought : 0.0;

  return ExpenseStats(
    grossExpense: grossExpense,
    revenue: revenue,
    netExpense: netExpense,
    albumProgressPercent: albumProgressPercent,
    packsBought: packsBought,
    stickersBought: stickersBought,
    stickersUnique: stickersUnique,
    efficiencyPercent: efficiencyPercent,
    costPerSticker: costPerSticker,
    costPerNewSticker: costPerNewSticker,
    costPerPack: costPerPack,
  );
});
