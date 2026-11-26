import '../services/update_set_data.dart';

class Sticker {
  final String id;          // Ej: "MEX05"
  final String teamId;      // Referencia al equipo
  final int number;         // 0 al 20
  final String playerName;  // Útil para identificar a los no convocados
  final int count;          // Cantidad en posesión (Default: 0)
  final int goldCount;      // Cantidad de versión dorada en posesión (Default: 0, para lámina 13)
  final bool isCalledUp;    // Default: true. False para los que no van al mundial.
  final bool isPastedPrematurely; // Default: false. True si se pegó en cuarentena con count == 1.
  final bool isNotPastedYet; // Default: false. True si se tiene pero no se pegó.
  final bool isExchangeableWhenNotPasted; // Default: false. True si además de no pegarla, se agrega a intercambiables.
  final bool isNotToExchange; // Default: false. True si se tiene pero no se quiere intercambiar.
  final bool isGoldNotPastedYet;
  final bool isGoldExchangeableWhenNotPasted;
  final bool isGoldNotToExchange;
  final bool hasUpdateSetCopy; // Default: false. True si ya se tiene la actualización de Panini pegada.
  final bool wantsExtraCopy; // Default: false. True si se quiere conseguir una copia extra.

  static const Set<String> mcdonaldsTargetTeams = {
    'ESP', 'ARG'
  };

  static bool isMcdonaldsTargetTeam(String teamId) {
    return mcdonaldsTargetTeams.contains(teamId);
  }

  Sticker({
    required this.id,
    required this.teamId,
    required this.number,
    required this.playerName,
    required this.count,
    this.goldCount = 0,
    this.isCalledUp = true,
    this.isPastedPrematurely = false,
    this.isNotPastedYet = false,
    this.isExchangeableWhenNotPasted = false,
    this.isNotToExchange = false,
    this.isGoldNotPastedYet = false,
    this.isGoldExchangeableWhenNotPasted = false,
    this.isGoldNotToExchange = false,
    this.hasUpdateSetCopy = false,
    this.wantsExtraCopy = false,
  });

  Sticker copyWith({
    String? id,
    String? teamId,
    int? number,
    String? playerName,
    int? count,
    int? goldCount,
    bool? isCalledUp,
    bool? isPastedPrematurely,
    bool? isNotPastedYet,
    bool? isExchangeableWhenNotPasted,
    bool? isNotToExchange,
    bool? isGoldNotPastedYet,
    bool? isGoldExchangeableWhenNotPasted,
    bool? isGoldNotToExchange,
    bool? hasUpdateSetCopy,
    bool? wantsExtraCopy,
  }) {
    return Sticker(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      number: number ?? this.number,
      playerName: playerName ?? this.playerName,
      count: count ?? this.count,
      goldCount: goldCount ?? this.goldCount,
      isCalledUp: isCalledUp ?? this.isCalledUp,
      isPastedPrematurely: isPastedPrematurely ?? this.isPastedPrematurely,
      isNotPastedYet: isNotPastedYet ?? this.isNotPastedYet,
      isExchangeableWhenNotPasted: isExchangeableWhenNotPasted ?? this.isExchangeableWhenNotPasted,
      isNotToExchange: isNotToExchange ?? this.isNotToExchange,
      isGoldNotPastedYet: isGoldNotPastedYet ?? this.isGoldNotPastedYet,
      isGoldExchangeableWhenNotPasted: isGoldExchangeableWhenNotPasted ?? this.isGoldExchangeableWhenNotPasted,
      isGoldNotToExchange: isGoldNotToExchange ?? this.isGoldNotToExchange,
      hasUpdateSetCopy: hasUpdateSetCopy ?? this.hasUpdateSetCopy,
      wantsExtraCopy: wantsExtraCopy ?? this.wantsExtraCopy,
    );
  }

  // Legacy fallback
  bool get isMissing => count == 0;

  bool isObtainedWithContext({required bool isMcdonaldsEnabled}) {
    return count >= 1 || goldCount >= 1 || (!isCalledUp && hasUpdateSetCopy);
  }

  bool get foldToCalledUp => false;

  // Context-aware logic:
  String effectivePlayerName(UpdateSetMode updateSetMode) {
    if (updateSetMode == UpdateSetMode.exclusion) {
      final replacement = UpdateSetData.getReplacementName(id);
      if (replacement != null) {
        return replacement;
      }
    }
    return playerName;
  }

  bool isPastedWithContext(bool isTeamConfirmed, [UpdateSetMode updateSetMode = UpdateSetMode.none]) {
    if (updateSetMode == UpdateSetMode.exclusion && !isCalledUp && isTeamConfirmed) {
      return hasUpdateSetCopy;
    }
    return count >= 1 && !isNotPastedYet;
  }

