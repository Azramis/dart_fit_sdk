
## 0.1.0

* Initial release
* Dart port of Garmin FIT SDK from C#
* Support for FIT Protocol v2.0
* Support for FIT Profile v21.188
* Core features:
  * Decode FIT files with full message parsing
  * Encode FIT files with message creation
  * Developer field support
  * Message broadcasting system
  * CRC validation
  * Protocol validation
* Includes all standard FIT message types
* Pure Dart implementation with no native dependencies

## 0.2.0

* **Enhanced 64-bit Integer Support**: Added proper handling for `sint64`, `uint64`, and `uint64z` data types in both reading and writing operations
* **Improved Field Writing Logic**: 
  * Optimized string field padding to avoid unnecessary iterations
  * Fixed field value writing to properly handle cases where field values are fewer than the defined size
  * Improved handling of null terminators in string fields
* **Message Definition Optimization**: Filter out empty fields (size = 0) when creating message definitions from messages to reduce file size
* **Enhanced Encoding API**: Added optional `MesgDefinition` parameter to `writeMesg()` method for more flexible message encoding
* **Code Quality Improvements**: Applied consistent code formatting across multiple files
* Tested and validated in production project

## 0.3.0

* **Run dart fix --apply**: auto fix the code style

## 0.4.0

* **Profile introspection (`FitProfileCatalog`)**: a read-only, synchronous catalog over the generated profile — enumerate messages and their fields (with units, scale/offset, `isArray`, subfields and components), and resolve enum types to their `value -> name` tables (e.g. `sport == 1` → `running`). Purely descriptive; it does not decode or encode.
  * New generated registries `lib/fit/profile/types/enum_type.dart` (value→name tables per `ProfileType`, with verbatim names) and `field_array.dart` (which fields are arrays), emitted by the profile generator so they stay in sync with `FIT_PROFILE_VERSION`.
  * `tool/generate_profile.dart` gains a `--regen-catalogs [profile.js]` mode to regenerate the derived catalogs without a full additive update.
  * Added the package's first unit tests (`test/profile_catalog_test.dart`) and an `example/catalog.dart`.

## 0.5.0

* **Profile documentation in `FitProfileCatalog`**: Garmin's `Profile.xlsx` (from [garmin/fit-sdk-tools](https://github.com/garmin/fit-sdk-tools)) now documents the catalog, for in-app help.
  * `doc` on `MessageInfo`, `FieldInfo`, `SubfieldInfo`, `EnumTypeInfo` and `EnumValueInfo`, plus `FitProfileCatalog.typeDoc()` for scalar types (e.g. `dateTime`) and `docsVersion`.
  * `MessageInfo.section` (e.g. `ACTIVITY FILE MESSAGES`), `FieldInfo.arrayLength` (fixed-size arrays such as `[3]`) and `EnumTypeInfo.baseType` (e.g. `uint32z`).
  * `EnumValueInfo.doc` now comes from `Profile.xlsx` too: 412 documented values instead of 384, none lost.
  * **Behaviour change:** `FieldInfo.isArray` follows the profile's `Array` column, so 40 string fields (e.g. `Sport.Name`) are no longer reported as arrays; true string arrays (e.g. `FieldDescription.FieldName`) still are.
  * `tool/generate_profile.dart` downloads the `Profile.xlsx` of the matching fit-sdk-tools release (or the closest earlier one), checks it against its Git LFS pointer, and emits `lib/fit/profile/types/profile_docs.dart`. Documentation failures only warn: they never block a profile update.
  * New dev dependencies for the generator only: `archive`, `xml`, `crypto`. The package itself still has no dependencies.
* **Subfields from the profile updater**: `tool/generate_profile.dart` now adds the subfields missing from existing fields (with their references and components), and the components of the fields it adds. It appends them after the existing subfields, which it leaves unchanged. At 21.214.0, `Session.TotalCycles` gains `TotalReps` (HIIT, strength training) and `TotalPushes` (wheelchair push walk/run). On those sessions, `getActiveSubFieldName` and `getFieldValueByName` resolve them, while the decoded field is still named `TotalCycles`. `SessionMesg` gains `getTotalReps()` and `getTotalPushes()`, and `FitProfileCatalog` lists both subfields.
  * **Behaviour change:** `Session.TotalCycles` subfields follow Garmin's order (`TotalReps`, `TotalStrides`, `TotalStrokes`, `TotalPushes`), because the first subfield whose references match wins. A running session with sub-sport strength training now resolves `TotalReps` instead of `TotalStrides`, as in Garmin's SDKs. `SessionTotalCyclesSubfield` follows that order: `TotalStrides` is now 1 (was 0) and `TotalStrokes` 2 (was 1).
* **Compressed timestamp headers**: `Decode` now gives messages with a compressed timestamp header their `Timestamp` (field 253), counted from the last message with a full `Timestamp`, as the C# SDK does. It looked that field up as `timestamp`, but profile field names are PascalCase, so these messages had no timestamp at all.
  * On local message types 2 and 3, those headers (bytes `0xC0`–`0xFF`) also have the definition bit set, and `Decode` read them as definition messages, misreading the rest of the file. They are now checked first, as in the C# SDK.
