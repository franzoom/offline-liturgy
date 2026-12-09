/// Support for offline liturgy.
///
/// More dartdocs go here.

// Export any libraries intended for clients of this package.
library;

export 'tools/data_loader.dart';
export 'tools/bible_text_provider.dart';
export 'tools/hierarchical_common_loader.dart';
export 'tools/date_tools.dart';
export 'calendar_management/location_loader.dart';
export 'classes/location_class.dart';
export 'classes/office_elements_class.dart';
export 'classes/calendar_class.dart';
export 'calendar_management/main_calendar_fill.dart';
export 'calendar_management/local_calendar_fill.dart';
export 'classes/compline_class.dart';
export 'offices/compline/compline_detection.dart';
export 'offices/compline/compline_export.dart';
export 'classes/hour_prayer_class.dart';
export 'classes/morning_class.dart';
export 'offices/morning/morning_export.dart';
export 'offices/morning/morning_detection.dart';
export 'classes/readings_class.dart';
export 'offices/readings/readings_export.dart';
export 'offices/readings/readings_detection.dart';
export 'classes/middle_of_day_class.dart';
export 'offices/middle_of_day/middle_of_day_export.dart';
export 'offices/middle_of_day/middle_of_day_detection.dart';
export 'classes/vespers_class.dart';
export 'offices/vespers/vespers_export.dart';
export 'offices/vespers/vespers_detection.dart';
export 'offices/office_detection.dart' show PrecedenceOverride, detectCelebrations;
export 'offices/votive_offices.dart';
export 'classes/mass_class.dart';
export 'offices/masses/mass_export.dart';
export 'offices/masses/mass_detection.dart';

export 'tools/hymnaire_catalog.dart';
