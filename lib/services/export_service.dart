import '../services/update_set_data.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../models/team.dart';
import '../models/sticker.dart';
import '../models/transaction.dart';
import '../models/swap_transaction.dart';

class ExportService {
  static String generateFiguritasAppQrText({
    required List<Team> teams,
    required List<Sticker> stickers,
    UpdateSetMode updateSetMode = UpdateSetMode.none,
    bool isMcdonaldsEnabled = false,
  }) {
    // 1. Map of 48 countries EXACTLY as the array says:
    const List<String> countryOrder = [
      "MEX", "RSA", "KOR", "CZE", "CAN", "BIH", "QAT", "SUI", 
      "BRA", "MAR", "HAI", "SCO", "USA", "PAR", "AUS", "TUR", 
      "GER", "CUW", "CIV", "ECU", "NED", "JPN", "SWE", "TUN", 
      "BEL", "EGY", "IRN", "NZL", "ESP", "CPV", "KSA", "URU", 
      "FRA", "SEN", "IRQ", "NOR", "ARG", "ALG", "AUT", "JOR", 
      "POR", "COD", "UZB", "COL", "ENG", "CRO", "GHA", "PAN"
    ];

    // Initialize the two arrays of 125 bytes
    final inventoryBytes = Uint8List(125);
    inventoryBytes.fillRange(0, 125, 255); // Fill with 1s

    final duplicatesBytes = Uint8List(125);
    duplicatesBytes.fillRange(0, 125, 0); // Fill with 0s

    // Iterate through all stickers to fill bits
    for (final sticker in stickers) {
      int index = -1;
      
      if (sticker.teamId == 'FWC') {
        index = sticker.number;
      } else if (sticker.teamId == 'CC') {
        index = 979 + sticker.number;
      } else {
        final pos = countryOrder.indexOf(sticker.teamId);
        if (pos != -1) {
          index = ((pos + 1) * 20) + (sticker.number - 1);
        }
      }

      if (index == -1) continue;

      // Determine ownership
      final team = teams.firstWhere((t) => t.id == sticker.teamId, orElse: () => Team(id: '', name: '', flagEmoji: '', group: '', isConfirmed: false));
      final bool isTeamConfirmed = team.isConfirmed;

      final bool hasSticker = sticker.missingCountForExchangeWithContext(
        isTeamConfirmed: isTeamConfirmed,
        updateSetMode: updateSetMode,
        isMcdonaldsEnabled: isMcdonaldsEnabled,
      ) == 0;
      
      if (hasSticker) {
        // bit to 0
        final byteIndex = index ~/ 8;
        final bitPosition = index % 8;
        inventoryBytes[byteIndex] &= ~(1 << bitPosition);
      }

      // Calculate duplicates
      int dupCount = sticker.duplicateCountWithContext(
        updateSetMode: updateSetMode,
        isTeamConfirmed: isTeamConfirmed,
        isMcdonaldsEnabled: isMcdonaldsEnabled,
      );

      if (dupCount > 0) {
        int blocked = sticker.blockedForExchangeCount;
        if (blocked > 0) {
          dupCount = dupCount > blocked ? dupCount - blocked : 0;
        }
      }

      if (dupCount > 0) {
        // bit to 1
        final byteIndex = index ~/ 8;
        final bitPosition = index % 8;
        duplicatesBytes[byteIndex] |= (1 << bitPosition);
      }
    }

    // Compress using GZIP and strip MTIME
    final invGzip = gzip.encode(inventoryBytes);
    final dupGzip = gzip.encode(duplicatesBytes);

    final invGzipBytes = Uint8List.fromList(invGzip);
    final dupGzipBytes = Uint8List.fromList(dupGzip);

    // Overwrite MTIME bytes (4, 5, 6, 7)
    if (invGzipBytes.length >= 8) {
      invGzipBytes[4] = 0;
      invGzipBytes[5] = 0;
      invGzipBytes[6] = 0;
      invGzipBytes[7] = 0;
    }
    
    if (dupGzipBytes.length >= 8) {
      dupGzipBytes[4] = 0;
      dupGzipBytes[5] = 0;
      dupGzipBytes[6] = 0;
      dupGzipBytes[7] = 0;
    }

    final invBase64 = base64Encode(invGzipBytes);
    final dupBase64 = base64Encode(dupGzipBytes);

    return '⋋~$invBase64;$dupBase64';
  }

