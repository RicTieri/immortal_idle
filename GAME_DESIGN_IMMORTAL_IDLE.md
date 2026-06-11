# GAME DESIGN — Via dell’Immortale

Documento guida per lo sviluppo di un idle game leggero in Flutter ispirato alla cultura daoista, alla coltivazione interiore e al tema dell’immortalità.

> Obiettivo del documento: mantenere una direzione chiara durante lo sviluppo, evitare feature casuali e costruire prima un MVP solido.

---

## 1. Visione del gioco

**Via dell’Immortale** è un idle game minimalista in cui il giocatore interpreta un mortale che intraprende il cammino della coltivazione interiore per raggiungere l’immortalità spirituale.

Il gioco non deve sembrare un classico RPG basato solo su combattimento, danno e loot. Il centro dell’esperienza è:

- accumulare Qi;
- raffinare corpo, energia e spirito;
- mantenere equilibrio tra Yin e Yang;
- superare tribolazioni interiori e celesti;
- ascendere progressivamente verso stati sempre più elevati di esistenza.

Il tono deve essere calmo, mistico, elegante e meditativo.

---

## 2. Pillar di design

### 2.1 Idle meditativo

Il gioco deve funzionare anche quando il giocatore non è attivo. La crescita avviene lentamente, come una pratica spirituale.

Il giocatore torna nel gioco e trova:

- Qi accumulato;
- progressi di meditazione;
- possibili intuizioni;
- eventi o anomalie generate dal tempo trascorso.

### 2.2 Equilibrio prima della potenza

Non basta generare più risorse. Il giocatore deve mantenere stabilità.

Un personaggio molto potente ma instabile fallisce i breakthrough. Un personaggio equilibrato progredisce meglio.

Metriche principali:

- Potenza;
- Stabilità;
- Armonia;
- Comprensione.

### 2.3 Wu-Wei come meccanica

Il concetto di **Wu-Wei**, cioè azione non forzata o non-agire, diventa una meccanica distintiva.

Il gioco non deve premiare solo il click compulsivo. Deve premiare anche l’attesa, il ritmo naturale e la non-interferenza.

Esempio:

- Forzare la meditazione aumenta temporaneamente il Qi ma riduce stabilità.
- Lasciare fluire la pratica aumenta lentamente armonia e bonus permanenti.

### 2.4 Progressione infinita ma leggibile

Il giocatore deve sempre sapere:

- dove si trova;
- qual è il prossimo obiettivo;
- quali risorse gli mancano;
- quanto è vicino al breakthrough;
- quale beneficio otterrà dopo l’ascensione.

---

## 3. Fantasia principale

Il giocatore inizia come un comune mortale ai piedi di una montagna sacra.

Durante una notte di tempesta trova un frammento di giada inciso con una frase incompleta:

> “Chi segue la Via non cerca l’immortalità. La lascia accadere.”

Da quel momento inizia la coltivazione.

Il percorso non è militare, eroico o aggressivo. È un percorso di trasformazione:

```text
Corpo mortale → respiro interno → dantian risvegliato → spirito luminoso → unione con il Dao → immortalità
```

---

## 4. Core loop

Il loop principale deve essere molto semplice.

```text
Medita → genera Qi → acquista upgrade → aumenta stabilità → tenta breakthrough → sblocca nuovo regno → continua
```

Versione più completa:

```text
1. Il tempo genera Qi.
2. Il giocatore spende Qi per tecniche e raffinamenti.
3. I raffinamenti aumentano produzione, capacità e stabilità.
4. Quando raggiunge i requisiti, può tentare un breakthrough.
5. Il breakthrough sblocca un nuovo regno.
6. Dopo vari regni, il giocatore può ascendere.
7. L’ascensione resetta parte del progresso e concede Dao Insight permanente.
```

---

## 5. Risorse principali

Per l’MVP bisogna usare poche risorse.

### 5.1 Qi

