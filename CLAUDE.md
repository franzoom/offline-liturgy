#CLAUDE.md - Context for Claude Code

<System_context>
  - project: Dart package `offline_liturgy` v2.2.0 — builds a universal Catholic liturgical calendar and resolves all Divine Office content (Morning, Vespers, Readings, Compline, MiddleOfDay)
  - main goal: provide a package for an interface app (Flutter consumer via rootBundle DataLoader)
  - dart SDK: ^3.4.1 | deps: yaml ^3.1.1 | dev: test ^1.31.0, lints ^6.1.0
</System_context>

<Critical_notes>
  ## Easter algorithm — DO NOT TOUCH
  `easter(int year)` in `lib/calendar_management/common_calendar_definitions.dart` uses Meeus/Jones/Butcher algorithm.
  50+ mobile dates derive from it (Ascension, Pentecost, Annunciation transfer, etc.).

  ## Feast priority system (precedence 1–13)
  - 1–4: Triduum, major days, solemnities | 5: Feasts of the Lord | 6: Sundays of Christmas/OT | 7–8: Feasts | 9: Privileged ferials (Advent 17–24, Christmas octave, Lent) | 10–11: Obligatory memorials | 12: Optional memorials | 13: Ferial days (full table: docs/preseances.md)
  - RULE: ferial days (precedence 13) sort BEFORE optional memorials (12) via effectivePrecedence() → 11.5
  - During Lent, the Christmas/Easter octaves and Advent from Dec 17: memorials 10–11 demoted to 12 via `downgradeMemorialsDuringPrivilegedTimes()`

  ## Feast date transfers
  Mobile-date transfers are computed at date-calculation time in `common_calendar_definitions.dart`,
  not via post-hoc calendar moves. Each function returns the correct date directly:
  - `annunciation()`: transferred if Holy Week or Paschal Octave
  - `saintJoseph()`: transferred if Holy Week
  - `saintJohnTheBaptist()`: anticipated to June 23 if conflicts with Sacred Heart (2022, 2033)
  - `saintPieterAndPaul()`: shifted if conflicts with Sacred Heart

  Location YAML files may also declare a `move:` section to relocate any feast already
  in the calendar to a different fixed date. This uses `Calendar.moveItemToDate()`,
  which is prefix-agnostic: `roman/`, local, or parent-location feasts can all be moved.
  `moveItemToDate()` always keeps the feast's original key — it cannot swap in a
  differently-named local file. For that, a `delete:` section (a plain list of base
  feast names) removes an inherited feast outright via `Calendar.deleteItem()`
  (prefix-agnostic, runs before `feasts:`/`move:` in `Location.applyToCalendar()`),
  so the location's own differently-named file can take over without the two
  coexisting in `feastList`.

  The one post-hoc move: `Calendar.transferImpededSolemnities()`, run by `calendarFill()`
  after the locations, transfers a solemnity (precedence 3–4, in practice a proper one)
  impeded by a higher-ranked day instead of letting detection drop it (UNLY 5/60):
  nearest day, before or after, not ranked 1–8 (feasts and Sundays included), the following
  one on a tie (Monday after a privileged Sunday); e.g. Lyon's Irenaeus (Sacred Heart 2030)
  → June 27. Only the Annunciation has its own rule (Holy Week/Octave → Monday after the
  2nd Sunday of Easter, in `annunciation()`). Key and feastOrigins entry move with it.
  Feasts and memorials impeded stay dropped. See docs/preseances.md.

  ## Location picker (locationTree) pruning
  `LiturgyData.locationTree` (consumed by the Flutter location-picker UI) is `buildLocationTree()`
  pruned by `pruneUnavailableLocations()` to drop nodes with nothing usable, using the ids listed in
  `assets/calendar_data/validated_locations.json` — a flat JSON array **precomputed by
  `scripts/make_index.py`** (`compute_validated_locations()`), not decided at runtime: `pruneUnavailableLocations()`
  itself is a plain tree filter (own id in the set, or a surviving descendant). The Python side decides
  which ids qualify: a location with its own non-empty `sanctoral/<id>/` folder always does; one with
  none (diocese files that only override an inherited feast's precedence/date via `move:`/`feasts:`,
  e.g. `basel.yaml`, `lausanne_geneva_fribourg.yaml`, `sion_saint_maurice.yaml`) qualifies only if EVERY
  one of its `move:`/`feasts:` entries resolves without a file of its own — inherited from an ancestor's
  own folder or from `common_feasts.yaml`'s universal list, mirroring how `Calendar.addItemToDay`/
  `moveItemToDate` actually resolve a bare key at runtime. One unresolved (dead-reference) entry drops
  the whole location. A location whose YAML declares `incomplete: true` is always dropped,
  whatever its data, until the marker is removed. This is why most French diocese files (mostly dead references, filled in piecemeal
  — see sanctoral-national-readings branch history) stay hidden from the picker even though their YAML
  exists: `applyToCalendar()` still runs for them if directly selected (e.g. by id), only the picker's
  visibility is gated. **Re-run `scripts/make_index.py`** (regenerates `index.json` *and*
  `validated_locations.json` together) after adding a sanctoral subdirectory, same as before, **and now
  also after editing any location's `feasts:`/`move:` section** — otherwise the picker reflects a stale
  decision. The script prints a `NOTE:` line per location listing exactly which entries are dead
  references, for spotting incomplete diocese files without checking the app.

  ## Two liturgical years always built
  `getCalendar()` always builds year N + year N+1 to avoid boundary issues.

  ## DataLoader abstraction
  `FileSystemDataLoader` for CLI/Dart. Flutter consumer must provide its own `DataLoader` using rootBundle.