  static SwapTransaction? parseFiguritasAppTransactionQr({
    required String qrText,
    required List<Sticker> allStickers,
    required String collectorName,
  }) {
    if (!qrText.startsWith(';⋋~')) {
      return null;
    }

    final parts = qrText.split(';');
    if (parts.length < 3) return null;

    final recibirBase64 = parts[1].replaceFirst('⋋~', '');
    final entregarBase64 = parts[2];

    try {
      final recibirGzip = base64Decode(recibirBase64);
      final entregarGzip = base64Decode(entregarBase64);

      final recibirBytes = gzip.decode(recibirGzip);
      final entregarBytes = gzip.decode(entregarGzip);

      if (recibirBytes.length < 120 || entregarBytes.length < 120) {
        return null;
      }

      final List<String> receivedStickers = [];
      final List<String> givenStickers = [];

      const List<String> countryOrder = [
        "MEX", "RSA", "KOR", "CZE", "CAN", "BIH", "QAT", "SUI", 
        "BRA", "MAR", "HAI", "SCO", "USA", "PAR", "AUS", "TUR", 
        "GER", "CUW", "CIV", "ECU", "NED", "JPN", "SWE", "TUN", 
        "BEL", "EGY", "IRN", "NZL", "ESP", "CPV", "KSA", "URU", 
        "FRA", "SEN", "IRQ", "NOR", "ARG", "ALG", "AUT", "JOR", 
        "POR", "COD", "UZB", "COL", "ENG", "CRO", "GHA", "PAN"
      ];

      for (final sticker in allStickers) {
        int index = -1;
        if (sticker.teamId == 'FWC') {
          index = sticker.number;
        } else if (sticker.teamId == 'CC') {
          index = 979 + sticker.number;
        } else {
          final pos = countryOrder.indexOf(sticker.teamId);
          if (pos != -1) {
            index = ((pos + 1) * 20) + (sticker.number - 1);
          }
        }

        if (index == -1) continue;

        final byteIndex = index ~/ 8;
        final bitPosition = index % 8;

        bool receiveBit = false;
        bool giveBit = false;

        if (byteIndex < recibirBytes.length) {
          receiveBit = (recibirBytes[byteIndex] & (1 << bitPosition)) != 0;
        }
        if (byteIndex < entregarBytes.length) {
          giveBit = (entregarBytes[byteIndex] & (1 << bitPosition)) != 0;
        }

        if (receiveBit) {
          receivedStickers.add(sticker.id);
        }
        if (giveBit) {
          givenStickers.add(sticker.id);
        }
      }

      return SwapTransaction(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        collectorName: collectorName,
        date: DateTime.now(),
        // IMPORTANT: Invert the logic because the QR was generated by the other person
        stickersGiven: receivedStickers, // What the other person receives is what we give
        stickersReceived: givenStickers, // What the other person gives is what we receive
        stickersPasted: [],
      );

    } catch (e) {
      return null;
    }
  }

