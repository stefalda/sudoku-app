# Sudoku Flutter — design

## Intent

Una versione Flutter (desktop + mobile) della app Angular in `../src`, dentro
`sudoku_app_flutter/`, autoconsistente: nessun web service, i puzzle vengono
generati in locale con il package `qqwing` scritto in `../sudoku_generator_dart`.

Perché: la app Angular dipende da `https://sudoku_generator.sfalda.com` per
generare (`generateSudokuViaWebService`) e da `sudoku` npm come fallback. In
Flutter entrambi spariscono: stessa UX, zero rete.

## Riferimento: cosa fa la app Angular

- Header "Sudoku" con 3 azioni: tema chiaro/scuro, reset, nuova partita.
- Nuova partita → dialog con 5 livelli: EASY, MEDIUM, HARD, VERY_HARD, EXPERT.
- Griglia 9x9: cella selezionata, evidenza di riga/colonna/quadrato e dei
  valori uguali; givens non modificabili e in colore diverso; valori inseriti
  in blu; celle invalide in rosso scuro.
- Inserimento: tastierino 1-9, i numeri già completati (9 occorrenze) si
  nascondono; modalità note (annotazioni 1-9 visualizzate in mini-griglia);
  cancella; suggerimento (mette il valore della soluzione e incrementa il
  contatore hints).
- Contatori: difficoltà, hints, errori. Un valore che duplica riga/colonna/
  quadrato non viene accettato: cella `invalid` + errors+1, e le note con
  quel valore vengono rimosse da riga/colonna/quadrato.
- Completamento → dialog "Congratulazioni".
- Persistenza: `localStorage["sudoku_app_state"]` con
  `{grid, solvedGrid, originalGrid, elapsedTime, errors, level}`; tema in
  `localStorage["theme"]`; lingua da `navigator.language` (en/it).

## Scelte (mie, rivedibili)

- **Livelli**: si tengono i 5 livelli per parità, mappati su qqwing come fa
  già il web service (`web app.ts`): EASY→simple, MEDIUM→easy,
  HARD→intermediate, VERY_HARD→expert, EXPERT→expert. Very Hard ed Expert
  producono la stessa difficoltà, esattamente come oggi.
- **Generazione**: `QQWing` in un `Isolate.run` (esperto può richiedere più
  tentativi), recordHistory attivo per leggere `getDifficulty()` e ripetere
  finché corrisponde al livello. Ritorna due `List<int>` (puzzle, soluzione);
  la UI costruisce le `Cell`. Isolate = niente jank e niente `setState` a metà.
- **Stato**: un `GameController extends ChangeNotifier`, iniettato per
  costruttore (niente provider/riverpod). Il generatore e lo storage sono
  iniettabili per i test.
- **Persistenza**: `shared_preferences` (unica dipendenza nuova), stesse chiavi
  e stesso JSON della versione Angular.
- **Tema**: `ThemeMode` (system/light/dark) con `ColorScheme.fromSeed`, salvato
  in prefs. Le evidenze usano `primaryContainer` (selezione) e
  `surfaceContainerHighest` (riga/colonna/quadrato/valore uguale); invalido =
  `error`; editabile = `primary`. Niente CSS variables.
- **i18n**: due mappe en/it in `lib/strings.dart`, stesse chiavi di
  `src/locale/messages.json`; lingua da `PlatformDispatcher.locale` con
  fallback `en`. Niente `intl`/ARB: 17 stringhe non giustificano il codegen.
- **Layout**: colonna centrata con larghezza massima 520: la griglia quadrata
  occupa l'altezza libera (`Expanded` + `AspectRatio`), sotto riga azioni,
  tastierino e contatori. Così il tastierino resta visibile anche in una
  finestra desktop 800x600, invece di finire sotto il bordo.
- **Differenza volontaria**: le celle fisse non sono selezionabili per
  l'inserimento (in Angular si possono sovrascrivere i givens: bug). Il
  suggerimento su una cella fissa non fa nulla.
- **Fuori scope**: web (il package qqwing usa `dart:io`), timer/punteggio,
  suoni, animazioni, validazione manuale della griglia (in Angular il metodo
  esiste ma non è raggiungibile da UI).

## Struttura

```
lib/main.dart      runApp, MaterialApp, tema, schermata
lib/strings.dart   mappe en/it
lib/game.dart      Cell, Board, Level, GameController (logica + persistenza)
lib/generator.dart Level->qqwing, generazione in isolate
lib/sudoku_grid.dart Griglia e cella (valore o note)
lib/controls.dart  AppBar actions, riga di stato, tastierino, dialoghi
test/game_test.dart    logica pura con generatore finto
test/widget_test.dart  interazione: selezione, inserimento, note, hints, tema
```

## Verifica

- `flutter analyze` pulito, `flutter test` verde.
- `flutter build macos --debug` compila (prova che il target desktop regge).
- La griglia generata è valida e unica: lo garantisce qqwing, testato nel
  package a monte.
