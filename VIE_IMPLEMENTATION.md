Sto sviluppando un idle game Flutter chiamato “Via dell’Immortale”.

Il gioco ha già:
- una base funzionante;
- una Home Screen;
- un sistema di levelling/progressione già sistemato;
- un tema daoista basato su Qi, coltivazione, regni e immortalità.

Ora voglio implementare una prima base del sistema di quest giornaliere, legato a:
- studio;
- cultura generale;
- self development.

Il sistema deve essere ancora semplice e usare dati placeholder/statici.

IMPORTANTE:
- Non rompere il sistema di levelling esistente.
- Non modificare pesantemente l’architettura già presente.
- Integra il sistema quest in modo modulare.
- Non implementare AI per ora.
- Non implementare backend per ora.
- Non implementare database complesso per ora.
- Usa solo dati statici/mock.
- Mantieni il codice pulito e facile da espandere.

Nome del sistema:
“Vie di Coltivazione”

Le aree principali devono essere:

1. Via del Sapere
   Tema: studio strutturato, materie, apprendimento teorico.
   Esempi: matematica, fisica, chimica, biologia, filosofia, informatica, lingue.

2. Via del Mondo
   Tema: cultura generale.
   Esempi: storia, letteratura, arte, geografia, civiltà, mitologia, scienze umane.

3. Via del Sé
   Tema: self development.
   Esempi: journaling, meditazione, disciplina, focus, abitudini, riflessione personale.

Terminologia:
- Le aree si chiamano “Vie”.
- Le quest si possono chiamare internamente Quest, ma nella UI preferisco il termine “Pratiche”.
- La schermata può chiamarsi “Vie”.

Obiettivo tecnico:
Implementare una base completa ma semplice composta da:
- modelli dati;
- dati placeholder;
- schermata lista quest;
- card quest;
- stato completata/non completata;
- reward placeholder;
- integrazione con la navigazione dell’app.

Struttura consigliata:

lib/
  models/
    cultivation_path.dart
    quest_task.dart

  data/
    placeholder_quests.dart

  screens/
    quests_screen.dart

  widgets/
    quest_card.dart
    cultivation_path_chip.dart

Se la struttura attuale del progetto è diversa, adattati mantenendo comunque separazione tra models, data, screens e widgets.

Modelli da creare:

1. CultivationPath

Campi consigliati:
- id
- name
- description
- iconName oppure symbol
- color opzionale, ma mantenere stile minimal
- sortOrder

Esempi:
- knowledge / Via del Sapere
- world / Via del Mondo
- self / Via del Sé

2. QuestTask

Campi consigliati:
- id
- title
- description
- pathId
- difficulty
- rewardQi
- rewardShen
- rewardStability
- isCompleted
- createdAt opzionale

Difficulty può essere enum o stringa:
- easy
- medium
- hard

Per ora isCompleted può essere gestito in memoria nello State della schermata.

Placeholder quest:
Crea almeno 9 pratiche totali, 3 per ogni Via.

Esempi:

Via del Sapere:
- Studia un concetto scientifico
  Descrizione: Dedica 20 minuti allo studio teorico di un concetto di matematica, fisica, chimica o biologia.
  Reward: +20 Qi, +5 Shen

- Riassumi ciò che hai imparato
  Descrizione: Scrivi un breve riassunto di un argomento studiato oggi.
  Reward: +15 Qi, +8 Shen

- Approfondisci una definizione
  Descrizione: Scegli una definizione importante e chiariscila con parole tue.
  Reward: +10 Qi, +10 Shen

Via del Mondo:
- Esplora un evento storico
  Descrizione: Leggi o studia un evento storico e annota perché è importante.
  Reward: +15 Qi, +5 Shen

- Scopri un autore o un’opera
  Descrizione: Dedica qualche minuto a un autore, libro, opera d’arte o corrente culturale.
  Reward: +10 Qi, +8 Shen

- Osserva le Diecimila Cose
  Descrizione: Impara qualcosa sul mondo: una civiltà, un luogo, una scoperta o una tradizione.
  Reward: +15 Qi, +5 Stability

Via del Sé:
- Meditazione breve
  Descrizione: Medita per 5-10 minuti osservando il respiro senza forzarlo.
  Reward: +10 Qi, +10 Stability

- Diario del Cuore Quieto
  Descrizione: Scrivi una breve riflessione su pensieri, emozioni o intenzioni della giornata.
  Reward: +5 Qi, +12 Shen

- Una piccola disciplina
  Descrizione: Completa una singola azione utile che stavi rimandando.
  Reward: +15 Qi, +8 Stability

UI richiesta:

Crea una schermata QuestsScreen con:

- titolo: “Vie di Coltivazione”
- sottotitolo: “Completa pratiche di studio, cultura e crescita interiore.”
- filtri/chip per:
  - Tutte
  - Sapere
  - Mondo
  - Sé
- lista di card delle pratiche
- ogni card deve mostrare:
  - nome della Via
  - titolo pratica
  - descrizione
  - durata se presente
  - difficoltà
  - reward
  - bottone “Completa” oppure stato “Completata”

Stile visivo:
- coerente con il gioco;
- dark/minimal;
- nero, bianco, grigi;
- nessun colore acceso;
- card eleganti;
- bordi sottili;
- testo leggibile;
- tono calmo e spirituale.

Comportamento:
- toccando “Completa”, la pratica diventa completata.
- La card cambia leggermente stato visivo.
- Il bottone diventa “Completata”.
- Per ora non serve salvare su disco.
- Per ora non serve assegnare davvero reward al GameState, ma prepara il codice in modo che in futuro sia facile collegarlo.

Opzionale ma utile:
- Crea una callback `onQuestCompleted(QuestTask quest)` nella card o schermata.
- Dentro la callback, per ora aggiorna solo lo stato locale.
- Lascia una struttura chiara per collegare in futuro:
  - rewardQi al sistema Qi;
  - rewardShen allo Shen;
  - rewardStability alla stabilità;
  - XP/level al sistema di levelling esistente.

Navigazione:
Integra la schermata quest nella pagina home.
Crea una SideNavigationBar semplice con icone nello stesso stile della top bar:
- Vie

Crea un'overlay con tab per le tre vie, usando come indicatori una sidebar con le icone nello stesso stile della tob bar

Non distruggere la Home esistente.

Qualità:
- Il codice deve compilare.
- Usa null safety.
- Evita over-engineering.
- Non inserire dipendenze esterne.
- Non usare backend.
- Non usare AI.
- Non lasciare TODO vaghi.
- Mantieni nomi chiari.

Dopo aver implementato:
- esegui `flutter analyze`;
- correggi eventuali errori;
- mostra il diff finale;
- spiega brevemente cosa è stato aggiunto.