  static String generateFiguritasAppTransactionQr({
    required List<String> receiveIds,
    required List<String> giveIds,
    required List<Sticker> allStickers,
  }) {
    const List<String> countryOrder = [
      "MEX", "RSA", "KOR", "CZE", "CAN", "BIH", "QAT", "SUI", 
      "BRA", "MAR", "HAI", "SCO", "USA", "PAR", "AUS", "TUR", 
      "GER", "CUW", "CIV", "ECU", "NED", "JPN", "SWE", "TUN", 
      "BEL", "EGY", "IRN", "NZL", "ESP", "CPV", "KSA", "URU", 
      "FRA", "SEN", "IRQ", "NOR", "ARG", "ALG", "AUT", "JOR", 
      "POR", "COD", "UZB", "COL", "ENG", "CRO", "GHA", "PAN"
    ];

    final recibirBytes = Uint8List(125);
    recibirBytes.fillRange(0, 125, 0);

    final entregarBytes = Uint8List(125);
    entregarBytes.fillRange(0, 125, 0);

    for (final sticker in allStickers) {
      int index = -1;
      if (sticker.teamId == 'FWC') {
        index = sticker.number;
      } else if (sticker.teamId == 'CC') {
        index = 979 + sticker.number;
      } else {
        final pos = countryOrder.indexOf(sticker.teamId);
        if (pos != -1) {
          index = ((pos + 1) * 20) + (sticker.number - 1);
        }
      }

      if (index == -1) continue;

      final byteIndex = index ~/ 8;
      final bitPosition = index % 8;

      if (receiveIds.contains(sticker.id)) {
        recibirBytes[byteIndex] |= (1 << bitPosition);
      }
      if (giveIds.contains(sticker.id)) {
        entregarBytes[byteIndex] |= (1 << bitPosition);
      }
    }

    final recibirGzip = gzip.encode(recibirBytes);
    final entregarGzip = gzip.encode(entregarBytes);

    final recibirGzipBytes = Uint8List.fromList(recibirGzip);
    final entregarGzipBytes = Uint8List.fromList(entregarGzip);

    if (recibirGzipBytes.length >= 8) {
      recibirGzipBytes[4] = 0;
      recibirGzipBytes[5] = 0;
      recibirGzipBytes[6] = 0;
      recibirGzipBytes[7] = 0;
    }
    if (entregarGzipBytes.length >= 8) {
      entregarGzipBytes[4] = 0;
      entregarGzipBytes[5] = 0;
      entregarGzipBytes[6] = 0;
      entregarGzipBytes[7] = 0;
    }

    final recibirBase64 = base64Encode(recibirGzipBytes);
    final entregarBase64 = base64Encode(entregarGzipBytes);

    return ';⋋~$recibirBase64;$entregarBase64';
  }

  static Map<String, int>? parseFiguritasAppProfileQr({
    required String qrText,
    required List<Sticker> allStickers,
  }) {
    if (!qrText.startsWith('⋋~') || qrText.startsWith(';⋋~')) {
      return null;
    }

    final text = qrText.replaceFirst('⋋~', '');
    final parts = text.split(';');
    if (parts.length < 2) return null;

    final invBase64 = parts[0];
    final dupBase64 = parts[1];

    try {
      final invGzip = base64Decode(invBase64);
      final dupGzip = base64Decode(dupBase64);

      final invBytes = gzip.decode(invGzip);
      final dupBytes = gzip.decode(dupGzip);

      if (invBytes.length < 120 || dupBytes.length < 120) {
        return null;
      }

      final Map<String, int> countMap = {};

      const List<String> countryOrder = [
        "MEX", "RSA", "KOR", "CZE", "CAN", "BIH", "QAT", "SUI", 
        "BRA", "MAR", "HAI", "SCO", "USA", "PAR", "AUS", "TUR", 
        "GER", "CUW", "CIV", "ECU", "NED", "JPN", "SWE", "TUN", 
        "BEL", "EGY", "IRN", "NZL", "ESP", "CPV", "KSA", "URU", 
        "FRA", "SEN", "IRQ", "NOR", "ARG", "ALG", "AUT", "JOR", 
        "POR", "COD", "UZB", "COL", "ENG", "CRO", "GHA", "PAN"
      ];

      for (final sticker in allStickers) {
        int index = -1;
        if (sticker.teamId == 'FWC') {
          index = sticker.number;
        } else if (sticker.teamId == 'CC') {
          index = 979 + sticker.number;
        } else {
          final pos = countryOrder.indexOf(sticker.teamId);
          if (pos != -1) {
            index = ((pos + 1) * 20) + (sticker.number - 1);
          }
        }

        if (index == -1) continue;

        final byteIndex = index ~/ 8;
        final bitPosition = index % 8;

        bool missingBit = true;
        bool dupBit = false;

        if (byteIndex < invBytes.length) {
          missingBit = (invBytes[byteIndex] & (1 << bitPosition)) != 0;
        }
        if (byteIndex < dupBytes.length) {
          dupBit = (dupBytes[byteIndex] & (1 << bitPosition)) != 0;
        }

        int count = missingBit ? 0 : 1;
        if (dupBit) {
          count = 2; // Represents >0 duplicates
        }

        countMap[sticker.id] = count;
      }

      return countMap;
    } catch (e) {
      return null;
    }
  }