</Critical_notes>

<Commands>
  dart run test/calendar_output.dart   # generates test/calendar_output.txt (calendar for Lyon, year 2026)
  dart analyze                          # static analysis
  dart format lib/ test/               # format code
  dart pub get                          # install deps
</Commands>

<File_map>
  lib/
    offline_liturgy.dart               # package entry point (exports)
    classes/
      calendar_class.dart              # Calendar + DayContent + FeastDates + F (short alias)
      office_elements_class.dart       # CelebrationContext + all content structs (Psalm, HymnEntry, Reading, Intercession, etc.)
      hour_prayer_class.dart           # HourPrayer: fields, fromJson and overlays shared by Morning and Vespers
      morning_class.dart               # Morning (HourPrayer + invitatory)
      vespers_class.dart               # Vespers (HourPrayer; vespers1=eve / vespers2=day)
      readings_class.dart              # Readings class with year A/B/C patristic support
      compline_class.dart              # Compline class with marialHymnRef
      middle_of_day_class.dart         # MiddleOfDay class (tierce/sexte/none structure)
      location_class.dart              # Location + LocationFeast + LocationGeography + LocationNode + buildLocationTree()
      mass_class.dart                  # Mass structures (MassAntiphon, MassReading, MassGospel, etc.)
    calendar_management/
      common_calendar_definitions.dart # Mobile date calculations: easter(), advent(), epiphany(), createLiturgicalDays()
      main_calendar_fill.dart          # getCalendar() + calendarFill() — fills 2 liturgical years
      location_loader.dart             # LiturgyData (loads common_feasts.yaml + all locations/*.yaml) + buildLocationTree()
    offices/
      office_detection.dart            # detectCelebrations() — central, sorts celebrations by precedence
      ferial_layers.dart               # ferialLayers() — files of a ferial day, shared by all offices
      morning/                         # morning_detection / morning_extract / ferial_morning_resolution / morning_export
      vespers/                         # vespers_detection / vespers_extract / ferial_vespers_resolution / vespers_export
      readings/                        # readings_detection / readings_extract / ferial_readings_resolution
      compline/                        # compline_detection / compline_extract
      middle_of_day/                   # middle_of_day_detection / ferial_middle_of_day_resolution
      masses/                          # mass structures
    tools/
      data_loader.dart                 # abstract DataLoader + FileSystemDataLoader
      yaml_map_loader.dart             # loadYamlMap(): each YAML file parsed once (bounded cache, unmodifiable maps)
      celebration_index.dart           # index.json: celebrationFilePath(code) / dirPathForCode(code)
      date_tools.dart                  # DateNavigation extension (shift, isSunday, isSameDayAs) + ferialDayCheck() + sundayCycle() + ferialNameResolution()
      constants.dart                   # file path constants + privilegedTimes set
      hymns_management.dart            # getHymnsForSeason(season, dataLoader)
      resolve_office_content.dart      # resolves full office content + short readings
      hierarchical_common_loader.dart  # buildHierarchicalCommon() + loadMorningHierarchicalCommon() etc.
      paschal_antiphon.dart            # post-Easter antiphon management
    assets/ (lib/assets/)
      text_library.dart                # TextLibrary<T>: texts by code, one YAML per code, cached (psalms, hymns, prefaces...)
      psalms_library.dart              # psalmsLibrary.get(code, dataLoader) — loads PSALM_N / OT_N / NT_N
      hymns_library.dart               # hymnsLibrary / blessingsLibrary .get(code, dataLoader)
      gradual_psalms.dart              # mid-day gradual psalms
      french_liturgy_labels.dart       # liturgicalTimeLabels, daysOfWeek maps in French
      usual_texts.dart                 # recurring texts (Te Deum, blessings)
      middle_of_day_antiphons.dart     # mid-day specific antiphons

  assets/ (data files)
    calendar_data/
      common_feasts.yaml               # 200+ universal Roman feasts with month/day/precedence
      ferial_days/                     # ot_N_D.yaml / advent_N_D.yaml / lent_N_D.yaml / easter_N_D.yaml (season_week_day);
                                       # also holds the flat-named exceptions advent_17–24.yaml / christmas_26–31.yaml.
                                       # There is no separate special_days/ folder: Holy Thursday/Friday/Saturday are
                                       # just aliases (lib/tools/constants.dart) for their ordinary Lent ferial codes
                                       # (lent_6_4/5/6), and Nativity/Pentecost live in sanctoral/roman/.
      commons/                         # hierarchical commons: apostles / martyrs / pastors / pastors_bishop… + seasonal variants (_advent, _christmas, _lent, _paschal)
      complines/                       # compline by weekday + seasonal variants
      sanctoral/                       # individual saint YAML files
    locations/                         # continent → country → diocese → city → church hierarchy YAML files
    hymns/                             # ~60 YAML hymn files (French)
    psalms/                            # PSALM_1–150 + OT_1–43 + NT_1–12 YAML files + hebrew-greek/ (gradual psalms)
    mass_missal/                       # Mass text files
    svg/psalm-tones/                   # psalm tone scores NAME.svg (psalmTonesFilePath), loaded into svgData by
                                       # resolveOfficeContent when CelebrationContext.psalmTones is true; each ends
                                       # with <metadata id="midi">base64 MIDI</metadata> = the psalmody (monophonic,
                                       # no chords); built from psaume_neutre by build.py in the Psaumes repo, never
                                       # edited by hand (test/score_midi_test.dart)

  tool/static_site/                    # static HTML site prototype (Lauds/Vespers), see its README;
                                       # deployed by .github/workflows/static-site.yml
  scripts/                             # Python migration/conversion utilities (maintenance only, not for runtime)
  test/
    calendar_output.dart               # integration test: builds Lyon 2026 calendar → test/calendar_output.txt
