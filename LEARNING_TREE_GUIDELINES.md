Implementa nel progetto Flutter una prima versione solo UI/layout delle schermate:

1. Learning Trees
2. Learning Tree Detail
3. Achievements

Obiettivo:
Creare le schermate base con dati placeholder/statici, senza logica avanzata, senza backend, senza AI e senza persistenza.

Stile:
- coerente con il tema attuale dell’app
- minimal
- bianco/nero/grigi
- atmosfera cultivation / immortal idle
- UI pulita e leggibile

Schermata 1: Learning Trees

Crea una schermata chiamata “Vie di Apprendimento”.

Deve mostrare una lista o grid di card placeholder per le materie:

- Matematica
- Fisica
- Chimica
- Biologia
- Lettura
- Corpo
- Meditazione

Ogni card deve contenere:
- nome materia
- breve descrizione placeholder
- livello placeholder
- barra progresso placeholder
- XP placeholder
- nodi completati placeholder

Esempio:
Matematica
Struttura, logica e astrazione.
Lv. 3
XP 240 / 500
Nodi 4 / 32

Al tap sulla card, apri la schermata dettaglio della materia.

Schermata 2: Learning Tree Detail

Crea una schermata dettaglio per la materia selezionata.

In alto mostra:
- nome materia
- livello placeholder
- XP placeholder
- progresso placeholder
- Shen ottenuti placeholder

Sotto mostra una lista verticale di nodi placeholder.

Ogni nodo deve essere una card con:
- titolo nodo
- breve descrizione
- stato visivo placeholder:
  - locked
  - available
  - completed
  - mastered
- reward placeholder XP/Shen
- progresso quest placeholder

Esempi nodi per Matematica:
- Fondamenti dei numeri
- Operazioni base
- Frazioni
- Potenze
- Equazioni lineari
- Funzioni
- Limiti
- Derivate

I nodi locked devono apparire disattivati.
I nodi completed/mastered devono apparire visivamente diversi.

Al tap su un nodo, apri un bottom sheet placeholder con:
- titolo nodo
- descrizione
- stato
- reward
- pulsante disabilitato “Genera quest su questo nodo”

Non implementare ancora nessuna logica reale.

Schermata 3: Achievements

Crea una schermata “Achievements”.

Deve mostrare una lista di achievements placeholder, divisi o filtrabili per categoria.

Categorie:
- Generali
- Matematica
- Fisica
- Corpo
- Lettura
- Meditazione

Ogni achievement deve avere:
- titolo
- descrizione
- stato locked/unlocked
- barra progresso placeholder
- reward XP/Shen placeholder

Esempi:
- Primo Passo: completa la tua prima quest
- Discepolo dei Numeri: completa 10 quest di Matematica
- Corpo Costante: completa 7 allenamenti
- Lettore Silenzioso: completa 5 quest di lettura
- Respiro Profondo: completa 3 sessioni di meditazione

Navigazione:
Integra queste schermate nella navigazione esistente.
Se non è chiaro dove inserirle, aggiungi un accesso temporaneo dalla Home o dalla Quests screen.

Importante:
- Usa solo dati statici/placeholder.
- Non creare database.
- Non creare repository complessi.
- Non collegare API.
- Non implementare ancora generazione AI.
- Non modificare la logica delle quest esistenti.
- Mantieni il codice semplice e modulare.
- L’app deve compilare senza errori.

Obiettivo finale:
Avere una prima versione navigabile e visiva delle schermate Learning Trees e Achievements, pronta per essere collegata in futuro alla logica reale.