  static String generateSwapText({
    required List<Team> teams,
    required List<Sticker> stickers,
    bool takeCallUpIntoAccount = false,
    UpdateSetMode updateSetMode = UpdateSetMode.none,
    bool isMcdonaldsEnabled = false,
  }) {


    // Helper to check duplicates and missing per sticker
    // We will build a list of duplicate strings and missing strings for each team
    final Map<String, List<String>> teamDuplicates = {};
    final Map<String, List<String>> teamMissing = {};

    int totalDuplicatesCount = 0;
    int totalMissingCount = 0;

    for (final team in teams) {
      final teamStickers = stickers.where((s) => s.teamId == team.id).toList();
      teamStickers.sort((a, b) => a.number.compareTo(b.number));

      final List<String> duplicates = [];
      final List<String> missing = [];

      for (final s in teamStickers) {
        final numStr = s.id == '00' ? '00' : '${s.number}';

        final bool isUncalled = !s.isCalledUp && team.isConfirmed;
        final bool applyQuarantine = updateSetMode == UpdateSetMode.quarantine && isUncalled;
        final bool isMcdonalds13 = isMcdonaldsEnabled && s.number == 13 && s.teamId != 'FWC';

        final int sTotalOwned = s.count + s.goldCount;

        // R (Available for swap duplicates)
        final int rBase = s.duplicateCountWithContext(
          isTeamConfirmed: team.isConfirmed,
          updateSetMode: updateSetMode,
          isMcdonaldsEnabled: isMcdonaldsEnabled,
        );
        int r = rBase;
        int blocked = s.blockedForExchangeCount;
        if (blocked > 0 && r > 0) {
          r = r > blocked ? r - blocked : 0;
        }

        // Asterisk logic for Mode A (standard duplicate asterisk warning)
        bool showAsterisk = false;
        if (!takeCallUpIntoAccount && updateSetMode != UpdateSetMode.none && applyQuarantine && s.count == 2) {
          showAsterisk = true;
        }

        // Duplicates check
        if (r > 0 || showAsterisk) {
          if (isMcdonalds13) {
            final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(s.teamId);
            
            if (isMcdTarget) {
              final int availWhite = s.count > 1 ? s.count - 1 : 0;
              final int availGold = s.goldCount > 1 ? s.goldCount - 1 : 0;
              
              if (availWhite > 0) {
                duplicates.add(availWhite > 1 ? '$numStr(x$availWhite)' : numStr);
                totalDuplicatesCount += availWhite;
              }
              if (availGold > 0) {
                duplicates.add(availGold > 1 ? '$numStr DOR(x$availGold)' : '$numStr DOR');
                totalDuplicatesCount += availGold;
              }
            } else {
              final int kept = sTotalOwned - r;
              final int keptWhite = kept < s.count ? kept : s.count;
              final int keptGold = kept - keptWhite;
              
              final int availWhite = s.count - keptWhite;
              final int availGold = s.goldCount - keptGold;

              if (availWhite > 0) {
                duplicates.add(availWhite > 1 ? '$numStr(x$availWhite)' : numStr);
                totalDuplicatesCount += availWhite;
              }
              if (availGold > 0) {
                duplicates.add(availGold > 1 ? '$numStr DOR(x$availGold)' : '$numStr DOR');
                totalDuplicatesCount += availGold;
              }
            }
          } else {
            if (showAsterisk) {
              duplicates.add('$numStr*');
              totalDuplicatesCount += 1;
            } else {
              duplicates.add(r > 1 ? '$numStr(x$r)' : numStr);
              totalDuplicatesCount += r;
            }
          }
        }

        // Missing check
        final int missingCount = s.missingCountForExchangeWithContext(
          isTeamConfirmed: team.isConfirmed,
          updateSetMode: updateSetMode,
          isMcdonaldsEnabled: isMcdonaldsEnabled,
        );

        if (missingCount > 0) {
          if (isMcdonalds13 && Sticker.isMcdonaldsTargetTeam(s.teamId)) {
            if (s.count == 0) {
              missing.add(numStr);
              totalMissingCount++;
            }
          } else {
            missing.add(numStr);
            totalMissingCount++;
          }
        }
      }

      if (duplicates.isNotEmpty) {
        teamDuplicates[team.id] = duplicates;
      }
      if (missing.isNotEmpty) {
        teamMissing[team.id] = missing;
      }
    }

    final buffer = StringBuffer();

    // Build duplicates section
    buffer.writeln('🔁 INTERCAMBIABLES ($totalDuplicatesCount):');
    if (teamDuplicates.isEmpty) {
      buffer.writeln('(Ninguna)');
    } else {
      for (final team in teams) {
        final list = teamDuplicates[team.id];
        if (list == null || list.isEmpty) continue;

        final prefix = team.id == 'FWC'
            ? '🏆 FWC'
            : '${team.flagEmoji} ${team.id}${team.isConfirmed ? '' : '*'}';
        buffer.writeln('$prefix: ${list.join(", ")}');
      }
    }

    // Build missing section
    buffer.writeln('\n❌ ME FALTAN ($totalMissingCount):');
    if (teamMissing.isEmpty) {
      buffer.writeln('(Ninguna)');
    } else {
      for (final team in teams) {
        final list = teamMissing[team.id];
        if (list == null || list.isEmpty) continue;

        final prefix = team.id == 'FWC'
            ? '🏆 FWC'
            : '${team.flagEmoji} ${team.id}${team.isConfirmed ? '' : '*'}';
        buffer.writeln('$prefix: ${list.join(", ")}');
      }
    }

    return buffer.toString();
  }