</File_map>

<Key_classes>
  ## Calendar / DayContent
  Calendar.addItemToDay(date, prec, key, {knownCodes})    — add/update feast; returns stored key; if knownCodes provided and key absent from index, preserves existing qualified key and only updates precedence
  Calendar.addItemRelatedToFeast(date, shift, prec, key, {knownCodes}) — add at date+shift days; returns stored key
  Calendar.moveItemToDate(feastName, newDate, precedence) — move feast, prefix-agnostic, returns resolved key
  Calendar.downgradeMemorialsDuringPrivilegedTimes()      — called after fill
  Calendar.getDayContent(date)                            — day lookup, ignores time and UTC mode
  DayContent: {liturgicalYear, liturgicalTime, precedence, liturgicalColor, breviaryWeek, feastList: Map<int,List<String>> (default {}), feastOrigins}

  ## CelebrationContext (central context for all office resolution)
  Fields: celebrationType, celebrationCode, date, liturgicalTime, breviaryWeek, precedence, teDeum, commonList, liturgicalColor, dataLoader, celebrationOrigin
  Getters: selectedCommon, isFirstVespers, isSecondVespers, vespersSection, hasFerialBase, hasProper, hasSelectedCommon,
  isMemorial, keepsSeasonHymns, effectiveLiturgicalYear
  ferialCode is null when the day's root is not a ferial day

  ## Location
  Location.applyToCalendar(calendar, mainFeasts, {knownCodes}) — applies local feasts
  LocationFeast: {key, month, day, precedence (required), relativeTo, shift} — fromYaml rejects an entry without
  precedence, or without month/day nor relativeTo
  buildLocationTree(locations) → List<LocationNode>       — immutable hierarchy

  ## LiturgyData
  LiturgyData.load()                        — file system (CLI): loadFromDataLoader(FileSystemDataLoader())
  LiturgyData.loadFromDataLoader(loader)    — Flutter
  .locationData: Map<String, Location>
  .locationTree: List<LocationNode>
  .knownCodes: Set<String>                  — all qualified codes present in index.json; passed to addItemToDay for key-preservation logic

  ## Ferial day codes
  Format: `season_week_day`  e.g. `ot_3_5` (ordinary time, week 3, day 5)
  Prefixes: ot | advent | christmas | lent | easter  (dated variants: advent-18_3_5, christmas-3_1_2)
  ferialLayers(code, date) → FerialLayers (offices/ferial_layers.dart): the ferial day's files, overlaid in order
  by every office, its week/day, hymn season and Dec 17–24 "O" day