Valuta principale.

Uso:

- comprare upgrade;
- tentare breakthrough;
- alimentare tecniche;
- aumentare capacità del Dantian.

Proprietà:

- cresce automaticamente;
- ha una capacità massima;
- ha produzione al secondo;
- viene generato anche offline.

### 5.2 Jing

Essenza fisica.

Uso:

- aumentare vitalità;
- migliorare la stabilità del corpo;
- ridurre i danni da tribolazione;
- supportare breakthrough fisici.

Nell’MVP può essere introdotto dopo il primo regno.

### 5.3 Shen

Spirito/coscienza.

Uso:

- aumentare probabilità di breakthrough;
- proteggere dai demoni del cuore;
- sbloccare intuizioni;
- generare Dao Insight nelle fasi avanzate.

Nell’MVP può essere introdotto dopo il secondo regno.

### 5.4 Dao Insight

Valuta prestige.

Uso:

- bonus permanenti;
- sblocco di sistemi avanzati;
- miglioramento della produzione globale;
- riduzione delle penalità da fallimento.

Si ottiene tramite ascensione.

### 5.5 Yin e Yang

Non sono due valute classiche, ma due valori di equilibrio.

Esempio:

```text
Yin: 52
Yang: 48
Armonia: 96%
```

Più Yin e Yang sono vicini, maggiore è l’armonia.

Effetti:

- armonia alta: bonus produzione, breakthrough più sicuri;
- armonia bassa: penalità produzione, maggiore rischio fallimento.

---

## 6. Statistiche derivate

### 6.1 Qi per secondo

Produzione base del gioco.

Formula iniziale semplice:

```text
qiPerSecond = baseQi * realmMultiplier * techniqueMultiplier * harmonyMultiplier
```

### 6.2 Capacità Qi

Limite massimo di Qi accumulabile.

Serve per impedire progressi troppo rapidi e rendere utili gli upgrade del Dantian.

### 6.3 Stabilità

Rappresenta quanto il personaggio è pronto a gestire potere spirituale.

Influenza:

- probabilità di breakthrough;
- perdita di risorse in caso di fallimento;
- resistenza alle tribolazioni.

### 6.4 Armonia

Derivata da Yin e Yang.

Formula semplice:

```text
harmony = 100 - abs(yin - yang)
```

Se Yin e Yang vanno da 0 a 100 e la loro somma deve idealmente rimanere 100, questa formula è facile da leggere.

Esempi:

```text
Yin 50 / Yang 50 → Armonia 100%
Yin 60 / Yang 40 → Armonia 80%
Yin 80 / Yang 20 → Armonia 40%
```

### 6.5 Probabilità di breakthrough

Formula MVP:

```text
successChance = baseChance + stabilityBonus + harmonyBonus + shenBonus - realmPenalty
```

Esempio:

```text
baseChance: 40%
stabilityBonus: +15%
harmonyBonus: +20%
shenBonus: +5%
realmPenalty: -10%

successChance = 70%
```

---

## 7. Regni di coltivazione

La progressione è divisa in regni. Ogni regno può avere più stadi interni.

Esempio:

```text
Corpo Mortale I
Corpo Mortale II
Corpo Mortale III
Breakthrough
Respiro Interno I
Respiro Interno II
Respiro Interno III
Breakthrough
```

### 7.1 Lista regni proposta

| Ordine | Regno | Tema | Sistema sbloccato |
|---:|---|---|---|
| 1 | Corpo Mortale | sopravvivenza, respiro, disciplina | Qi base |
| 2 | Respiro Interno | controllo del respiro | Yin/Yang |
| 3 | Dantian Risvegliato | accumulo energetico | capacità Qi |
| 4 | Meridiani Aperti | flusso energetico | tecniche passive |
| 5 | Midollo Purificato | trasformazione fisica | Jing |
| 6 | Cuore Quieto | stabilità emotiva | tribolazioni interiori |
| 7 | Spirito Luminoso | crescita della coscienza | Shen |
| 8 | Vuoto Interiore | distacco e silenzio | Wu-Wei avanzato |
| 9 | Unione con il Dao | quasi immortalità | ascensione |
| 10 | Xian | immortalità trascendente | prestige superiore |

