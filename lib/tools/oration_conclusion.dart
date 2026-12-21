import '../assets/libraries/french_liturgy_labels.dart';

/// Which family of conclusion an hour takes: Lauds and Vespers the long one,
/// the Office of Readings, the little hours and Compline the short one.
enum OrationLength { long, short }

final RegExp _conclusionMarker = RegExp(r'\s*\{conclusion:([a-z-]+)\}');

/// Replaces the `{conclusion:<code>}` marker of an oration with the
/// conclusion [length] of that code (see [orationConclusions]), put where the
/// marker stood: after a space, or on a line of its own when the oration is
/// laid out in lines (verses). An oration without a marker is returned
/// unchanged; a marker with an unknown code is dropped, so it never reaches
/// the reader.
String resolveOrationConclusion(String oration, OrationLength length) =>
    oration.replaceAllMapped(_conclusionMarker, (match) {
      final text = orationConclusions[match.group(1)]?[length.name];
      if (text == null) return '';
      final inLines = oration.substring(0, match.start).contains('\n');
      return '${inLines ? '\n' : ' '}$text';
    });

/// [resolveOrationConclusion] over a list of orations; null stays null.
List<String>? resolveOrationConclusions(
        List<String>? orations, OrationLength length) =>
    orations?.map((text) => resolveOrationConclusion(text, length)).toList();