</Key_classes>

<Liturgical_data_model>
  ## Liturgical seasons (liturgicalTime values)
  advent | nativity | christmasoctave | christmas | lent | holyweek | paschaloctave | paschaltime | ot

  ## Liturgical years
  sundayCycle(year) → 'A' | 'B' | 'C'  (year % 3 logic)
  Affects: patristic readings (A/B/C), evangelic antiphons, Sunday Mass readings
  Two-year Office of Readings cycle: biblicalReadingEven / biblicalReadingOdd (ferial YAML), selected when
  CelebrationContext.twoYearReadingCycle is true, by twoYearReadingCycle(liturgicalYear) (parity, Advent shift included);
  falls back to biblicalReading, whose responsory fills the variant's missing one (Readings.fromJson)
  Biblical readings may give only `ref` (no `content`): readingsExport fills the text from
  CelebrationContext.bibleTextProvider (BibleTextProvider, lib/tools/bible_text_provider.dart), injected by the
  consumer like DataLoader; test/bible_text_provider_test.dart checks every such ref against ../aelf-flutter/assets/bible.db
  (wrap it in CachedBibleTextProvider to read each chapter once); a two-year reading left without text makes
  readingsExport fall back to the annual cycle
  weekdayLectionaryYear(year) → 'I' | 'II' (weekday Mass readings)

  ## Hierarchical commons resolution
  Common "pastors_bishop" + liturgicalTime "paschaltime" → loads sequentially (missing files skipped):
  pastors → pastors_paschal → pastors_bishop → pastors_bishop_paschal
  Suffix per liturgicalTime (_commonSeasonSuffix): advent→_advent, nativity/christmasoctave/christmas→_christmas,
  lent/holyweek→_lent, paschaloctave/paschaltime→_paschal, ot→none
  (parallel load, sequential overlay — specific overrides general)

  ## Epiphany / Ascension modes (per location YAML)
  epiphanyDate: 'day' (Jan 6 fixed) | 'sunday' (1st Sunday after Jan 1)
  ascensionDate: 'sunday' (moved to Sunday) | null (Thursday, 39 days after Easter)
</Liturgical_data_model>

<Code_style>
  - language: English for comments and identifiers
  - naming: camelCase for variables and functions, PascalCase for classes
  - format: dart format (not Prettier — Prettier is JS only)
  - prefer 3 separate blocks over a boolean flag inside one loop
</Code_style>
