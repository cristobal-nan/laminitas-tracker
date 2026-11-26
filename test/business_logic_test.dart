import 'package:album_tracker/services/update_set_data.dart';
import 'package:album_tracker/services/export_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:album_tracker/models/sticker.dart';
import 'package:album_tracker/models/team.dart';
import 'dart:convert';

void main() {
  test('Check exactly which stickers differ between Dashboard and ExportScreen', () {
    String backupStr = "LAMINITAS_BACKUP_V3:CONFIG:username=Cristobalito,q=1,m=1;CONFIRMED:FWC,MEX,RSA,KOR,CZE,CAN,BIH,QAT,SUI,BRA,MAR,HAI,SCO,USA,PAR,AUS,TUR,GER,CUW,CIV,ECU,NED,JPN,SWE,TUN,BEL,EGY,IRN,NZL,ESP,CPV,KSA,URU,FRA,SEN,IRQ,NOR,ARG,ALG,AUT,JOR,POR,COD,UZB,COL,ENG,CRO,GHA,PAN;STICKERS:ALG1(c1),ALG2(c2u),ALG4(c1u),ALG7(c1),ALG8(c1u),ALG12(c2),ALG16(u),ALG17(c3),ALG19(c1u),ARG1(c1),ARG4(c1),ARG8(c2),ARG10(c1),ARG11(c1),ARG12(c3e),ARG13(c1g1e),ARG15(c1u),ARG17(c2e),AUS3(u),AUS7(c1),AUS9(u),AUS10(c1),AUS11(c1),AUS12(u),AUS14(c1),AUS15(c1),AUS16(u),AUS17(u),AUS18(u),AUS19(c1),AUT9(c1),AUT15(c1),AUT18(u),BEL4(c1),BEL5(c1),BEL8(c1),BEL9(c1),BEL12(c1),BEL17(c3),BEL19(u),BIH1(c2),BIH4(c2),BIH8(c2),BIH9(c1),BIH10(c1),BIH12(c2),BIH13(c1),BIH14(c1),BIH15(c1),BIH16(c1),BIH17(c1),BRA2(c3),BRA3(u),BRA5(u),BRA6(c3),BRA10(c3),BRA11(c1),BRA12(c2),BRA15(u),BRA16(u),BRA17(c1),BRA19(c1),BRA20(u),CAN1(c1),CAN2(c1),CAN4(c2),CAN5(u),CAN6(c1),CAN8(c1),CAN9(u),CAN11(c1),CAN12(c2),CAN14(c1),CAN15(c3),CAN19(c2),CIV4(c2),CIV7(c1u),CIV14(c1u),CIV16(c2u),COD1(c1),COD6(c2),COD8(c1),COD9(c1),COD13(c1),COD14(c1),COD18(c1),COL1(c2e),COL2(c1),COL4(c1),COL10(c1),COL11(c1),COL12(c1),COL17(c2),COL18(c1),COL20(c1),CPV1(c1),CPV5(c1),CPV9(c1),CPV11(u),CPV13(c1),CPV14(c1),CPV18(c1),CPV20(c1u),CRO1(c1),CRO4(c1),CRO8(c1),CRO10(c1),CRO11(c1),CRO12(c1u),CRO13(c1),CRO15(c1),CRO17(c1),CRO20(u),CUW3(c1),CUW5(c1),CUW9(c1),CUW10(c1),CUW14(c2),CUW18(c1),CUW19(c1),CZE3(c1),CZE6(c1),CZE7(c2),CZE11(c2),CZE12(c2),CZE15(u),CZE16(c1up),CZE18(u),ECU2(c1),ECU4(c1),ECU7(c1),ECU9(c1),ECU11(c2),ECU13(c1),ECU14(c1),ECU15(u),ECU16(c2),ECU18(c1),ECU20(c2),EGY2(c1),EGY3(c1),EGY4(u),EGY5(c2),EGY6(c1u),EGY10(c1),EGY15(c1),EGY16(u),EGY18(u),EGY19(c1),ENG2(c1),ENG6(c1u),ENG8(c2),ENG9(c1),ENG11(c1),ENG12(u),ENG13(c1),ENG14(c1),ENG16(c1u),ENG17(c1),ENG18(c1),ENG19(c1),ENG20(c1),ESP2(c1),ESP3(c1u),ESP5(c1u),ESP6(c1),ESP7(c1u),ESP8(c2),ESP9(c1),ESP10(c1),ESP11(c1),ESP13(c1g1),ESP15(c1),ESP16(c1),ESP19(c1u),ESP20(c1),FRA1(c1),FRA4(c3),FRA5(c1),FRA8(c1),FRA9(c1),FRA10(u),FRA12(c1y),FRA13(g1),FRA14(c2),FRA15(c1),FRA18(c1u),FRA19(u),FWC5(c1y),FWC9(c1),FWC13(c1),FWC14(c1y),FWC19(c1),GER2(u),GER3(c1),GER7(c1),GER8(u),GER9(u),GER11(c1),GER12(c1),GER16(c1u),GER18(c1),GER19(u),GHA1(c2),GHA3(c2u),GHA4(u),GHA5(c1),GHA6(u),GHA7(c2),GHA9(c1),GHA11(c2u),GHA13(g2),GHA14(c2u),GHA17(c1u),GHA18(c1u),GHA19(c1u),HAI3(c1),HAI4(c1),HAI7(c1),HAI8(u),HAI11(c1),HAI14(u),HAI16(c1),IRN2(c1),IRN3(c1u),IRN6(c1),IRN7(c1),IRN9(u),IRN10(c1),IRN11(c1),IRN14(u),IRN16(c1),IRN17(u),IRN18(c1),IRN20(c1u),IRQ8(c2),IRQ9(c1),IRQ10(c1),IRQ12(c2),IRQ13(c1),IRQ15(c1),IRQ17(c1u),IRQ18(c2),IRQ19(c2),IRQ20(c1),JOR1(c1),JOR2(c1),JOR6(c1),JOR10(c1),JOR15(c1),JOR16(u),JOR19(c1),JPN3(u),JPN9(c1u),JPN14(c2),JPN16(u),JPN17(u),JPN18(c2),KOR3(c1y),KOR4(c2),KOR5(u),KOR7(c1),KOR9(c2u),KSA3(u),KSA13(c1),KSA14(c1u),KSA15(u),KSA17(u),KSA18(c1),MAR3(c1),MAR7(c1up),MAR8(u),MAR9(c1up),MAR12(u),MAR13(g1),MAR14(c1),MAR15(c2),MAR16(c1up),MAR19(c2),MEX2(u),MEX3(c1),MEX4(c1),MEX8(u),MEX9(u),MEX10(c1),MEX11(c1),MEX12(u),MEX14(u),MEX15(c1up),MEX18(c1),MEX19(c1),NED8(u),NED10(c1),NED15(u),NED17(c1),NOR1(c1),NOR8(c1),NOR17(u),NZL1(c1),NZL2(c2),NZL3(c1),NZL6(c2),NZL7(c1),NZL10(c2),PAN3(c1),PAN4(c1),PAN7(c1),PAN8(c2),PAN11(c1),PAN12(c2),PAN13(g2),PAN16(c1),PAN17(c2),PAN20(c1),PAR1(c1),PAR2(c1),PAR9(u),PAR10(c1),PAR13(c1g1),PAR15(c1),PAR16(c1),PAR19(c1up),PAR20(c1),POR2(c1),POR4(c1),POR10(c1),POR13(c1),POR14(c1),POR15(c1),POR18(c1),POR19(c2),QAT1(c1),QAT3(c1),QAT4(c2),QAT7(c1),QAT8(u),QAT14(u),RSA2(c1),RSA3(c3),RSA4(c1),RSA8(c1u),RSA12(c1),RSA14(u),RSA16(u),RSA17(c1),RSA19(c2u),RSA20(c1),SCO4(c1),SCO5(c1),SCO6(c3),SCO8(c1),SCO10(c1),SCO11(c1),SCO12(c1u),SCO13(c1),SCO15(c1),SEN2(c2),SEN5(c1),SEN6(c1),SEN9(c1),SEN10(c1),SEN11(c1),SEN13(c2),SEN14(c2),SEN17(u),SEN18(c1),SUI3(c1),SUI4(c2),SUI11(c1),SUI13(g1),SUI14(c1),SUI16(c1),SUI18(c1),SWE1(c1),SWE2(c3),SWE3(c2),SWE4(c1),SWE5(u),SWE6(c3),SWE7(c1),SWE9(u),SWE10(c1),SWE13(c1),SWE15(c1),SWE16(u),SWE17(u),SWE19(c1),SWE20(c1),TUN2(u),TUN3(c1),TUN6(u),TUN10(u),TUN11(u),TUN12(c3u),TUN14(c1),TUN16(c1),TUN17(c2),TUN19(u),TUN20(u),TUR4(c1),TUR5(c1),TUR7(c1),TUR9(c1),TUR14(c2),TUR15(c1),TUR17(c1),TUR18(c2),TUR19(c1),TUR20(c1),URU2(c1),URU6(c1),URU9(u),URU10(c2),URU12(c1),URU13(g1),URU14(c2),URU15(c1),URU19(c2),URU20(c1),USA1(c1),USA4(c2),USA9(u),USA10(c1),USA11(c1),USA13(c1),USA14(u),USA15(c1),USA19(c1),UZB1(c1),UZB4(c3),UZB6(u),UZB7(c1),UZB8(c2),UZB12(c1),UZB14(u),UZB15(c1u),UZB18(c1);TRANSACTIONS:";

    List<String> confirmedTeamsList = [];
    bool isQuarantineEnabled = true;
    bool isMcdonaldsEnabled = true;

    final confirmedMatch = RegExp(r'CONFIRMED:(.*?);').firstMatch(backupStr);
    final stickersMatch = RegExp(r'STICKERS:(.*?);').firstMatch(backupStr);

    if (confirmedMatch != null) {
      confirmedTeamsList = confirmedMatch.group(1)!.split(',');
    }

    int dashNew = 0;
    int expSum = 0;

    List<String> stickersStr = stickersMatch!.group(1)!.split(',');
    for (String item in stickersStr) {
      final parenIdx = item.indexOf('(');
      if (parenIdx == -1) continue;
      final id = item.substring(0, parenIdx).trim();
      final propsStr = item.substring(parenIdx + 1, item.length - 1).trim();

      int count = 0;
      int goldCount = 0;
      bool isCalledUp = true;
      bool isPastedPrematurely = false;
      bool isNotPastedYet = false;
      bool isNotToExchange = false;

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
        } else {
          idx++;
        }
      }

      String teamId;
      int number;
      if (id.startsWith('FWC')) {
        teamId = 'FWC';
        number = int.parse(id.substring(3));
      } else {
        teamId = id.substring(0, 3);
        number = int.parse(id.substring(3));
      }

      Sticker sticker = Sticker(
        id: id,
        teamId: teamId,
        number: number,
        playerName: '',
        count: count,
        goldCount: goldCount,
        isCalledUp: isCalledUp,
        isPastedPrematurely: isPastedPrematurely,
        isNotPastedYet: isNotPastedYet,
        isNotToExchange: isNotToExchange,
      );

      bool isTeamConfirmed = confirmedTeamsList.contains(teamId);

      int rDash = sticker.duplicateCountWithContext(
        isTeamConfirmed: isTeamConfirmed,
        updateSetMode: UpdateSetMode.none, // isQuarantineEnabled,
        isMcdonaldsEnabled: isMcdonaldsEnabled,
      );

      if (sticker.isNotToExchange && rDash > 0) {
        dashNew += (rDash - 1);
      } else {
        dashNew += rDash;
      }

      // ExportScreen logic
      final bool applyQuarantine = isQuarantineEnabled && isTeamConfirmed && !sticker.isCalledUp;
      final bool isMcdonalds13 = isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC';
      final int sTotalOwned = sticker.count + sticker.goldCount;

      int p = 0;
      if (applyQuarantine) {
        if (sticker.count >= 2 && !sticker.isNotPastedYet) {
          p = 1;
        } else if (sticker.count == 1 && sticker.isPastedPrematurely) {
          p = 1;
        }
      } else {
        if (isMcdonalds13) {
          final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(sticker.teamId);
          final bool canPaste = isMcdTarget ? (sticker.count >= 1 || sticker.goldCount >= 1) : (sticker.count >= 1);
          if (canPaste && !sticker.isNotPastedYet) {
            p = 1;
          }
        } else {
          if (sticker.count >= 1 && !sticker.isNotPastedYet) {
            p = 1;
          }
        }
      }

      int q = 0;
      if (isQuarantineEnabled) {
        if (applyQuarantine) {
          if (sticker.count >= 2) {
            q = 1;
          } else if (sticker.count == 1 && !sticker.isPastedPrematurely) {
            q = 1;
          }
        }
      }

      int gNoPegar = 0;
      if (sticker.isNotPastedYet && sTotalOwned >= 1) {
        if (applyQuarantine) {
          gNoPegar = (sticker.count >= 2) ? 1 : 0;
        } else {
          gNoPegar = 1;
        }
      }

      int gNoCambiar = 0;
      final int availableForReserve = sTotalOwned - p - q - gNoPegar;
      if (sticker.isNotToExchange && availableForReserve >= 1) {
        gNoCambiar = 1;
      }

      final int g = gNoPegar + gNoCambiar;
      final int rExp = sTotalOwned - p - q - g;
      expSum += rExp;

      if (sticker.id == 'GHA13') {
        print('GHA13 trace:');
        final bool isMcdonalds13 = isMcdonaldsEnabled && sticker.number == 13 && sticker.teamId != 'FWC';
        print('  isMcdonalds13 = $isMcdonalds13');
        if (isMcdonalds13) {
          final bool isMcdTarget = Sticker.isMcdonaldsTargetTeam(sticker.teamId);
          print('  isMcdTarget = $isMcdTarget');
          if (isMcdTarget) {
            final int total = sticker.count + sticker.goldCount;
            int duplicates = total > 0 ? total - 1 : 0;
            print('  target duplicates = $duplicates');
          } else {
            final int p = sticker.pastedCountWithContext(
              isTeamConfirmed: isTeamConfirmed,
              updateSetMode: UpdateSetMode.none, // isQuarantineEnabled,
              isMcdonaldsEnabled: isMcdonaldsEnabled,
            );
            print('  non-target p = $p');
            print('  return = ${(sticker.count + sticker.goldCount) - p}');
          }
        }
      }

      if ((sticker.isNotToExchange && rDash > 0 ? rDash - 1 : rDash) != rExp) {
        print('Diff at ${sticker.id}: Dash=${sticker.isNotToExchange && rDash > 0 ? rDash - 1 : rDash}, Exp=$rExp');
      }
    }

    print('FINAL Dash: $dashNew');
    print('FINAL Exp: $expSum');
  });

  test('Sticker 00 Panini Logo backup generation and import parsing test', () {
    final sticker00 = Sticker(
      id: '00',
      teamId: 'FWC',
      number: 0,
      playerName: 'Panini Logo',
      count: 1,
    );
    final teamFWC = Team(
      id: 'FWC',
      name: 'FIFA World Cup 2026',
      group: 'Introducción',
      flagEmoji: '🏆',
      isConfirmed: true,
    );

    // Test that backup generates FWC:00 (not FWC:0)
    final backup = ExportService.generateFullBackupText(
      username: 'TestUser',
      updateSetMode: UpdateSetMode.none,
      isMcdonaldsEnabled: false,
      stickers: [sticker00],
      teams: [teamFWC],
      transactions: [],
      swapTransactions: [],
    );
    expect(backup.contains('STICKERS:FWC:00'), isTrue);

    // Test compareExchange with 00
    final compareResult = ExportService.compareExchange(
      text: '🔁 INTERCAMBIABLES (1):\n🏆 FWC: 00\n\n❌ ME FALTAN (0):\n(Ninguna)',
      myStickers: [sticker00.copyWith(count: 0)],
      teams: [teamFWC],
    );
    expect(compareResult.theyCanGive.map((s) => s.id), contains('00'));

    // Test compareExchange with legacy FWC: 0
    final compareResultLegacy = ExportService.compareExchange(
      text: '🔁 INTERCAMBIABLES (1):\n🏆 FWC: 0\n\n❌ ME FALTAN (0):\n(Ninguna)',
      myStickers: [sticker00.copyWith(count: 0)],
      teams: [teamFWC],
    );
    expect(compareResultLegacy.theyCanGive.map((s) => s.id), contains('00'));
  });

  test('Quarantine uncalled player with hasUpdateSetCopy only requires 1 copy to complete', () {
    final uncalledSticker = Sticker(
      id: 'MEX2',
      teamId: 'MEX',
      number: 2,
      playerName: 'Luis Malagón',
      count: 1,
      isCalledUp: false,
      hasUpdateSetCopy: true,
    );

    // In quarantine mode with hasUpdateSetCopy, 1 copy is enough (target = 1, missing = 0)
    final missing = uncalledSticker.missingCountWithContext(
      isTeamConfirmed: true,
      updateSetMode: UpdateSetMode.quarantine,
      isMcdonaldsEnabled: false,
    );
    expect(missing, equals(0));

    // When hasUpdateSetCopy is true and count == 1, duplicate count is 0 (it is kept, not duplicate)
    final dups = uncalledSticker.duplicateCountWithContext(
      isTeamConfirmed: true,
      updateSetMode: UpdateSetMode.quarantine,
      isMcdonaldsEnabled: false,
    );
    expect(dups, equals(0));

    // If count is 2 and hasUpdateSetCopy is true, duplicate count is 1
    final dups2 = uncalledSticker.copyWith(count: 2).duplicateCountWithContext(
      isTeamConfirmed: true,
      updateSetMode: UpdateSetMode.quarantine,
      isMcdonaldsEnabled: false,
    );
    expect(dups2, equals(1));
  });

  test('Dashboard unique stickers count reaches 980 when completing album with update set', () {
    // Simulate 862 regular stickers with count=1 and 118 uncalled stickers with count=0 but hasUpdateSetCopy=true
    final regularStickers = List.generate(
      862,
      (i) => Sticker(
        id: 'REG$i',
        teamId: 'ARG',
        number: 1,
        playerName: 'Regular $i',
        count: 1,
        isCalledUp: true,
      ),
    );
    final uncalledStickers = List.generate(
      118,
      (i) => Sticker(
        id: 'UNC$i',
        teamId: 'ARG',
        number: 2,
        playerName: 'Uncalled $i',
        count: 0,
        isCalledUp: false,
        hasUpdateSetCopy: true,
      ),
    );

    final allStickers = [...regularStickers, ...uncalledStickers];
    expect(allStickers.length, equals(980));

    final team = Team(
      id: 'ARG',
      name: 'Argentina',
      group: 'Grupo J',
      flagEmoji: '🇦🇷',
      isConfirmed: true,
    );
    final teamsMap = {'ARG': team};

    int rawUniqueStickers = 0;
    int totalRealStickers = 0;

    for (final s in allStickers) {
      final t = teamsMap[s.teamId];
      final bool isTeamConfirmed = t?.isConfirmed ?? true;
      final bool hasUpdateCopy = !s.isCalledUp && isTeamConfirmed && s.hasUpdateSetCopy;

      final int totalOfThis = s.count + s.goldCount + (hasUpdateCopy ? 1 : 0);
      totalRealStickers += totalOfThis;
      if (totalOfThis > 0) {
        rawUniqueStickers += 1;
      }
    }

    expect(rawUniqueStickers, equals(980));
    expect(totalRealStickers, equals(980));
  });
}