  static ParsedExchangeResult compareExchange({
    required String text,
    required List<Sticker> myStickers,
    required List<Team> teams,
    bool takeCallUpIntoAccount = true,
    UpdateSetMode updateSetMode = UpdateSetMode.none,
    bool isMcdonaldsEnabled = false,
  }) {
    final Set<String> otherMissing = {};
    final Set<String> otherDuplicates = {};

    _Section currentSection = _Section.none;

    final teamIds = {for (var t in teams) t.id.toUpperCase(): t.id};
    final teamNames = {for (var t in teams) t.name.toLowerCase(): t.id};

    final lines = text.split('\n');
    for (var line in lines) {
      final trimmedLine = line.trim();
      if (trimmedLine.isEmpty) continue;

      final lowerLine = trimmedLine.toLowerCase();
      if (lowerLine.contains('i need') || lowerLine.contains('me faltan') || lowerLine.contains('faltan') || lowerLine.contains('necesito') || lowerLine.contains('busco')) {
        currentSection = _Section.need;
        continue;
      } else if (lowerLine.contains('swaps') || lowerLine.contains('repetidas') || lowerLine.contains('intercambio') || lowerLine.contains('intercambiables') || lowerLine.contains('ofrezco') || lowerLine.contains('tengo') || lowerLine.contains('doy')) {
        currentSection = _Section.swap;
        continue;
      }

      if (trimmedLine.contains(':')) {
        final parts = trimmedLine.split(':');
        final left = parts[0];
        final right = parts[1];

        // Clean left to extract country codes/names
        final leftClean = left.replaceAll(RegExp(r'[^a-zA-Z0-9áéíóúÁÉÍÓÚñÑ]'), ' ');
        final leftTokens = leftClean.split(RegExp(r'\s+'));
        String? foundTeamId;
        for (var token in leftTokens) {
          final upperToken = token.toUpperCase();
          final lowerToken = token.toLowerCase();
          if (teamIds.containsKey(upperToken)) {
            foundTeamId = teamIds[upperToken];
            break;
          } else if (teamNames.containsKey(lowerToken)) {
            foundTeamId = teamNames[lowerToken];
            break;
          }
        }

        if (foundTeamId != null) {
          final rightParts = right.split(',');
          for (var part in rightParts) {
            final cleanedPart = part.trim().replaceAll(RegExp(r'[^\w*]'), '');
            if (cleanedPart.isEmpty) continue;

            String numStr = '';
            if (cleanedPart.startsWith('00')) {
              numStr = '00';
            } else {
              final match = RegExp(r'^\d+').firstMatch(cleanedPart);
              if (match != null) {
                numStr = match.group(0)!;
              }
            }

            if (numStr.isNotEmpty) {
              final String stickerId;
              if (numStr == '00' || (foundTeamId == 'FWC' && numStr == '0')) {
                stickerId = '00';
              } else {
                stickerId = '$foundTeamId$numStr';
              }

              if (currentSection == _Section.need) {
                otherMissing.add(stickerId);
              } else if (currentSection == _Section.swap) {
                otherDuplicates.add(stickerId);
              }
            }
          }
        }
      }
    }

    return compareExchangeFromMaps(
      otherMissing: otherMissing,
      otherDuplicates: otherDuplicates,
      myStickers: myStickers,
      teams: teams,
      takeCallUpIntoAccount: takeCallUpIntoAccount,
      updateSetMode: updateSetMode,
      isMcdonaldsEnabled: isMcdonaldsEnabled,
    );
  }

