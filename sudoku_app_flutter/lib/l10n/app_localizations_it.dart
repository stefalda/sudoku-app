// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get resetGame => 'Ricomincia il gioco';

  @override
  String get newGame => 'Nuova partita';

  @override
  String get saveForLater => 'Salva per dopo';

  @override
  String get resumeSaved => 'Riprendi partita salvata';

  @override
  String get difficulty => 'Difficoltà';

  @override
  String get errors => 'Errori';

  @override
  String get delete => 'Cancella';

  @override
  String get editMode => 'Modalità modifica on/off';

  @override
  String get hints => 'Suggerimenti';

  @override
  String get hintsTitle =>
      'Inserisci il valore corretto nella casella selezionata';

  @override
  String get language => 'Lingua';

  @override
  String get languageSystem => 'Sistema';

  @override
  String get levelEasy => 'Facile';

  @override
  String get levelMedium => 'Medio';

  @override
  String get levelHard => 'Difficile';

  @override
  String get levelVeryHard => 'Molto difficile';

  @override
  String get levelExpert => 'Esperto';

  @override
  String get congratulations => 'Congratulazioni!';

  @override
  String get sudokuCompleted => 'Hai completato il sudoku';

  @override
  String get newGameTitle => 'Scegli un livello';

  @override
  String get cancel => 'Annulla';

  @override
  String get ok => 'OK';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get leaderboard => 'Classifica';

  @override
  String get leaderboardEmpty => 'Nessuna partita giocata';

  @override
  String get insertPuzzle => 'Inserisci schema';

  @override
  String get paste => 'Incolla';

  @override
  String get clear => 'Pulisci';

  @override
  String get play => 'Gioca';

  @override
  String get photo => 'Foto';

  @override
  String get puzzleEmpty => 'Inserisci almeno una cifra';

  @override
  String get puzzleNotSolvable => 'Questo schema non ha soluzione';

  @override
  String get puzzleNotUnique => 'Questo schema ha più di una soluzione';

  @override
  String get levelCustom => 'Personalizzato';

  @override
  String get ocrReview =>
      'Controlla le cifre riconosciute confrontandole con la foto';

  @override
  String get ocrFailed =>
      'Non riesco a leggere lo schema: inquadra un solo schema, dritto, oppure inseriscilo a mano';

  @override
  String get movePhoto => 'Sposta e ingrandisci la foto';

  @override
  String get photoOpacity => 'Trasparenza foto';

  @override
  String get readGrid => 'Rileggi la griglia';

  @override
  String ocrFailedCount(int count) {
    return 'Non riesco a leggere lo schema ($count cifre trovate): inquadra un solo schema, dritto, oppure inseriscilo a mano';
  }

  @override
  String get undo => 'Annulla mossa';

  @override
  String get check => 'Verifica';

  @override
  String get checkCorrect => 'Fin qui è tutto corretto';

  @override
  String get checkWrong => 'C\'è almeno un errore';

  @override
  String get savedGames => 'Partite salvate';

  @override
  String get noSavedGames => 'Nessuna partita salvata';

  @override
  String get savedGamesTitle => 'Partite salvate';

  @override
  String get resume => 'Riprendi';

  @override
  String get deleteSaved => 'Elimina';

  @override
  String get more => 'Altro';

  @override
  String get difficultyAuto => 'Automatica';

  @override
  String get sos => 'SOS';

  @override
  String get sosTitle => 'Una tecnica per questa griglia';

  @override
  String get sosNakedSingle => 'Cifra singola';

  @override
  String get sosHiddenSingle => 'Cifra nascosta';

  @override
  String get sosXWing => 'X-Wing';

  @override
  String get sosNone =>
      'Nessuna tecnica trovata: quelle avanzate non sono implementate (o la griglia è bloccata)';

  @override
  String get sosClose => 'Chiudi';

  @override
  String sosNakedSingleText(int row, int col, int value) {
    return 'Riga $row, colonna $col: guardando la sua riga, colonna e settore lì può andare solo il $value.';
  }

  @override
  String sosHiddenSingleRowText(int index, int value, int row, int col) {
    return 'Nella riga $index la cifra $value ha un solo posto: riga $row, colonna $col.';
  }

  @override
  String sosHiddenSingleColumnText(int index, int value, int row, int col) {
    return 'Nella colonna $index la cifra $value ha un solo posto: riga $row, colonna $col.';
  }

  @override
  String sosHiddenSingleBoxText(int index, int value, int row, int col) {
    return 'Nel settore $index la cifra $value ha un solo posto: riga $row, colonna $col.';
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
    return 'X-Wing sul $value: nelle righe $first e $second può stare solo nelle colonne $col1 e $col2, quindi va eliminato da quelle due colonne nelle altre righe ($count celle).';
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
    return 'X-Wing sul $value: nelle colonne $first e $second può stare solo nelle righe $row1 e $row2, quindi va eliminato da quelle due righe nelle altre colonne ($count celle).';
  }
}
