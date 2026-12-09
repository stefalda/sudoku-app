// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get resetGame => 'Reset game';

  @override
  String get newGame => 'New game';

  @override
  String get saveForLater => 'Save for later';

  @override
  String get resumeSaved => 'Resume saved game';

  @override
  String get difficulty => 'Difficulty';

  @override
  String get errors => 'Errors';

  @override
  String get delete => 'Delete';

  @override
  String get editMode => 'Edit mode on/off';

  @override
  String get hints => 'Hints';

  @override
  String get hintsTitle => 'Insert the right value in the selected cell';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get levelEasy => 'Easy';

  @override
  String get levelMedium => 'Medium';

  @override
  String get levelHard => 'Hard';

  @override
  String get levelVeryHard => 'Very Hard';

  @override
  String get levelExpert => 'Expert';

  @override
  String get congratulations => 'Congratulations!';

  @override
  String get sudokuCompleted => 'You\'ve completed the sudoku';

  @override
  String get newGameTitle => 'Choose a level';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get leaderboardEmpty => 'No games played yet';

  @override
  String get insertPuzzle => 'Insert puzzle';

  @override
  String get paste => 'Paste';

  @override
  String get clear => 'Clear';

  @override
  String get play => 'Play';

  @override
  String get photo => 'Photo';

  @override
  String get puzzleEmpty => 'Enter at least one digit';

  @override
  String get puzzleNotSolvable => 'This puzzle has no solution';

  @override
  String get puzzleNotUnique => 'This puzzle has more than one solution';

  @override
  String get levelCustom => 'Custom';

  @override
  String get ocrReview => 'Check the recognised digits against the photo';

  @override
  String get ocrFailed =>
      'Could not read the puzzle: frame a single grid, straight on, or type it in';

  @override
  String get movePhoto => 'Move and zoom the photo';

  @override
  String get photoOpacity => 'Photo opacity';

  @override
  String get readGrid => 'Read the grid';

  @override
  String ocrFailedCount(int count) {
    return 'Could not read the grid ($count digits found): frame a single grid, straight on, or type it in';
  }

  @override
  String get undo => 'Undo';

  @override
  String get check => 'Check';

  @override
  String get checkCorrect => 'Everything is right so far';

  @override
  String get checkWrong => 'There is at least one mistake';

  @override
  String get savedGames => 'Saved games';

  @override
  String get noSavedGames => 'No saved games';

  @override
  String get savedGamesTitle => 'Saved games';

  @override
  String get resume => 'Resume';

  @override
  String get deleteSaved => 'Delete';

  @override
  String get more => 'More';

  @override
  String get difficultyAuto => 'Automatic';

  @override
  String get sos => 'SOS';

  @override
  String get sosTitle => 'A technique for this grid';

  @override
  String get sosNakedSingle => 'Naked single';

  @override
  String get sosHiddenSingle => 'Hidden single';

  @override
  String get sosXWing => 'X-Wing';

  @override
  String get sosNone =>
      'No technique found: the advanced ones are not implemented (or the grid is stuck)';

  @override
  String get sosClose => 'Close';

  @override
  String sosNakedSingleText(int row, int col, int value) {
    return 'Row $row, column $col: after looking at its row, column and box only $value can go there.';
  }

  @override
  String sosHiddenSingleRowText(int index, int value, int row, int col) {
    return 'In row $index the digit $value has a single place: row $row, column $col.';
  }

  @override
  String sosHiddenSingleColumnText(int index, int value, int row, int col) {
    return 'In column $index the digit $value has a single place: row $row, column $col.';
  }

  @override
  String sosHiddenSingleBoxText(int index, int value, int row, int col) {
    return 'In box $index the digit $value has a single place: row $row, column $col.';
  }

  @override
  String sosXWingRowsText(
    int value,
    int first,
    int second,
    int col1,
    int col2,
    int count,
  ) {
    return 'X-Wing on $value: in rows $first and $second it can only go in columns $col1 and $col2, so it can be removed from those two columns in the other rows ($count cells).';
  }

  @override
  String sosXWingColumnsText(
    int value,
    int first,
    int second,
    int row1,
    int row2,
    int count,
  ) {
    return 'X-Wing on $value: in columns $first and $second it can only go in rows $row1 and $row2, so it can be removed from those two rows in the other columns ($count cells).';
  }

  @override
  String sosUnitRow(int index) {
    return 'row $index';
  }

  @override
  String sosUnitColumn(int index) {
    return 'column $index';
  }

  @override
  String sosUnitBox(int index) {
    return 'box $index';
  }

  @override
  String sosLockedPointingText(String box, String line, int value, int count) {
    return 'In $box the digit $value can only go on $line: remove it from the rest of $line ($count candidates).';
  }

  @override
  String sosLockedClaimingText(String box, String line, int value, int count) {
    return 'In $line the digit $value can only go inside $box: remove it from the rest of $box ($count candidates).';
  }

  @override
  String sosNakedSubsetText(
    int count,
    String cells,
    String unit,
    String digits,
  ) {
    return 'Cells $cells in $unit contain only $digits: remove them from the other cells of $unit ($count candidates).';
  }

  @override
  String sosHiddenSubsetText(
    int count,
    String cells,
    String unit,
    String digits,
  ) {
    return 'In $unit the digits $digits can only go in cells $cells: remove the other candidates from those cells ($count candidates).';
  }

  @override
  String sosXYWingText(
    int value,
    int count,
    String digits,
    String pivot,
    String first,
    String second,
  ) {
    return 'XY-Wing: the pivot $pivot holds $digits, $first and $second complete it, so $value can be removed from $count cells that see both.';
  }

  @override
  String sosSwordfishText(int value, int count, String lines) {
    return 'Swordfish on $value: it only fits in three lines $lines, so remove it from those lines elsewhere ($count cells).';
  }

  @override
  String get sosLockedCandidates => 'Locked candidates';

  @override
  String get sosNakedPairTitle => 'Naked pair';

  @override
  String get sosHiddenPairTitle => 'Hidden pair';

  @override
  String get sosNakedTripleTitle => 'Naked triple';

  @override
  String get sosHiddenTripleTitle => 'Hidden triple';

  @override
  String get sosXYWingTitle => 'XY-Wing';

  @override
  String get sosSwordfishTitle => 'Swordfish';

  @override
  String get sosSkyscraperTitle => 'Skyscraper';

  @override
  String sosSkyscraperText(int value, String first, String second, int count) {
    return 'Skyscraper on $value: in $first and $second it has two places and they share one, so it can be removed from the cells that see both free ends ($count candidates).';
  }

  @override
  String get sosEmptyRectangleTitle => 'Empty rectangle';

  @override
  String sosEmptyRectangleText(int value, String box, int count) {
    return 'Empty rectangle on $value in $box: with the pairs on its row and column it can be removed from $count cells.';
  }

  @override
  String get sosWWingTitle => 'W-Wing';

  @override
  String sosWWingText(
    String first,
    String second,
    String digits,
    int value,
    int removed,
    int count,
  ) {
    return 'W-Wing: cells $first and $second both hold $digits, linked by the pair of $value; $removed can be removed from $count cells that see both.';
  }

  @override
  String get sosColoringTitle => 'Simple coloring';

  @override
  String sosColoringText(int value, int count) {
    return 'Simple coloring on $value: the chain of $count cells shows that one colour cannot be true, so remove $value from those cells ($count candidates).';
  }

  @override
  String get sosUniqueRectangleTitle => 'Unique rectangle';

  @override
  String sosUniqueRectangleText(
    String digits,
    String cells,
    String removed,
    String target,
  ) {
    return 'Unique rectangle on $digits: the cells $cells would allow two solutions, so $removed cannot be in $target.';
  }

  @override
  String get sosXYChainTitle => 'XY-Chain';

  @override
  String sosXYChainText(int value, String cells, int count) {
    return 'XY-Chain on $value: the chain $cells links its two ends, so $value can be removed from $count cells that see both.';
  }

  @override
  String get showCandidates => 'Show candidates';

  @override
  String sosCandidates(String cells) {
    return 'Candidates used: $cells';
  }

  @override
  String sosPlacement(int value, String cell) {
    return 'Place $value in $cell.';
  }

  @override
  String sosEliminations(String list) {
    return 'Remove: $list.';
  }

  @override
  String get deleteSavedTitle => 'Delete this saved game?';

  @override
  String get deleteSavedConfirm =>
      'The game will be removed from the list. This cannot be undone.';
}
