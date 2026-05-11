# Radial Time Picker — Specifica

## Obiettivo
Widget Flutter per selezionare una fascia oraria per un appuntamento, come alternativa ai calendari tradizionali. Deve:

- Mostrare una scala oraria (di default 06–21), con label ogni 2 ore.
- Visualizzare fasce già occupate (input) e consentire selezione solo sugli spazi liberi.
- Creare una selezione “ad arco” che compare solo dopo tap in un’area libera e che può essere ridimensionata trascinando i due handle.
- Esportare verso il padre la selezione come DateTime start/end.

## Intervista (decisioni e vincoli)

### Selezione (UX core)
- (1.1) Tap su spazio libero: crea una finestra di default di 60 minuti, clampata dentro il gap libero.
- (1.2) Durata massima: 60 minuti.
- (1.3) Nessun massimo selezionabile oltre il default, ma non si può superare la mezzanotte (vincolo soddisfatto configurando `dayEndHour` fino a 24).
- (1.4) Snap: uguale per tap e drag.
- (1.5) Trascinamento contro un evento occupato: si ferma sul bordo.

### Eventi occupati (input)
- (2.1) Possono esserci sovrapposizioni.
- (2.2) Visualizzazione: merge visivo in un solo arco “busy”; sulle porzioni sovrapposte disegnare riempimento a linee oblique; tap mostra lista eventi in quel range.
- (2.3) Eventi oltre finestra (es. prima delle 06 o dopo le 21): prevedere in futuro rotazione ghiera; per ora non implementare.
- (2.4) Eventi che attraversano la mezzanotte: non devono esistere.
- (2.5) Campi aggiuntivi per evento: aggiungere `id`, `color` opzionale, `isTentative`, `isPrivate`.

### Tap su occupato (dettagli)
- (3.1) UI dettagli: bottom sheet.
- (3.2) Contenuto: icona + descrizione + orario + durata. L’apertura dettaglio è gestita dal padre tramite callback (quando fornita).
- (3.3) Se più eventi: lista ordinata per start time.
- (3.4) Callback verso padre.

Scelta aggiuntiva:
- Tap su busy: include eventi dell’intero segmento “unito” su cui si è tappato.

### Navigazione data
- (4.1) Range date configurabile in input; default non limitare.
- (4.2) Possibilità di disabilitare date tramite predicate; controlli disabilitati se non selezionabili.
- (4.3) Label in alto include anche il mese (italiano).

### Output ed eventi
- (5.1) Oltre a `onChanged` live, esporre anche `onChangeEnd`.
- (5.2) Se non esiste alcun gap libero >= 30m: mostrare “Nessuna disponibilità” e disabilitare interazione.
- (5.3) Per ora no selezione fuori 06–21, ma rendere range ore configurabile (start/end).

### Localizzazione, accessibilità, qualità
- (6.1) Per ora solo italiano.
- (6.2) Accessibilità: maniglie con azioni reader; step accessibile ±30 minuti.
- (6.3) Contrasto: garantire almeno per testo centrale.
- (7.1) Progettare per ~50 eventi/giorno.
- (7.2) Solo widget test (no golden).

### Regole su intervalli, segmenti e snap
- (Intervalli) “Misto”: interpretazione operativa:
  - Segmenti busy: trattati come [start,end) e segmenti contigui (fine==inizio) restano separati.
  - Overlap: solo se durata > 0 minuti.
- (Snap tap) Start+End snap (con durata multipla di 15 minuti).
- (Tratteggio overlap) 45° largo (step più ampio).

## API pubblica (proposta)

### Input
- `occupiedSections: List<OccupiedSection>`
  - `id: String`
  - `start: DateTime` (locale)
  - `end: DateTime` (locale)
  - `icon: IconData`
  - `description: String`
  - `color: Color?`
  - `isTentative: bool`
  - `isPrivate: bool`

### Output
- `onChanged(SelectedRange?)` live durante drag e alla creazione.
- `onChangeEnd(SelectedRange?)` a fine drag e dopo creazione.

### Callback dettagli occupato
- `onBusySegmentTap(SelectedRange range, List<OccupiedSection> sections)`
  - Se presente: il padre gestisce la navigazione/apertura dettaglio.
  - Se assente: il widget mostra bottom sheet di default con lista eventi; sul tap di un item usa `onOccupiedSectionTap` (se presente).

### Configurazioni
- `dayStartHour` (default 6)
- `dayEndHour` (default 21; max 24)
- `minDate`/`maxDate` opzionali
- `isDateEnabled(DateTime)` opzionale

## Comportamento UI
- Selezione assente:
  - Se c’è disponibilità: testo centrale “Tocca una fascia libera”.
  - Se non c’è disponibilità: testo centrale “Nessuna disponibilità” e selezione disabilitata.
- Tap su free:
  - Crea finestra 60m (o minore se gap più corto), clampata nel gap, snap 15’.
- Drag handle:
  - Snap 15’, min 30m, clamp dentro gap.
  - Accessibilità: step ±30m tramite Semantics.
- Busy:
  - Un unico arco busy + tratteggio sulle porzioni overlap.
  - Tap: lista eventi del segmento busy (o callback padre).

## Non-obiettivi (per ora)
- Rotazione della ghiera per “scorrere” la finestra visibile.
- Eventi che attraversano la mezzanotte.
- Golden tests.

## Integrazioni future
- Rotazione globale della ghiera per spostare la finestra visualizzabile oltre 06–21.
- Personalizzazione completa delle stringhe (i18n) e miglioramenti accessibilità/contrasto su tutta la palette.