  static ParsedExchangeResult compareExchangeFromMaps({
    required Set<String> otherMissing,
    required Set<String> otherDuplicates,
    required List<Sticker> myStickers,
    required List<Team> teams,
    required bool takeCallUpIntoAccount,
    required UpdateSetMode updateSetMode,
    required bool isMcdonaldsEnabled,
  }) {
    final List<Sticker> iCanGive = [];
    final List<Sticker> theyCanGive = [];

    final teamsMap = {for (var t in teams) t.id: t};

    for (final s in myStickers) {
      final team = teamsMap[s.teamId];
      final bool isTeamConfirmed = team?.isConfirmed ?? true;

      final int myDuplicatesBase = s.duplicateCountWithContext(
        isTeamConfirmed: isTeamConfirmed,
        updateSetMode: updateSetMode,
        isMcdonaldsEnabled: isMcdonaldsEnabled,
      );
      int myDuplicates = myDuplicatesBase;
      int blocked = s.blockedForExchangeCount;
      if (blocked > 0 && myDuplicates > 0) {
        myDuplicates = myDuplicates > blocked ? myDuplicates - blocked : 0;
      }

      if (myDuplicates > 0 && otherMissing.contains(s.id)) {
        iCanGive.add(s);
      }

      final int missingCount = s.missingCountForExchangeWithContext(
        isTeamConfirmed: isTeamConfirmed,
        updateSetMode: updateSetMode,
        isMcdonaldsEnabled: isMcdonaldsEnabled,
      );
      final bool isMissing = missingCount > 0;

      if (isMissing && otherDuplicates.contains(s.id)) {
        theyCanGive.add(s);
      }
    }

    return ParsedExchangeResult(iCanGive: iCanGive, theyCanGive: theyCanGive);
  }