Per l’MVP usare solo i primi 3 regni.

---

## 8. Breakthrough

Il breakthrough è il momento di passaggio tra uno stadio o un regno e il successivo.

### 8.1 Requisiti

Ogni breakthrough può richiedere:

- Qi minimo;
- stabilità minima;
- armonia minima;
- eventuale Jing o Shen;
- eventuale tecnica sbloccata.

Esempio:

```text
Breakthrough: Corpo Mortale III → Respiro Interno I

Requisiti:
- Qi: 1.000
- Stabilità: 40
- Armonia: 60%
```

### 8.2 Esito

Possibili esiti:

| Esito | Effetto |
|---|---|
| Successo | nuovo stadio/regno |
| Fallimento lieve | perdita parziale di Qi |
| Fallimento profondo | perdita Qi + stabilità |
| Illuminazione inattesa | successo + bonus raro |

Per l’MVP usare solo successo/fallimento lieve.

### 8.3 Fallimento non punitivo

Il fallimento non deve far abbandonare il gioco.

Regola consigliata:

```text
Ogni fallimento aumenta leggermente la probabilità del prossimo tentativo.
```

Esempio:

```text
failureBonus += 5%
```

---

## 9. Ascensione / Prestige

Quando il giocatore raggiunge un certo regno, può scegliere il **Ritorno al Dao**.

### 9.1 Effetto

Il giocatore perde:

- Qi;
- Jing;
- Shen;
- tecniche comuni;
- regno attuale.

Il giocatore mantiene:

- Dao Insight;
- bonus permanenti;
- statistiche storiche;
- alcuni sblocchi di sistema.

### 9.2 Dao Insight

Calcolo semplice:

```text
daoInsightGained = floor(highestRealmReached * log10(totalQiGenerated + 1))
```

Per l’MVP si può usare una formula più semplice:

```text
daoInsightGained = highestRealmReached
```

### 9.3 Upgrade prestige

| Upgrade | Effetto |
|---|---|
| Memoria delle Vite Passate | +10% produzione Qi permanente |
| Radice Spirituale | +5% chance breakthrough |
| Corpo Immortale | -10% penalità fallimento |
| Silenzio Profondo | +20% produzione offline |
| Comprensione del Vuoto | +10% Dao Insight guadagnato |

---

## 10. Tecniche

Le tecniche sono upgrade acquistabili con Qi o altre risorse.

### 10.1 Tecniche MVP

| Tecnica | Costo iniziale | Effetto |
|---|---:|---|
| Respiro Lento | 10 Qi | +1 Qi/sec |
| Postura Radicata | 25 Qi | +10 capacità Qi |
| Dantian Calmo | 100 Qi | +10% produzione Qi |
| Silenzio della Montagna | 250 Qi | +30 min produzione offline massima |
| Meridiani Sottili | 500 Qi | +5% chance breakthrough |

### 10.2 Costo scaling

Formula semplice:

```text
nextCost = baseCost * pow(1.18, level)
```

Per upgrade più forti:

```text
nextCost = baseCost * pow(1.35, level)
```

### 10.3 Categorie future

- Tecniche del corpo;
- Tecniche del respiro;
- Tecniche del Dantian;
- Tecniche dello spirito;
- Tecniche del vuoto;
- Tecniche alchemiche.

---

## 11. Yin/Yang

Sistema da introdurre presto perché rende il gioco diverso da un idle classico.

### 11.1 Come cambiano

Azioni diverse modificano Yin e Yang.

Esempi:

