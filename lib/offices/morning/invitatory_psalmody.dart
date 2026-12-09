import '../../classes/office_elements_class.dart';
import '../compline/compline_detection.dart';
import '../compline/compline_export.dart';
import '../middle_of_day/middle_of_day_detection.dart';
import '../middle_of_day/middle_of_day_export.dart';
import '../office_detection.dart' show detectOfficeCelebrations;
import '../readings/readings_detection.dart';
import '../readings/readings_export.dart';
import '../vespers/vespers_detection.dart';
import '../vespers/vespers_export.dart';
import '../votive_offices.dart';

final _partSuffix = RegExp(r'^(PSALM_\d+)_\d+$');

/// A part of a psalm still counts as that psalm; canticle codes do not.
String wholePsalmCode(String code) =>
    code.replaceFirstMapped(_partSuffix, (match) => match[1]!);

Set<String> psalmCodes(Iterable<PsalmEntry> entries) => {
      for (final entry in entries)
        if (entry.psalm case final String code) wholePsalmCode(code),
    };

/// Psalmody assigned by the engine to the other Hours on this civil day.
/// An optional office that was not selected is not grounds for excluding
/// a psalm. Evening offices respect the calendar's First Vespers rules.
Future<Set<String>> psalmsInOtherHours(CelebrationContext lauds) async {
  final calendar = lauds.officeCalendar;
  if (calendar == null) return {};

  final date = lauds.date;
  final loader = lauds.dataLoader;
  final votive = lauds.votiveOffice;

  final calendarRank = votive == null
      ? (await detectOfficeCelebrations(calendar, date, loader))
          .where((c) => c.celebrationCode == lauds.celebrationCode)
          .firstOrNull
          ?.precedence
      : null;
  int? selectedRank(DateTime candidateDate, String candidateCode) =>
      candidateDate == date &&
              candidateCode == lauds.celebrationCode &&
              lauds.precedence != calendarRank
          ? lauds.precedence
          : null;

  Future<List<PsalmEntry>?> readings() async {
    final options = votive == null
        ? await readingsDetection(calendar, date, loader)
        : await votiveOfficeDetection(
            calendar, date, loader, votive, 'readings');
    final eligible = options.values.where((c) => c.isCelebrable);
    final choice = eligible
            .where((c) => c.celebrationCode == lauds.celebrationCode)
            .firstOrNull ??
        eligible.firstOrNull;
    if (choice == null) return null;
    final selected = choice.celebrationCode == lauds.celebrationCode
        ? choice.copyWith(
            commonList: lauds.commonList, precedence: lauds.precedence)
        : choice;
    return (await composeReadings(selected)).psalmody;
  }

  Future<List<PsalmEntry>> midday() async {
    final options = votive == null
        ? await middleOfDayDetection(calendar, date, loader,
            precedenceOverride: selectedRank)
        : await votiveOfficeDetection(
            calendar, date, loader, votive, 'middleOfDay');
    final choice = options.values.where((c) => c.isCelebrable).firstOrNull;
    if (choice == null) return [];
    final office = await composeMiddleOfDay(choice);
    return [
      ...?(office.psalmodyTierce ?? office.psalmody),
      ...?(office.psalmodySexte ?? office.psalmody),
      ...?(office.psalmodyNone ?? office.psalmody),
    ];
  }

  Future<List<PsalmEntry>?> vespers() async {
    final options = votive == null
        ? await vespersDetection(calendar, date, loader,
            precedenceOverride: selectedRank)
        : await votiveVespersDetection(calendar, date, loader, votive);
    final choice = options.values.where((c) => c.isCelebrable).firstOrNull;
    return choice == null ? null : (await composeVespers(choice)).psalmody;
  }

  Future<List<PsalmEntry>?> compline() async {
    final options = votive == null
        ? await complineDetection(calendar, date, loader,
            precedenceOverride: selectedRank)
        : await votiveComplineDetection(calendar, date, loader, votive);
    final choice = options.values.where((c) => c.isCelebrable).firstOrNull;
    return choice == null ? null : (await composeCompline(choice)).psalmody;
  }

  final hours =
      await Future.wait([readings(), midday(), vespers(), compline()]);
  return psalmCodes([for (final hour in hours) ...?hour]);
}