  bool isReadyToPasteWithContext(bool isTeamConfirmed, [UpdateSetMode updateSetMode = UpdateSetMode.none]) {
    if (isNotPastedYet) return false;
    if (updateSetMode == UpdateSetMode.none) return count >= 1;
    if (!isTeamConfirmed) return count >= 1;
    if (!isCalledUp) {
      if (updateSetMode == UpdateSetMode.exclusion) return false;
      if (updateSetMode == UpdateSetMode.quarantineSimple) return count >= 1;
      if (updateSetMode == UpdateSetMode.quarantine) return count >= 2;
    }
    return count >= 1;
  }

  bool isInQuarantineWithContext(bool isTeamConfirmed, [UpdateSetMode updateSetMode = UpdateSetMode.none]) {
    if (updateSetMode == UpdateSetMode.none) return false;
    if (!isTeamConfirmed) return false;
    if (updateSetMode == UpdateSetMode.exclusion) return false;
    return !isCalledUp && count == 1;
  }

  bool hasDuplicatesWithContext(bool isTeamConfirmed, [UpdateSetMode updateSetMode = UpdateSetMode.none]) {
    if (updateSetMode == UpdateSetMode.none) return count >= 2;
    if (!isTeamConfirmed) return count >= 2;
    if (!isCalledUp) {
      if (updateSetMode == UpdateSetMode.exclusion) return count >= 1;
      if (updateSetMode == UpdateSetMode.quarantineSimple) return count >= 2;
      if (updateSetMode == UpdateSetMode.quarantine) return count >= 3;
    }
    return count >= 2;
  }

  // Context-aware helpers for precise stats under all rules:
  int pastedCountWithContext({
    required bool isTeamConfirmed,
    required UpdateSetMode updateSetMode,
    required bool isMcdonaldsEnabled,
  }) {
    final bool isMcdonalds13 = isMcdonaldsEnabled && number == 13 && teamId != 'FWC';
    if (isMcdonalds13) {
      final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(teamId);
      final bool canPaste;
      if (isMcdTarget) {
        if (isGoldNotPastedYet) return 0;
        canPaste = goldCount >= 1;
      } else {
        if (isNotPastedYet) return 0;
        canPaste = count >= 1;
      }
      return canPaste ? 1 : 0;
    }
    
    if (updateSetMode == UpdateSetMode.exclusion && !isCalledUp && isTeamConfirmed) {
      return hasUpdateSetCopy ? 1 : 0;
    }

    if (!isCalledUp && isTeamConfirmed && hasUpdateSetCopy) {
      // Si ya tenemos el set de actualización, la lámina está pegada físicamente en el álbum (con la versión nueva).
      return 1;
    }

    int pasted = 0;
    if (count >= 1 && !isNotPastedYet) {
      if (!isCalledUp && isTeamConfirmed) {
        if (updateSetMode == UpdateSetMode.quarantine) {
          if (count >= 2) {
            pasted++;
          } else if (count == 1 && isPastedPrematurely) {
            pasted++;
          }
        } else if (updateSetMode == UpdateSetMode.quarantineSimple) {
          // En cuarentena simple no se debe pegar la original. 
          // Si hasUpdateSetCopy es false, no hay ninguna pegada.
          pasted = 0;
        } else {
          pasted++;
        }
      } else {
        pasted++;
      }
    }
    return pasted;
  }

  int missingCountWithContext({
    required bool isTeamConfirmed,
    required UpdateSetMode updateSetMode,
    required bool isMcdonaldsEnabled,
  }) {
    if (isNotPastedYet && isExchangeableWhenNotPasted) return 1;
    final bool isMcdonalds13 = isMcdonaldsEnabled && number == 13 && teamId != 'FWC';
    if (isMcdonalds13) {
      final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(teamId);
      if (isMcdTarget) {
        int missing = 0;
        if (goldCount == 0) missing++;
        if (wantsExtraCopy) missing++;
        return missing;
      } else {
        int missing = (count == 0) ? 1 : 0;
        if (wantsExtraCopy) missing++;
        return missing;
      }
    }
    
    if (updateSetMode == UpdateSetMode.exclusion && !isCalledUp && isTeamConfirmed) {
      return hasUpdateSetCopy ? 0 : 1; // Needs the update set copy to not be missing
    }
    
    if (updateSetMode == UpdateSetMode.quarantine && !isCalledUp && isTeamConfirmed) {
      if (hasUpdateSetCopy) {
        int target = wantsExtraCopy ? 2 : 1;
        return count < target ? (target - count) : 0;
      }
      if (count == 1) return wantsExtraCopy ? 2 : 1; // Needs second copy or third
      if (count == 0) return wantsExtraCopy ? 3 : 2;
    }
    
    int target = wantsExtraCopy ? 2 : 1;
    return count < target ? (target - count) : 0;
  }