| Azione | Effetto |
|---|---|
| Meditazione silenziosa | +Yin |
| Respiro vigoroso | +Yang |
| Studio dei testi | +Yin leggero, +Shen |
| Allenamento del corpo | +Yang, +Jing |
| Riposo profondo | riequilibra lentamente |
| Wu-Wei | avvicina Yin e Yang |

### 11.2 Bonus armonia

| Armonia | Effetto |
|---:|---|
| 90-100% | +25% Qi/sec, +15% breakthrough |
| 70-89% | +10% Qi/sec |
| 50-69% | nessun bonus |
| 30-49% | -10% Qi/sec |
| 0-29% | -25% Qi/sec, +rischio fallimento |

---

## 12. Wuxing — Cinque Movimenti

Sistema avanzato, non necessario nell’MVP.

Le cinque fasi:

- Legno;
- Fuoco;
- Terra;
- Metallo;
- Acqua.

### 12.1 Funzione

Ogni fase può diventare una specializzazione.

| Fase | Identità gameplay | Bonus |
|---|---|---|
| Legno | crescita, erbe, rigenerazione | più risorse naturali |
| Fuoco | intensità, velocità, rischio | progressione rapida |
| Terra | stabilità, difesa, radicamento | breakthrough più sicuri |
| Metallo | disciplina, efficienza | upgrade meno costosi |
| Acqua | profondità, meditazione, offline | migliori guadagni idle |

### 12.2 Ciclo generativo

```text
Legno → Fuoco → Terra → Metallo → Acqua → Legno
```

### 12.3 Ciclo di controllo

```text
Legno controlla Terra
Terra controlla Acqua
Acqua controlla Fuoco
Fuoco controlla Metallo
Metallo controlla Legno
```

Nel gioco questi cicli possono influenzare build e sinergie.

---

## 13. Tribolazioni

Le tribolazioni sono prove che appaiono durante i breakthrough importanti.

### 13.1 Tipi

| Tribolazione | Testa | Effetto |
|---|---|---|
| Fulmine Celeste | corpo/stabilità | richiede Jing o difesa |
| Demone del Cuore | Shen | richiede spirito alto |
| Siccità del Qi | produzione | riduce Qi/sec temporaneamente |
| Illusione del Desiderio | karma/armonia | sbilancia Yin/Yang |
| Vuoto Silenzioso | Wu-Wei | premia attesa e non-azione |

### 13.2 MVP

Per la prima versione, introdurre solo una tribolazione astratta:

```text
Tribolazione del Respiro
```

Effetto:

- appare al primo cambio di regno;
- richiede Qi + stabilità;
- ha probabilità di successo;
- se fallisce, perde Qi ma aumenta il bonus tentativo successivo.

---

## 14. Alchimia

Sistema futuro.

### 14.1 Alchimia interiore

Conversioni:

```text
Jing → Qi
Qi → Shen
Shen → Dao Insight
```

### 14.2 Alchimia esteriore

Risorse future:

- erbe spirituali;
- cinnabro;
- giada;
- rugiada lunare;
- radice di ginseng antico.

Oggetti:

| Pillola | Effetto |
|---|---|
| Pillola del Respiro Quieto | +10% breakthrough |
| Pillola della Stabilità | +20 stabilità temporanea |
| Elisir del Dantian | +capacità Qi |
| Rugiada del Vuoto | riequilibra Yin/Yang |

---

## 15. Karma ed eventi

Sistema futuro.

Il karma può essere una risorsa morale/evento, non necessariamente “buono/cattivo”.

### 15.1 Eventi casuali

Esempi:

```text
Un vecchio eremita appare vicino alla tua capanna.
Una gru bianca si posa accanto allo stagno.
La pioggia cade per sette giorni.
Un mercante vende un frammento di giada.
Durante la notte senti il tuo respiro fondersi con il vento.
```

Ogni evento offre scelta:

