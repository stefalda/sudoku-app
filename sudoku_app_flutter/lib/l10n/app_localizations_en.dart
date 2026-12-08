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
}
