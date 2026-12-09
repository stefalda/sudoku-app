import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @resetGame.
  ///
  /// In en, this message translates to:
  /// **'Reset game'**
  String get resetGame;

  /// No description provided for @newGame.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get newGame;

  /// No description provided for @saveForLater.
  ///
  /// In en, this message translates to:
  /// **'Save for later'**
  String get saveForLater;

  /// No description provided for @resumeSaved.
  ///
  /// In en, this message translates to:
  /// **'Resume saved game'**
  String get resumeSaved;

  /// No description provided for @difficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// No description provided for @errors.
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get errors;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @editMode.
  ///
  /// In en, this message translates to:
  /// **'Edit mode on/off'**
  String get editMode;

  /// No description provided for @hints.
  ///
  /// In en, this message translates to:
  /// **'Hints'**
  String get hints;

  /// No description provided for @hintsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insert the right value in the selected cell'**
  String get hintsTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @levelEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get levelEasy;

  /// No description provided for @levelMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get levelMedium;

  /// No description provided for @levelHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get levelHard;

  /// No description provided for @levelVeryHard.
  ///
  /// In en, this message translates to:
  /// **'Very Hard'**
  String get levelVeryHard;

  /// No description provided for @levelExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get levelExpert;

  /// No description provided for @congratulations.
  ///
  /// In en, this message translates to:
  /// **'Congratulations!'**
  String get congratulations;

  /// No description provided for @sudokuCompleted.
  ///
  /// In en, this message translates to:
  /// **'You\'ve completed the sudoku'**
  String get sudokuCompleted;

  /// No description provided for @newGameTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a level'**
  String get newGameTitle;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @leaderboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No games played yet'**
  String get leaderboardEmpty;

  /// No description provided for @insertPuzzle.
  ///
  /// In en, this message translates to:
  /// **'Insert puzzle'**
  String get insertPuzzle;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @puzzleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one digit'**
  String get puzzleEmpty;

  /// No description provided for @puzzleNotSolvable.
  ///
  /// In en, this message translates to:
  /// **'This puzzle has no solution'**
  String get puzzleNotSolvable;

  /// No description provided for @puzzleNotUnique.
  ///
  /// In en, this message translates to:
  /// **'This puzzle has more than one solution'**
  String get puzzleNotUnique;

  /// No description provided for @levelCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get levelCustom;

  /// No description provided for @ocrReview.
  ///
  /// In en, this message translates to:
  /// **'Check the recognised digits against the photo'**
  String get ocrReview;

  /// No description provided for @ocrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the puzzle: frame a single grid, straight on, or type it in'**
  String get ocrFailed;

  /// No description provided for @movePhoto.
  ///
  /// In en, this message translates to:
  /// **'Move and zoom the photo'**
  String get movePhoto;

  /// No description provided for @photoOpacity.
  ///
  /// In en, this message translates to:
  /// **'Photo opacity'**
  String get photoOpacity;

  /// No description provided for @readGrid.
  ///
  /// In en, this message translates to:
  /// **'Read the grid'**
  String get readGrid;

  /// No description provided for @ocrFailedCount.
  ///
  /// In en, this message translates to:
  /// **'Could not read the grid ({count} digits found): frame a single grid, straight on, or type it in'**
  String ocrFailedCount(int count);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @checkCorrect.
  ///
  /// In en, this message translates to:
  /// **'Everything is right so far'**
  String get checkCorrect;

  /// No description provided for @checkWrong.
  ///
  /// In en, this message translates to:
  /// **'There is at least one mistake'**
  String get checkWrong;

  /// No description provided for @savedGames.
  ///
  /// In en, this message translates to:
  /// **'Saved games'**
  String get savedGames;

  /// No description provided for @noSavedGames.
  ///
  /// In en, this message translates to:
  /// **'No saved games'**
  String get noSavedGames;

  /// No description provided for @savedGamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved games'**
  String get savedGamesTitle;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @deleteSaved.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteSaved;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @difficultyAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get difficultyAuto;

  /// No description provided for @sos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sos;

  /// No description provided for @sosTitle.
  ///
  /// In en, this message translates to:
  /// **'A technique for this grid'**
  String get sosTitle;

  /// No description provided for @sosNakedSingle.
  ///
  /// In en, this message translates to:
  /// **'Naked single'**
  String get sosNakedSingle;

  /// No description provided for @sosHiddenSingle.
  ///
  /// In en, this message translates to:
  /// **'Hidden single'**
  String get sosHiddenSingle;

  /// No description provided for @sosXWing.
  ///
  /// In en, this message translates to:
  /// **'X-Wing'**
  String get sosXWing;

  /// No description provided for @sosNone.
  ///
  /// In en, this message translates to:
  /// **'No technique found: the advanced ones are not implemented (or the grid is stuck)'**
  String get sosNone;

  /// No description provided for @sosClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sosClose;

  /// No description provided for @sosNakedSingleText.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {col}: after looking at its row, column and box only {value} can go there.'**
  String sosNakedSingleText(int row, int col, int value);

  /// No description provided for @sosHiddenSingleRowText.
  ///
  /// In en, this message translates to:
  /// **'In row {index} the digit {value} has a single place: row {row}, column {col}.'**
  String sosHiddenSingleRowText(int index, int value, int row, int col);

  /// No description provided for @sosHiddenSingleColumnText.
  ///
  /// In en, this message translates to:
  /// **'In column {index} the digit {value} has a single place: row {row}, column {col}.'**
  String sosHiddenSingleColumnText(int index, int value, int row, int col);

  /// No description provided for @sosHiddenSingleBoxText.
  ///
  /// In en, this message translates to:
  /// **'In box {index} the digit {value} has a single place: row {row}, column {col}.'**
  String sosHiddenSingleBoxText(int index, int value, int row, int col);

  /// No description provided for @sosXWingRowsText.
  ///
  /// In en, this message translates to:
  /// **'X-Wing on {value}: in rows {first} and {second} it can only go in columns {col1} and {col2}, so it can be removed from those two columns in the other rows ({count} cells).'**
  String sosXWingRowsText(
    int value,
    int first,
    int second,
    int col1,
    int col2,
    int count,
  );

  /// No description provided for @sosXWingColumnsText.
  ///
  /// In en, this message translates to:
  /// **'X-Wing on {value}: in columns {first} and {second} it can only go in rows {row1} and {row2}, so it can be removed from those two rows in the other columns ({count} cells).'**
  String sosXWingColumnsText(
    int value,
    int first,
    int second,
    int row1,
    int row2,
    int count,
  );

  /// No description provided for @sosUnitRow.
  ///
  /// In en, this message translates to:
  /// **'row {index}'**
  String sosUnitRow(int index);

  /// No description provided for @sosUnitColumn.
  ///
  /// In en, this message translates to:
  /// **'column {index}'**
  String sosUnitColumn(int index);

  /// No description provided for @sosUnitBox.
  ///
  /// In en, this message translates to:
  /// **'box {index}'**
  String sosUnitBox(int index);

  /// No description provided for @sosLockedPointingText.
  ///
  /// In en, this message translates to:
  /// **'In {box} the digit {value} can only go on {line}: remove it from the rest of {line} ({count} candidates).'**
  String sosLockedPointingText(String box, String line, int value, int count);

  /// No description provided for @sosLockedClaimingText.
  ///
  /// In en, this message translates to:
  /// **'In {line} the digit {value} can only go inside {box}: remove it from the rest of {box} ({count} candidates).'**
  String sosLockedClaimingText(String box, String line, int value, int count);

  /// No description provided for @sosNakedSubsetText.
  ///
  /// In en, this message translates to:
  /// **'Cells {cells} in {unit} contain only {digits}: remove them from the other cells of {unit} ({count} candidates).'**
  String sosNakedSubsetText(
    int count,
    String cells,
    String unit,
    String digits,
  );

  /// No description provided for @sosHiddenSubsetText.
  ///
  /// In en, this message translates to:
  /// **'In {unit} the digits {digits} can only go in cells {cells}: remove the other candidates from those cells ({count} candidates).'**
  String sosHiddenSubsetText(
    int count,
    String cells,
    String unit,
    String digits,
  );

  /// No description provided for @sosXYWingText.
  ///
  /// In en, this message translates to:
  /// **'XY-Wing: the pivot {pivot} holds {digits}, {first} and {second} complete it, so {value} can be removed from {count} cells that see both.'**
  String sosXYWingText(
    int value,
    int count,
    String digits,
    String pivot,
    String first,
    String second,
  );

  /// No description provided for @sosSwordfishText.
  ///
  /// In en, this message translates to:
  /// **'Swordfish on {value}: it only fits in three lines {lines}, so remove it from those lines elsewhere ({count} cells).'**
  String sosSwordfishText(int value, int count, String lines);

  /// No description provided for @sosLockedCandidates.
  ///
  /// In en, this message translates to:
  /// **'Locked candidates'**
  String get sosLockedCandidates;

  /// No description provided for @sosNakedPairTitle.
  ///
  /// In en, this message translates to:
  /// **'Naked pair'**
  String get sosNakedPairTitle;

  /// No description provided for @sosHiddenPairTitle.
  ///
  /// In en, this message translates to:
  /// **'Hidden pair'**
  String get sosHiddenPairTitle;

  /// No description provided for @sosNakedTripleTitle.
  ///
  /// In en, this message translates to:
  /// **'Naked triple'**
  String get sosNakedTripleTitle;

  /// No description provided for @sosHiddenTripleTitle.
  ///
  /// In en, this message translates to:
  /// **'Hidden triple'**
  String get sosHiddenTripleTitle;

  /// No description provided for @sosXYWingTitle.
  ///
  /// In en, this message translates to:
  /// **'XY-Wing'**
  String get sosXYWingTitle;

  /// No description provided for @sosSwordfishTitle.
  ///
  /// In en, this message translates to:
  /// **'Swordfish'**
  String get sosSwordfishTitle;

  /// No description provided for @sosSkyscraperTitle.
  ///
  /// In en, this message translates to:
  /// **'Skyscraper'**
  String get sosSkyscraperTitle;

  /// No description provided for @sosSkyscraperText.
  ///
  /// In en, this message translates to:
  /// **'Skyscraper on {value}: in {first} and {second} it has two places and they share one, so it can be removed from the cells that see both free ends ({count} candidates).'**
  String sosSkyscraperText(int value, String first, String second, int count);

  /// No description provided for @sosEmptyRectangleTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty rectangle'**
  String get sosEmptyRectangleTitle;

  /// No description provided for @sosEmptyRectangleText.
  ///
  /// In en, this message translates to:
  /// **'Empty rectangle on {value} in {box}: with the pairs on its row and column it can be removed from {count} cells.'**
  String sosEmptyRectangleText(int value, String box, int count);

  /// No description provided for @sosWWingTitle.
  ///
  /// In en, this message translates to:
  /// **'W-Wing'**
  String get sosWWingTitle;

  /// No description provided for @sosWWingText.
  ///
  /// In en, this message translates to:
  /// **'W-Wing: cells {first} and {second} both hold {digits}, linked by the pair of {value}; {removed} can be removed from {count} cells that see both.'**
  String sosWWingText(
    String first,
    String second,
    String digits,
    int value,
    int removed,
    int count,
  );

  /// No description provided for @sosColoringTitle.
  ///
  /// In en, this message translates to:
  /// **'Simple coloring'**
  String get sosColoringTitle;

  /// No description provided for @sosColoringText.
  ///
  /// In en, this message translates to:
  /// **'Simple coloring on {value}: the chain of {count} cells shows that one colour cannot be true, so remove {value} from those cells ({count} candidates).'**
  String sosColoringText(int value, int count);

  /// No description provided for @sosUniqueRectangleTitle.
  ///
  /// In en, this message translates to:
  /// **'Unique rectangle'**
  String get sosUniqueRectangleTitle;

  /// No description provided for @sosUniqueRectangleText.
  ///
  /// In en, this message translates to:
  /// **'Unique rectangle on {digits}: the cells {cells} would allow two solutions, so {removed} cannot be in {target}.'**
  String sosUniqueRectangleText(
    String digits,
    String cells,
    String removed,
    String target,
  );

  /// No description provided for @sosXYChainTitle.
  ///
  /// In en, this message translates to:
  /// **'XY-Chain'**
  String get sosXYChainTitle;

  /// No description provided for @sosXYChainText.
  ///
  /// In en, this message translates to:
  /// **'XY-Chain on {value}: the chain {cells} links its two ends, so {value} can be removed from {count} cells that see both.'**
  String sosXYChainText(int value, String cells, int count);

  /// No description provided for @showCandidates.
  ///
  /// In en, this message translates to:
  /// **'Show candidates'**
  String get showCandidates;

  /// No description provided for @sosCandidates.
  ///
  /// In en, this message translates to:
  /// **'Candidates used: {cells}'**
  String sosCandidates(String cells);

  /// No description provided for @sosPlacement.
  ///
  /// In en, this message translates to:
  /// **'Place {value} in {cell}.'**
  String sosPlacement(int value, String cell);

  /// No description provided for @sosEliminations.
  ///
  /// In en, this message translates to:
  /// **'Remove: {list}.'**
  String sosEliminations(String list);

  /// No description provided for @deleteSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this saved game?'**
  String get deleteSavedTitle;

  /// No description provided for @deleteSavedConfirm.
  ///
  /// In en, this message translates to:
  /// **'The game will be removed from the list. This cannot be undone.'**
  String get deleteSavedConfirm;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