  int missingCountForExchangeWithContext({
    required bool isTeamConfirmed,
    required UpdateSetMode updateSetMode,
    required bool isMcdonaldsEnabled,
  }) {
    if (updateSetMode == UpdateSetMode.exclusion && !isCalledUp && isTeamConfirmed) {
      return 0; // We don't ask for excluded players in exchanges!
    }
    
    final bool isMcdonalds13 = isMcdonaldsEnabled && number == 13 && teamId != 'FWC';
    if (isMcdonalds13) {
      final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(teamId);
      if (isMcdTarget) {
        return count == 0 ? 1 : 0;
      }
    }

    return missingCountWithContext(
      isTeamConfirmed: isTeamConfirmed,
      updateSetMode: updateSetMode,
      isMcdonaldsEnabled: isMcdonaldsEnabled,
    );
  }

  int duplicateCountWithContext({
    required bool isTeamConfirmed,
    required UpdateSetMode updateSetMode,
    required bool isMcdonaldsEnabled,
  }) {
    final bool isMcdonalds13 = isMcdonaldsEnabled && number == 13 && teamId != 'FWC';
    if (isMcdonalds13) {
      final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(teamId);
      if (isMcdTarget) {
        int dups = 0;
        if (count > 0) dups += count;
        if (goldCount > 1) dups += (goldCount - 1);
        if (isGoldNotPastedYet && isGoldExchangeableWhenNotPasted && goldCount > 0) dups += 1;
        return dups;
      } else {
        final int p = pastedCountWithContext(
          isTeamConfirmed: isTeamConfirmed,
          updateSetMode: updateSetMode,
          isMcdonaldsEnabled: isMcdonaldsEnabled,
        );
        int dups = (count + goldCount) - p;
        if (isNotPastedYet && !isExchangeableWhenNotPasted) {
          if (dups > 0) dups -= 1;
        }
        if (isGoldNotPastedYet && !isGoldExchangeableWhenNotPasted) {
          if (dups > 0) dups -= 1;
        }
        return dups;
      }
    }
    
    int duplicates = 0;
    if (!isCalledUp && isTeamConfirmed) {
      if (updateSetMode == UpdateSetMode.exclusion) {
        duplicates += count;
      } else if (updateSetMode == UpdateSetMode.quarantine) {
        if (hasUpdateSetCopy) {
          duplicates += (count > 1 ? count - 1 : 0);
        } else {
          duplicates += (count > 2 ? count - 2 : 0);
        }
      } else if (updateSetMode == UpdateSetMode.quarantineSimple) {
        duplicates += (count > 1 ? count - 1 : 0);
      } else {
        duplicates += (count > 1 ? count - 1 : 0);
      }
    } else {
      duplicates += (count > 1 ? count - 1 : 0);
    }
    
    if (isNotPastedYet && isExchangeableWhenNotPasted && count > 0) {
      duplicates += 1;
    }
    return duplicates;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'teamId': teamId,
    'number': number,
    'playerName': playerName,
    'count': count,
    'goldCount': goldCount,
    'isCalledUp': isCalledUp,
    'isPastedPrematurely': isPastedPrematurely,
    'isNotPastedYet': isNotPastedYet,
    'isExchangeableWhenNotPasted': isExchangeableWhenNotPasted,
    'isNotToExchange': isNotToExchange,
    'isGoldNotPastedYet': isGoldNotPastedYet,
    'isGoldExchangeableWhenNotPasted': isGoldExchangeableWhenNotPasted,
    'isGoldNotToExchange': isGoldNotToExchange,
    'hasUpdateSetCopy': hasUpdateSetCopy,
    'wantsExtraCopy': wantsExtraCopy,
  };

  factory Sticker.fromJson(Map<String, dynamic> json) => Sticker(
    id: json['id'] as String,
    teamId: json['teamId'] as String,
    number: json['number'] as int,
    playerName: json['playerName'] as String,
    count: json['count'] as int,
    goldCount: json['goldCount'] as int? ?? 0,
    isCalledUp: json['isCalledUp'] as bool? ?? true,
    isPastedPrematurely: json['isPastedPrematurely'] as bool? ?? false,
    isNotPastedYet: json['isNotPastedYet'] as bool? ?? false,
    isExchangeableWhenNotPasted: json['isExchangeableWhenNotPasted'] as bool? ?? false,
    isNotToExchange: json['isNotToExchange'] as bool? ?? false,
    isGoldNotPastedYet: json['isGoldNotPastedYet'] as bool? ?? false,
    isGoldExchangeableWhenNotPasted: json['isGoldExchangeableWhenNotPasted'] as bool? ?? false,
    isGoldNotToExchange: json['isGoldNotToExchange'] as bool? ?? false,
    hasUpdateSetCopy: json['hasUpdateSetCopy'] as bool? ?? false,
    wantsExtraCopy: json['wantsExtraCopy'] as bool? ?? false,
  );
  
  int get blockedForExchangeCount {
     int blocked = 0;
     if (isNotToExchange) blocked++;
     if (isGoldNotToExchange) blocked++;
     return blocked;
  }
}