  static Map<String, int> parseImportAlbumText({
    required String text,
    required List<Sticker> allStickers,
    required List<Team> teams,
  }) {
    final Set<String> parsedMissing = {};
    final Map<String, int> parsedRepeated = {};

    _Section currentSection = _Section.none;

    final teamIds = {for (var t in teams) t.id.toUpperCase(): t.id};
    final teamNames = {for (var t in teams) t.name.toLowerCase(): t.id};

    final lines = text.split('\n');
    for (var line in lines) {
      final trimmedLine = line.trim();
      if (trimmedLine.isEmpty) continue;

      final lowerLine = trimmedLine.toLowerCase();
      if (lowerLine.contains('i need') || lowerLine.contains('me faltan') || lowerLine.contains('faltan') || lowerLine.contains('necesito') || lowerLine.contains('busco')) {
        currentSection = _Section.need;
        continue;
      } else if (lowerLine.contains('swaps') || lowerLine.contains('repetidas') || lowerLine.contains('intercambio') || lowerLine.contains('intercambiables') || lowerLine.contains('ofrezco') || lowerLine.contains('tengo') || lowerLine.contains('doy')) {
        currentSection = _Section.swap;
        continue;
      }

      if (trimmedLine.contains(':')) {
        final parts = trimmedLine.split(':');
        final left = parts[0];
        final right = parts[1];

        // Clean left to extract country codes/names
        final leftClean = left.replaceAll(RegExp(r'[^a-zA-Z0-9áéíóúÁÉÍÓÚñÑ]'), ' ');
        final leftTokens = leftClean.split(RegExp(r'\s+'));
        String? foundTeamId;
        for (var token in leftTokens) {
          final upperToken = token.toUpperCase();
          final lowerToken = token.toLowerCase();
          if (teamIds.containsKey(upperToken)) {
            foundTeamId = teamIds[upperToken];
            break;
          } else if (teamNames.containsKey(lowerToken)) {
            foundTeamId = teamNames[lowerToken];
            break;
          }
        }

        if (foundTeamId != null) {
          final rightParts = right.split(',');
          for (var part in rightParts) {
            final cleanedPart = part.trim().replaceAll(RegExp(r'[^\w*()]'), '');
            if (cleanedPart.isEmpty) continue;

            String numStr = '';
            int qty = 1;

            // Check for quantity in parentheses like (x2) or (2) or similar
            final parenMatch = RegExp(r'\(.*?(\d+).*?\)').firstMatch(cleanedPart);
            if (parenMatch != null) {
              qty = int.tryParse(parenMatch.group(1)!) ?? 1;
            } else {
              // Check for quantity without parentheses like x2 or x3
              final xMatch = RegExp(r'[xX](\d+)').firstMatch(cleanedPart);
              if (xMatch != null) {
                qty = int.tryParse(xMatch.group(1)!) ?? 1;
              }
            }

            // Extract the sticker number
            final cleanNoQty = cleanedPart.replaceAll(RegExp(r'\(.*?\)|[xX]\d+'), '').trim();
            if (cleanNoQty.startsWith('00')) {
              numStr = '00';
            } else {
              final match = RegExp(r'^\d+').firstMatch(cleanNoQty);
              if (match != null) {
                numStr = match.group(0)!;
              }
            }

            if (numStr.isNotEmpty) {
              final String stickerId = (numStr == '00' || (foundTeamId == 'FWC' && numStr == '0')) ? '00' : '$foundTeamId$numStr';

              if (currentSection == _Section.need) {
                parsedMissing.add(stickerId);
              } else if (currentSection == _Section.swap) {
                parsedRepeated[stickerId] = (parsedRepeated[stickerId] ?? 0) + qty;
              }
            }
          }
        }
      }
    }

    // Now construct the final count map for all stickers
    final Map<String, int> countMap = {};
    for (final sticker in allStickers) {
      int count = 1; // Default: owned
      if (parsedMissing.contains(sticker.id)) {
        count = 0; // In missing list
      }
      
      final repeatedQty = parsedRepeated[sticker.id] ?? 0;
      count += repeatedQty;

      countMap[sticker.id] = count;
    }

    return countMap;
  }