| Scelta | Effetto |
|---|---|
| Accogli | +Karma, possibile ricompensa |
| Ignora | +Wu-Wei, nessun rischio |
| Forza | +risorsa immediata, -armonia |

---

## 16. Schermate principali

### 16.1 Home

Contiene lo stato generale.

Elementi:

- nome cultivator;
- regno attuale;
- stadio attuale;
- Qi attuale / capacità Qi;
- Qi/sec;
- Yin/Yang;
- armonia;
- stabilità;
- pulsanti principali.

Layout testuale:

```text
Via dell’Immortale

Regno: Corpo Mortale II
Qi: 240 / 500
Qi/sec: 3.2
Yin/Yang: 51 / 49
Armonia: 98%
Stabilità: 42

[Medita]
[Raffina]
[Breakthrough]
```

### 16.2 Tecniche

Lista upgrade.

Ogni card mostra:

- nome;
- descrizione;
- livello;
- costo;
- effetto;
- bottone acquista.

### 16.3 Breakthrough

Mostra:

- regno attuale;
- prossimo regno;
- requisiti;
- probabilità successo;
- rischi;
- bottone tentativo.

### 16.4 Ascensione

Sbloccata più avanti.

Mostra:

- progresso vita attuale;
- Dao Insight ottenibile;
- bonus permanenti;
- bottone Ritorno al Dao.

### 16.5 Archivio

Futuro.

Contiene:

- testi sbloccati;
- lore;
- tecniche antiche;
- descrizione dei regni;
- cronologia ascensioni.

---

## 17. Direzione estetica

Stile consigliato:

```text
minimalista
bianco / nero / grigi
calligrafia
montagne a inchiostro
pergamena chiara
molto spazio vuoto
animazioni lente
```

### 17.1 Colori

Palette iniziale:

```text
Background: #F4F1EA
Text primary: #111111
Text secondary: #555555
Card background: #FFFFFF
Border: #D8D2C4
Accent: #222222
Danger: #7A1F1F
Success: #1F5C3A
```

Se si vuole restare totalmente minimal:

```text
solo bianco, nero e scala di grigi
```

### 17.2 Animazioni

- Qi che pulsa lentamente;
- cerchio Yin/Yang che ruota quasi impercettibilmente;
- progress bar fluide;
- transizioni lente tra schermate;
- effetto “inchiostro” per breakthrough.

---

## 18. Tono dei testi

Il testo deve essere poetico ma chiaro.

Non usare testi troppo lunghi nella UI principale.

### 18.1 Esempi buoni

```text
Il respiro si posa nel Dantian.
Il Qi scorre senza ostacolo.
La mente si quieta.
Il corpo ricorda il silenzio della montagna.
Yin e Yang tornano a cercarsi.
```

### 18.2 Esempi da evitare

```text
Hai guadagnato 999 power points!
Super mega immortal upgrade!
Distruggi il boss celeste!
Farm infinito di energia sacra!
```

Il gioco deve sembrare elegante, non parodistico.

---

## 19. MVP consigliato

Il primo obiettivo non è creare tutto. Il primo obiettivo è ottenere una versione giocabile.

### 19.1 Feature MVP

Da implementare nella prima versione:

- generazione Qi passiva;
- salvataggio locale;
- calcolo offline progress;
- 5 upgrade base;
- 3 regni;
- 3 stadi per regno;
- breakthrough con probabilità;
- Yin/Yang e armonia;
- schermata Home;
- schermata Tecniche;
- schermata Breakthrough.

### 19.2 Non implementare subito

Da rimandare:

- Wuxing;
- alchimia complessa;
- eventi casuali;
- ascensione completa;
- AI;
- animazioni complesse;
- personaggio visuale;
- sistema narrativo ramificato;
- database contenuti grande.

---

## 20. Roadmap

### Fase 1 — Fondamenta

Obiettivo: gioco funzionante.

Task:

