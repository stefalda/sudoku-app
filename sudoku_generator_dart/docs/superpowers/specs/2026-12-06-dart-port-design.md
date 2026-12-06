# QQWing 1.3.4 — port Dart

## Intent

Avere QQWing 1.3.4 in Dart dentro questo repo: una libreria `qqwing` usabile
dall'app Sudoku, e — se il costo resta basso — il CLI equivalente, così che i 29
test shell upstream (`qqwing-1.3.4/test/app/`) facciano da prova di equivalenza
contro `dart run bin/qqwing.dart`.

Perché: l'app ha bisogno di generazione/valutazione di puzzle con la stessa
semantica di difficoltà di QQWing, e i test upstream sono la specifica più
precisa disponibile.

## Scelte già prese (dall'utente)

- Approccio: port fedele del Java (`src/java/com/qqwing/QQWing.java` +
  `QQWingMain.java`), non riscrittura idiomatica.
- Scope: libreria ora; CLI incluso perché costa ~400 righe e abilita i test
  upstream come verifica.

## Goal

1. `lib/` espone la classe `QQWing` con API equivalente a quella Java.
2. `bin/qqwing.dart` è un drop-in del CLI: stesse opzioni, stesso testo di
   `--help`/`--about`/`--version`, stessi formati di stampa, stessi messaggi.
3. I test upstream girano verdi contro il CLI Dart; i test unitari Java/JS sono
   portati in `test/`.
4. `stats.sh` (output CSV golden) e `solve-simple.sh` (soluzione esatta)
   passano: è la prova che il solver è identico, non solo equivalente.

## Non-goal

- Multi-threading (`--threads` è accettato e ignorato: un isolate).
- API pub.dev-ready (doc, esempio, pubblicazione), CI, formattazione
  dell'intero upstream, port di `qqwing-play.js`/`qqwing-html.js`.
- Seed deterministico pubblico: il RNG è iniettabile nel costruttore per i test,
  ma non è una feature documentata.

## Anti-goal

- Divergere dalle euristiche di risoluzione, dall'ordine di scansione o dai
  valori nei log: `stats.sh` e `solve-simple.sh` fallirebbero.
- "Migliorare" il comportamento strano del Java (fallthrough nello switch delle
  simmetrie, `abs(nextInt()) % n`, CSV con virgole finali): si porta così com'è.

## Vincoli

- Dart SDK 3.13 (stable, `^3.0.0`), dipendenza dev sola: `test`.
- Pacchetto creato nella root del repo, accanto a `qqwing-1.3.4/` (che resta
  come riferimento, non viene modificato).
- Licenza GPL-2.0-or-later, header di copyright conservato nei file derivati.

## Approcci considerati

1. **Port fedele del Java** (scelto): una classe, stessi campi e metodi, nomi
   quasi identici (`getPuzzle`, `getDifficulty`, ...). Diff riga-per-riga
   verificabile contro l'originale; rischio di divergenza semantica minimo.
2. Port dal C++: stessa semantica ma struct e `int*` rendono il confronto più
   faticoso; nessun vantaggio.
3. Riscrittura idiomatica (Uint8List, enum ricchi, classi per riga/colonna/
   settore): più pulita, più codice nuovo, e i test golden diventano una
   scommessa. Scartato.

Costo: ~1.600 righe di core + ~450 di CLI + ~300 di test. Il CLI è ~20% del
totale, quindi vale la pena farlo ora.

## Come (deciso)

- `pubspec.yaml`: name `qqwing`, version `1.3.4`, sdk `^3.0.0`, dev `test`.
- `lib/qqwing.dart`: export unico.
- `lib/src/qqwing.dart`: core, port 1:1 di `QQWing.java` (costanti
  `gridSize`/`rowColSecSize`/`secGroupSize`/`boardSize`/`possibilitySize`,
  `List<int>` laddove Java usa `int[]`).
- `lib/src/enums.dart`: `Action`, `Difficulty`, `Symmetry`, `PrintStyle`,
  `LogType` (con `description`), e i loro parse/`getName` come in Java.
- `lib/src/log_item.dart`: `LogItem` con `getDescription()`/`toString()`
  identici al Java.
- `bin/qqwing.dart`: port di `QQWingMain.java` a thread singolo. `--threads`
  parse e ignora. `--difficulty any` → `UNKNOWN` (come C++/JS; il Java lo
  rifiuterebbe, ma help e docs lo promettono).
- `test/qqwing_test.dart`: port di `QQWingTest.java` e `qqwing-test.js`
  (conversioni celle), più test su puzzle noto: soluzione, unicità, difficoltà,
  `getPuzzleString` per i 4 stili.
- `test/app_test.dart`: porta i 29 test shell, invocando il CLI con
  `Process.run` su `dart run bin/qqwing.dart`. Il golden di `stats.sh` sta in
  `test/fixtures/stats-solve.csv`; `solve-simple.sh`, `--help`, `--about`,
  `--version` restano inline.
- Nuovi line: `\n` (i test shell usano `$(...)`, che li normalizza).

## Deviazioni consapevoli dal Java

Due bug presenti solo nel Java (C++ e JS sono già corretti), non riprodotti:

1. `--difficulty any` viene accettato come `UNKNOWN`. In Java `Difficulty.get`
   fa `valueOf("ANY")` e restituisce `null`, contraddicendo help e docs.
2. `getRandomSymmetry()` Java usa `values[(nextInt() % (len-1)) + 1]`, che può
   restituire `RANDOM`; `generatePuzzleSymmetry` non lo gestisce e genera un
   puzzle asimmetrico. Il port sceglie sempre una delle quattro simmetrie reali
   (`_symmetries`), come `rand()%4` nel C++.

Il resto (incluso il fallthrough dello switch, ora esplicito) è port fedele.

## Aperto per l'implementatore

- Se una differenza tra Java e C++/JS emerge durante il port (es. gestione
  errori di `setPuzzle`), seguire il Java salvo dove i test upstream dicono
  altro: i test vincono.
- Dove la traduzione diretta sarebbe illegale in Dart (es. `for` con
  condizione di uscita), riscrivere il ciclo mantenendo l'ordine di scansione.