  static String generateFullBackupText({
    required String username,
    required UpdateSetMode updateSetMode,
    required bool isMcdonaldsEnabled,
    required List<Sticker> stickers,
    required List<Team> teams,
    required List<ExpenseMovement> transactions,
    required List<SwapTransaction> swapTransactions,
  }) {
    final buffer = StringBuffer();
    buffer.write('LAMINITAS_BACKUP_V5:');

    // 1. Config
    buffer.write('CONFIG:username=$username,q=${updateSetMode.index},m=${isMcdonaldsEnabled ? 1 : 0};');

    // 2. Confirmed Teams
    final confirmedTeamIds = teams.where((t) => t.isConfirmed).map((t) => t.id).toList();
    buffer.write('CONFIRMED:${confirmedTeamIds.join(",")};');

    // 3. Stickers
    final Map<String, List<String>> stickersByTeam = {};
    for (final s in stickers) {
      if (s.count > 0 ||
          s.goldCount > 0 ||
          !s.isCalledUp ||
          s.isPastedPrematurely ||
          s.isNotPastedYet ||
          s.isNotToExchange ||
          s.isExchangeableWhenNotPasted ||
          s.isGoldNotPastedYet ||
          s.isGoldNotToExchange ||
          s.isGoldExchangeableWhenNotPasted ||
          s.hasUpdateSetCopy ||
          s.wantsExtraCopy) {
        final props = StringBuffer();
        if (s.count != 1) props.write('c${s.count}'); // c1 is implicit
        if (s.goldCount > 0) props.write('g${s.goldCount}');
        if (!s.isCalledUp) props.write('u');
        if (s.isPastedPrematurely) props.write('p');
        if (s.isNotPastedYet) props.write('y');
        if (s.isNotToExchange) props.write('e');
        if (s.isExchangeableWhenNotPasted) props.write('x');
        if (s.isGoldNotPastedYet) props.write('Y');
        if (s.isGoldNotToExchange) props.write('E');
        if (s.isGoldExchangeableWhenNotPasted) props.write('X');
        if (s.hasUpdateSetCopy) props.write('h');
        if (s.wantsExtraCopy) props.write('w');

        if (!stickersByTeam.containsKey(s.teamId)) {
          stickersByTeam[s.teamId] = [];
        }
        final numStr = s.id == '00' ? '00' : '${s.number}';
        stickersByTeam[s.teamId]!.add('$numStr$props'); // No parentheses
      }
    }
    final stickerParts = <String>[];
    for (final entry in stickersByTeam.entries) {
      stickerParts.add('${entry.key}:${entry.value.join(",")}');
    }
    buffer.write('STICKERS:${stickerParts.join("|")};');

    // 4. Transactions
    final txParts = transactions.map((t) {
      final noteEscaped = t.note.replaceAll('|', '/').replaceAll(';', '/').replaceAll(',', ' ');
      final idEscaped = t.id.replaceAll('|', '/').replaceAll(';', '/').replaceAll(',', ' ');
      return '$idEscaped|${t.type.name}|${t.date.toIso8601String()}|${t.quantity}|${t.stickersPerPack}|${t.totalAmount}|$noteEscaped';
    }).toList();
    buffer.write('TRANSACTIONS:${txParts.join(",")};');

    // 5. Swaps
    final swapParts = swapTransactions.map((s) {
      final nameEscaped = s.collectorName.replaceAll('|', '/').replaceAll(';', '/').replaceAll(',', ' ');
      final idEscaped = s.id.replaceAll('|', '/').replaceAll(';', '/').replaceAll(',', ' ');
      final given = s.stickersGiven.join(':');
      final received = s.stickersReceived.join(':');
      final pasted = s.stickersPasted.join(':');
      return '$idEscaped|$nameEscaped|${s.date.toIso8601String()}|$given|$received|$pasted';
    }).toList();
    buffer.write('SWAPS:${swapParts.join(",")}');

    return buffer.toString();
  }
}

enum _Section { none, need, swap }

class ParsedExchangeResult {
  final List<Sticker> iCanGive;
  final List<Sticker> theyCanGive;

  ParsedExchangeResult({required this.iCanGive, required this.theyCanGive});
}