* **`Mesg.setFieldValueByName` fix**: setting a field the message didn't have yet wrote the value into the profile's `Field`, which every message of that type shares. The message kept no value, and messages created afterwards (e.g. `SessionMesg()`) started with it. The value now goes into the message's own copy. A subfield name (e.g. `TotalReps`) also works now before its main field is set. As with `setFieldValue`, a subfield the message doesn't select (e.g. `TotalReps` on a running session) is now ignored: that check was there, but never rejected anything.

## 0.6.0

* **FIT profile 21.217.0** (from 21.214.0, additive):
  * The `Battery` message (`BatteryMesg`, `MesgNum.battery` = 104).
  * 15 types:
    * `ClimbGradingScale`, with its 11 grading scales: YDS, UIAA, French, British adjectival and technical, Ewbank, Brazilian, Saxon, Vermin, Font and Dankyu.
    * `SplitStatus`, `DiveSectionType` and `ApneaDiscipline`.
  * The manufacturers `exposureLights` (353) and `fortoCycling` (354).
  * New fields and subfields on `Session`, `Lap`, `Length`, `SegmentLap`, `BarometerData`, `Split` and `SplitSummary`. Examples: swimming, paddlesport and push cadences, and climbing grades on splits.
* **Subfield-only types in `ProfileType`**: the profile updater only gave `ProfileType` values to the types of fields. Types that only subfields use now get one too.
  * The 11 climbing grade scales only type subfields of `ClimbGradeValue` (`Split`, `SplitSummary`). They are now in `FitProfileCatalog.enumTypes`, with their values, base types and docs.
  * Their values are the first generated names that start with a digit. Their Dart constants take an `n` prefix (`YdsGradingScale.n510a` for 5.10a), but the catalog gives the profile name (`510a`).
* **Typed getters for new subfields**: the profile updater added new subfields to `Profile` only. It now also adds them to the message classes:
  * their index in `<Mesg><Field>Subfield`, creating the class if needed (e.g. `SplitClimbGradeValueSubfield`);
  * a typed getter, such as `SessionMesg.getAvgSwimmingCadence()`, `LapMesg.getTotalPushes()` or `SplitMesg.getClimbGradeFrench()`.

  At 21.217.0, this declares 63 subfields: 6 on `Session`, 7 on `Lap`, 27 on `Split` and 23 on `SplitSummary`.
* **Verbatim enum value names in `FitProfileCatalog`**: the 11 values whose profile names start with a digit, which the catalog gave under their Dart constant's `v` prefix, now have their profile names: `4iiiis` (51) and `1partcarbon` (92) in `manufacturer`, `3WayCalfRaise`, `3WayWeightedCalfRaise`, `3WaySingleLegCalfRaise` and `3WayWeightedSingleLegCalfRaise` in `calfRaiseExerciseName`, `45DegreeCableExternalRotation` in `lateralRaiseExerciseName`, `45DegreePlank` and `90DegreeStaticHold` in `plankExerciseName`, `30DegreeLatPulldown` in `pullUpExerciseName`, and `90DegreeCableExternalRotation` in `shoulderStabilityExerciseName`.
  * **Behaviour change:** `EnumValueInfo.name` and `EnumTypeInfo.nameOf()` return these names (e.g. `nameOf(51)` on `manufacturer` is now `4iiiis`, was `v4iiiis`). Code matching on the old names must drop the `v`. The Dart constants (e.g. `Manufacturer.v4iiiis`) are unchanged, and the Vermin climbing grades keep their `v`: Garmin names them `v0` to `v17`.
* **More verbatim enum value names in `FitProfileCatalog`**: 18 values whose names the original port recased or stripped of underscores now have their profile names: the eight India zones `indiaZoneIA` to `indiaZoneIVB` (14–21) in `displayPosition`, `oHR` (255), `foretrex601_701` (2769), `fenix6SSport` (3287), `fenix6S` (3288), `instinctE40mm` (4583), `instinctE45mm` (4584), `approachS44` (4647) and `approachS50` (4656) in `garminProduct`, `rGTCycling` (315) in `manufacturer`, and `stretch90_90` (34) in `warmUpExerciseName`. Every value name in the catalog now matches Garmin's profile.
  * **Behaviour change:** `EnumValueInfo.name` and `EnumTypeInfo.nameOf()` return these names (e.g. `nameOf(255)` on `garminProduct` is now `oHR`, was `ohr`). Code matching on the old names must use the profile's case and underscores. The Dart constants (e.g. `GarminProduct.ohr`) are unchanged.

## 0.7.0

* **FIT profile 21.223.0** (from 21.217.0, additive):
  * Three TSB (top-side buoy) messages: `TsbSonarMessageEventMesg` (`MesgNum.tsbSonarMessageEvent` = 364), `TsbSettingsMesg` (365) and `TsbDiverConfigMesg` (366), with their `File` types `tsbSonarEvents` (66) and `tsbDiverConfig` (67).
  * 4 types for them: `SonarPacketId`, `SonarHeading`, `SonarMessageType` and `SonarMessageSource`.
  * The sub-sport `station` (147), 8 manufacturers (356–364) and 11 Garmin products, such as `edge1060`, `marq3`, `descentX10` and `enduro4`.
* **`FitListener` keeps every message type**: the profile updater added messages to the profile, but not to the hand-written `FitListener` and `FitMessages`, so a listener silently dropped them. `Battery` (21.217.0) and `NapEvent` (21.208.0) were already lost that way. The updater now adds, for every message they lack, a typed list to `FitMessages` and the listener case that fills it: `batteryMesgs`, `napEventMesgs`, and the lists of the three TSB messages.