- creare modello `GameState`;
- creare modello `Technique`;
- implementare timer Qi/sec;
- implementare salvataggio locale;
- implementare calcolo offline;
- creare UI Home;
- creare UI Tecniche;
- creare UI Breakthrough.

### Fase 2 — Progressione

Obiettivo: rendere il gioco soddisfacente.

Task:

- aggiungere regni e stadi;
- aggiungere requisiti breakthrough;
- aggiungere fallimento non punitivo;
- aggiungere messaggi narrativi;
- bilanciare costi e produzione;
- aggiungere statistiche totali.

### Fase 3 — Identità Daoista

Obiettivo: rendere il gioco unico.

Task:

- implementare Yin/Yang;
- implementare armonia;
- implementare Wu-Wei;
- aggiungere scelte tra forzare/lasciare fluire;
- aggiungere testi poetici;
- migliorare estetica.

### Fase 4 — Prestige

Obiettivo: aumentare longevità.

Task:

- implementare ascensione;
- implementare Dao Insight;
- aggiungere upgrade permanenti;
- aggiungere storico vite precedenti.

### Fase 5 — Sistemi avanzati

Obiettivo: profondità.

Task:

- Wuxing;
- alchimia;
- eventi;
- tribolazioni multiple;
- archivio/lore;
- eventuale AI per testi dinamici.

---

## 21. Architettura dati suggerita

### 21.1 GameState

Campi principali:

```dart
class GameState {
  double qi;
  double maxQi;
  double qiPerSecond;

  int realmIndex;
  int stageIndex;

  double yin;
  double yang;
  double stability;

  double jing;
  double shen;
  double daoInsight;

  DateTime lastSavedAt;

  Map<String, int> techniqueLevels;
  int breakthroughFailures;
}
```

### 21.2 Technique

```dart
class Technique {
  final String id;
  final String name;
  final String description;
  final double baseCost;
  final double costMultiplier;
  final int level;
  final String effectType;
  final double effectValue;
}
```

### 21.3 Realm

```dart
class Realm {
  final String id;
  final String name;
  final String description;
  final double qiRequirement;
  final double stabilityRequirement;
  final double harmonyRequirement;
}
```

---

## 22. Bilanciamento iniziale

Valori consigliati per test.

### 22.1 Stato iniziale

```text
Qi: 0
Max Qi: 100
Qi/sec: 1
Yin: 50
Yang: 50
Armonia: 100%
Stabilità: 30
Regno: Corpo Mortale I
```

### 22.2 Upgrade iniziali

| ID | Nome | Costo | Effetto |
|---|---|---:|---|
| slow_breath | Respiro Lento | 10 | +1 Qi/sec |
| rooted_posture | Postura Radicata | 25 | +25 Max Qi |
| calm_dantian | Dantian Calmo | 100 | +10% Qi/sec |
| mountain_silence | Silenzio della Montagna | 250 | +offline cap |
| subtle_meridians | Meridiani Sottili | 500 | +breakthrough chance |

### 22.3 Breakthrough iniziali

| Da | A | Qi | Stabilità | Armonia |
|---|---|---:|---:|---:|
| Corpo Mortale I | Corpo Mortale II | 100 | 20 | 50 |
| Corpo Mortale II | Corpo Mortale III | 300 | 25 | 55 |
| Corpo Mortale III | Respiro Interno I | 800 | 35 | 60 |
| Respiro Interno I | Respiro Interno II | 1.500 | 40 | 65 |
| Respiro Interno II | Respiro Interno III | 3.000 | 45 | 70 |
| Respiro Interno III | Dantian Risvegliato I | 6.000 | 55 | 75 |

---

## 23. Regole offline

Quando il giocatore riapre il gioco:

```text
elapsedSeconds = now - lastSavedAt
offlineSeconds = min(elapsedSeconds, offlineCapSeconds)
qiGained = qiPerSecond * offlineSeconds * offlineMultiplier
```

Limite iniziale:

```text
offlineCap = 2 ore
```

