# Modello FEM di un citometro ad impedenza

Simulazione FEM 3D di un citometro ad impedenza microfluidico con MATLAB PDE Toolbox.

**Autore:** Luca Fiorini  
**Corso:** Modellazione e Simulazione di Sistemi Fisiologici (MSSF), A.A. 2025/2026, Ingegneria Medica, Università di Roma Tor Vergata

## Obiettivo

Simulare agli elementi finiti il passaggio di una particella in un citometro ad impedenza e calcolare la corrente differenziale al variare di raggio, quota e configurazione degli elettrodi.

## Risultati principali

- Il segnale ha il caratteristico profilo gaussiano bipolare; nella configurazione coplanare l'ampiezza cresce circa con il cubo del raggio (rapporti 1 : 4.85 : 14.1 per raggi di 3, 5 e 7 µm; attesi 1 : 4.63 : 12.7).
- L'ampiezza dipende molto dalla quota con elettrodi coplanari (rapporto 2.80 tra 10 e 20 µm) e meno con elettrodi affacciati (1.33).
- L'errore di mesh è corretto sottraendo una seconda soluzione con una particella "fantasma" sulla stessa mesh.

![Corrente differenziale al variare del raggio](figures/a_raggi.png)

![Linee di corrente, configurazione coplanare](figures/demo_coplanare_linee_di_corrente.png)

La descrizione completa è nella [relazione](docs/relazione.pdf).

## Come eseguire il codice

**Requisiti:** MATLAB R2025a o successivo, Partial Differential Equation Toolbox.

Da MATLAB, partendo dalla cartella del repository:

```matlab
cd src
main_citometro_FEM
```

Le figure vengono salvate in `src/figs/`.

Il calcolo completo richiede circa un'ora. Per rifare solo i grafici dai risultati salvati in `risultati_es8.mat`:

```matlab
RICALCOLA = false; MOSTRA_DEMO = false; main_citometro_FEM
```

## Struttura

| Percorso | Contenuto |
|---|---|
| `src/main_citometro_FEM.m` | script principale |
| `src/LoadParameters.m` | geometria, materiali e mesh |
| `src/definisci_elettrodi.m` | configurazioni degli elettrodi |
| `src/crea_citometro_vuoto.m` | geometria del canale |
| `src/simula_particella.m` | soluzione FEM per una posizione |
| `src/corrente_differenziale.m` | correnti sugli elettrodi |
| `src/PlotResults.m` | visualizzazione dei campi |
| `src/verifica_mesh.m` | convergenza della mesh |
| `src/risultati_es8.mat` | risultati salvati |
| `figures/` | figure prodotte dal codice |
| `results/` | output dell'esecuzione |
| `docs/relazione.pdf` | relazione |

## Materiale del corso e di terzi

Non tutto il contenuto è opera dell'autore del repository:

- `LoadParameters.m` e `PlotResults.m`: funzioni fornite nel corso (prof.ssa F. Caselli, corso MSSF), adattate ed estese.

## Licenza

Il codice dell'autore è distribuito con licenza [MIT](LICENSE). La licenza non si applica al materiale del corso e di terzi indicato sopra, che resta dei rispettivi autori.
