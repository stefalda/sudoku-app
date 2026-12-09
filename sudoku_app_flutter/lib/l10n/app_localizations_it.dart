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
    return 'X-Wing sul $value: nelle righe $first e $second può stare solo nelle colonne $col1 e $col2, quindi va eliminato da quelle due colonne nelle altre righe ($count candidati).';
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
    return 'X-Wing sul $value: nelle colonne $first e $second può stare solo nelle righe $row1 e $row2, quindi va eliminato da quelle due righe nelle altre colonne ($count candidati).';
  }

  @override
  String sosUnitRow(int index) {
    return 'riga $index';
  }

  @override
  String sosUnitColumn(int index) {
    return 'colonna $index';
  }

  @override
  String sosUnitBox(int index) {
    return 'settore $index';
  }

  @override
  String sosLockedPointingText(String box, String line, int value, int count) {
    return 'Nel $box la cifra $value può stare solo sulla $line: eliminala dal resto della $line ($count candidati).';
  }

  @override
  String sosLockedClaimingText(String box, String line, int value, int count) {
    return 'Nella $line la cifra $value può stare solo dentro il $box: eliminala dal resto del $box ($count candidati).';
  }

  @override
  String sosNakedSubsetText(
    int count,
    String cells,
    String unit,
    String digits,
  ) {
    return 'Le celle $cells nella $unit contengono solo $digits: eliminali dalle altre celle della $unit ($count candidati).';
  }

  @override
  String sosHiddenSubsetText(
    int count,
    String cells,
    String unit,
    String digits,
  ) {
    return 'Nella $unit le cifre $digits possono stare solo nelle celle $cells: elimina gli altri candidati da quelle celle ($count candidati).';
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
    return 'XY-Wing: il pivot $pivot contiene $digits, $first e $second lo completano, quindi $value va eliminato da $count candidati che vedono entrambi.';
  }

  @override
  String sosSwordfishText(int value, int count, String lines) {
    return 'Swordfish sul $value: sta solo in tre linee $lines, quindi va eliminato da quelle linee altrove ($count candidati).';
  }

  @override
  String get sosLockedCandidates => 'Candidati bloccati';

  @override
  String get sosNakedPairTitle => 'Coppia nuda';

  @override
  String get sosHiddenPairTitle => 'Coppia nascosta';

  @override
  String get sosNakedTripleTitle => 'Terzetto nudo';

  @override
  String get sosHiddenTripleTitle => 'Terzetto nascosto';

  @override
  String get sosXYWingTitle => 'XY-Wing';

  @override
  String get sosSwordfishTitle => 'Swordfish';

  @override
  String get sosSkyscraperTitle => 'Skyscraper';

  @override
  String sosSkyscraperText(int value, String first, String second, int count) {
    return 'Skyscraper sul $value: nella $first e nella $second ha due posti e ne condividono uno, quindi va eliminato dalle celle che vedono entrambe le estremità libere ($count candidati).';
  }

  @override
  String get sosEmptyRectangleTitle => 'Rettangolo vuoto';

  @override
  String sosEmptyRectangleText(int value, String box, int count) {
    return 'Rettangolo vuoto sul $value nel $box: insieme alle coppie della sua riga e colonna va eliminato da $count candidati.';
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
    return 'W-Wing: le candidati $first e $second contengono entrambe $digits, collegate dalla coppia del $value; il $removed va eliminato da $count candidati che vedono entrambe.';
  }

  @override
  String get sosColoringTitle => 'Colorazione semplice';

  @override
  String sosColoringText(int value, int count) {
    return 'Colorazione semplice sul $value: la catena di $count celle mostra che un colore non può essere vero, quindi elimina il $value da quelle celle ($count candidati).';
  }

  @override
  String get sosUniqueRectangleTitle => 'Rettangolo unico';

  @override
  String sosUniqueRectangleText(
    String digits,
    String cells,
    String removed,
    String target,
  ) {
    return 'Rettangolo unico su $digits: le celle $cells permetterebbero due soluzioni, quindi $removed non può stare in $target.';
  }

  @override
  String get sosXYChainTitle => 'XY-Chain';

  @override
  String sosXYChainText(int value, String cells, int count) {
    return 'XY-Chain sul $value: la catena $cells collega le due estremità, quindi il $value va eliminato da $count candidati che vedono entrambe.';
  }

  @override
  String get showCandidates => 'Mostra candidati';

  @override
  String sosCandidates(String cells) {
    return 'Candidati considerati: $cells';
  }

  @override
  String sosPlacement(int value, String cell) {
    return 'Metti $value in $cell.';
  }

  @override
  String sosEliminations(String list) {
    return 'Elimina: $list.';
  }

  @override
  String get deleteSavedTitle => 'Eliminare questa partita salvata?';

  @override
  String get deleteSavedConfirm =>
      'La partita verrà rimossa dall\'elenco. L\'operazione non può essere annullata.';
}