Upgrade futuri aumentano il limite:

```text
+30 minuti per livello di Silenzio della Montagna
```

---

## 24. Formula armonia

```text
harmony = 100 - abs(yin - yang)
```

Assunzioni:

- Yin + Yang dovrebbe restare circa 100;
- valori estremi vengono clampati tra 0 e 100.

Esempio in Dart:

```dart
double get harmony {
  return (100 - (yin - yang).abs()).clamp(0, 100);
}
```

---

## 25. Formula produzione Qi

Formula semplice MVP:

```text
qiPerSecond = baseQiPerSecond * techniqueMultiplier * realmMultiplier * harmonyMultiplier
```

Moltiplicatore armonia:

```text
Armonia 90-100 → 1.25
Armonia 70-89 → 1.10
Armonia 50-69 → 1.00
Armonia 30-49 → 0.90
Armonia 0-29 → 0.75
```

---

## 26. Formula breakthrough

```text
chance = base + stabilityBonus + harmonyBonus + techniqueBonus + failureBonus - realmPenalty
```

Clamp:

```text
min 5%
max 95%
```

Formula iniziale:

```text
base = 35
stabilityBonus = stability * 0.25
harmonyBonus = harmony * 0.20
techniqueBonus = subtleMeridiansLevel * 2
failureBonus = breakthroughFailures * 5
realmPenalty = realmIndex * 8
```

---

## 27. Messaggi evento

### 27.1 Meditazione

```text
Il respiro diventa sottile.
Il Qi si raccoglie nel basso addome.
La mente osserva senza trattenere.
La montagna tace. Tu ascolti.
```

### 27.2 Upgrade

```text
La tecnica si radica più profondamente.
Il corpo comprende un ritmo più antico.
Il Dantian si espande come uno stagno calmo.
```

### 27.3 Breakthrough riuscito

```text
Un nodo invisibile si scioglie.
Il Qi attraversa il limite.
Il vecchio respiro muore. Uno nuovo nasce.
```

### 27.4 Breakthrough fallito

```text
Il flusso si disperde, ma la Via non è perduta.
La soglia resiste. La comprensione cresce.
Il corpo vacilla, ma il cuore resta quieto.
```

---

## 28. Convenzioni di sviluppo

### 28.1 Nomi file consigliati

```text
lib/
  main.dart
  models/
    game_state.dart
    technique.dart
    realm.dart
  services/
    game_loop_service.dart
    save_service.dart
    offline_progress_service.dart
  data/
    techniques_data.dart
    realms_data.dart
  screens/
    home_screen.dart
    techniques_screen.dart
    breakthrough_screen.dart
    ascension_screen.dart
  widgets/
    resource_card.dart
    technique_card.dart
    realm_header.dart
    yin_yang_balance.dart
```

### 28.2 Priorità

Quando aggiungi una feature, chiediti:

```text
Migliora il core loop?
Rende la progressione più chiara?
Rafforza il tema del Dao?
È utile già nell’MVP?
```

Se la risposta è no, rimandare.

---

## 29. Definizione di MVP completato

L’MVP è completo quando:

- il giocatore può aprire l’app;
- vede Qi crescere automaticamente;
- può comprare upgrade;
- può salire di stadio;
- può fallire o riuscire un breakthrough;
- il gioco salva i progressi;
- il gioco calcola il progresso offline;
- il tema daoista è percepibile anche con UI minimale.

---

## 30. Direzione finale

Il gioco deve trasmettere questa idea:

> L’immortalità non è una ricompensa da conquistare con forza, ma una trasformazione lenta ottenuta tramite equilibrio, disciplina e comprensione.

Il giocatore non deve sentirsi solo “più potente”.

Deve sentirsi:

- più stabile;
- più profondo;
- più vicino alla Via;
- meno legato alla forma mortale.

Questa è la differenza tra un idle game generico e **Via dell’Immortale**.
