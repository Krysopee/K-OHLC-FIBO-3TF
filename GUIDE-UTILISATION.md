<div align="center">

# K-OHLC+FIBO-3TF

**Guide d'utilisation — Version 2.01**

Indicateur autonome pour **MetaTrader 5**

![Version](https://img.shields.io/badge/version-2.01-blue)
![Plateforme](https://img.shields.io/badge/MetaTrader-5-informational)
![Licence](https://img.shields.io/badge/licence-MIT-green)

</div>

> Basé sur la suite **K-Equinoxe** (indicateurs propriétaires) © Krysopée, représentée par Jean-Luc Manzaroli — adaptation communautaire librement configurable. Distribué sous licence MIT — voir [LICENSE](LICENSE).
>
> *Document révisé le 30 novembre 2026 pour la version 2.01.*

> [!IMPORTANT]
> **Indicateur d'analyse uniquement.** K-OHLC+FIBO-3TF ne passe, ne modifie et n'annule aucun ordre. Il se contente de dessiner des objets graphiques sur le graphique courant.

---

## Sommaire

1. [Présentation](#1-présentation)
2. [Installation et mise à jour](#2-installation-et-mise-à-jour)
3. [Choix des timeframes analysés](#3-choix-des-timeframes-analysés)
4. [Le tableau de bord (dashboard)](#4-le-tableau-de-bord-dashboard)
5. [Couche OHLC](#5-couche-ohlc)
6. [Couche Fibonacci](#6-couche-fibonacci)
7. [Workflow recommandé](#7-workflow-recommandé)
8. [Notes techniques](#8-notes-techniques)
9. [Crédits et licence](#9-crédits-et-licence)
10. [Annexe A — Journal des versions](#annexe-a--journal-des-versions)
11. [Annexe B — Référence des paramètres](#annexe-b--référence-des-paramètres)

---

## 1. Présentation

K-OHLC+FIBO-3TF est un indicateur MT5 qui superpose sur un même graphique **deux couches d'analyse complémentaires**, calculées simultanément sur **trois unités de temps (timeframes)** que vous choisissez librement :

- **OHLC multi-TF** : niveaux Open / High / Low / Close des sessions passées de chaque timeframe, avec zones de range, de support et de résistance, et détection automatique des cassures (*breakouts*).
- **Fibonacci multi-TF** : retracements et extensions calculés sur le dernier plus haut / plus bas clôturés de chaque timeframe, avec détection des **zones de confluence** entre niveaux voisins.

L'indicateur est **entièrement autonome** : il ne dépend d'aucun fichier externe, d'aucune bibliothèque, d'aucun autre indicateur. Un seul fichier `.mq5` suffit, il ne déclare aucun buffer de calcul et ne fait rien d'autre que dessiner des objets.

La version 2.01 est une **version de maintenance** : aucun paramètre n'a été renommé, aucune fonctionnalité n'a été retirée, mais les zones de confluence sont désormais réellement visibles, l'unité de leur seuil est corrigée et la désinstallation ne laisse plus de résidus. Le détail figure en [Annexe A](#annexe-a--journal-des-versions).

---

## 2. Installation et mise à jour

### Contenu du dépôt

| Fichier | Rôle |
|---|---|
| `README.md` | Ce guide |
| `CHANGELOG.md` | Historique technique : symptôme, cause, correctif |
| `K-OHLC+FIBO-3TF.mq5` | Le code source — seul fichier nécessaire à l'usage |
| `LICENSE` | Licence MIT |

### Première installation

1. Copier `K-OHLC+FIBO-3TF.mq5` dans le dossier `MQL5/Indicators` de votre terminal MT5 (accessible via **Fichier > Ouvrir le dossier des données**).
2. Ouvrir le fichier dans **MetaEditor** et compiler (**F7**). Attendu : `0 erreur(s), 0 avertissement(s)`.
3. Dans MT5, glisser l'indicateur depuis le **Navigateur** sur le graphique souhaité.
4. Ajuster les paramètres à l'ouverture (voir sections suivantes), puis valider.

> [!NOTE]
> L'indicateur ne trace rien tant que vous n'avez pas activé au moins un timeframe via le tableau de bord (voir [section 4](#4-le-tableau-de-bord-dashboard)).

### Mise à jour depuis la version 2.00

Retirez d'abord l'ancienne instance du graphique (clic droit sur le graphique > **Liste des indicateurs** > `K-OHLC+FIBO-3TF` > **Supprimer**), puis compilez et glissez la 2.01.

> [!WARNING]
> Cette étape n'est pas décorative : la version 2.00 ne nettoyait pas complètement ses objets (lignes OHLC et zones de confluence restaient sur le graphique). En la retirant manuellement avant de charger la 2.01, vous évitez de conserver des objets orphelins qui ne seraient plus pilotés par aucun bouton.

Vos fichiers de paramètres (`.set`) restent utilisables : aucun input n'a été renommé. **Une seule exception** : si vous aviez artificiellement baissé `FiboConfluencePoints` (par exemple à 1) pour compenser le bug d'unité de la 2.00, remettez la valeur nominale **15**. Voir [section 6](#6-couche-fibonacci).

### Vérifications après chargement

- Le nom court affiché dans le coin supérieur gauche du graphique est `K-OHLC+FIBO-3TF v2.01`.
- L'onglet **Experts** du terminal affiche `🟢 K-OHLC+FIBO-3TF v2.01 INITIALISÉE — Profil=… TF1=… TF2=… TF3=…`.
- Le tableau de bord apparaît, tous boutons éteints (gris).

---

## 3. Choix des timeframes analysés

Deux façons de définir les trois timeframes suivis (**TF1**, **TF2**, **TF3**). Les timeframes disponibles sont : `M1`, `M5`, `M15`, `M30`, `H1`, `H4`, `D1`, `W1`, `MN1`.

### a) Profils prédéfinis (`TF_Profile`)

| Profil | TF1 | TF2 | TF3 |
|---|---|---|---|
| `PROFIL_MANUEL` | selon vos réglages `TF1_Period` / `TF2_Period` / `TF3_Period` | — | — |
| `PROFIL_SCALPER` | M15 | M5 | M1 |
| `PROFIL_DAYTRADER` | H4 | H1 | M15 |
| `PROFIL_SWING` | MN1 (mensuel) | W1 (hebdo) | D1 (journalier) |

> [!NOTE]
> Un profil écrase complètement les réglages manuels : si `TF_Profile` n'est pas `PROFIL_MANUEL`, les inputs `TF1_Period` / `TF2_Period` / `TF3_Period` sont ignorés.

### b) Réglage manuel

Si `TF_Profile = PROFIL_MANUEL`, chaque timeframe est réglé indépendamment dans les groupes de paramètres **TF1 SETTINGS**, **TF2 SETTINGS**, **TF3 SETTINGS**, avec pour chacun :

- le timeframe lui-même (`TFn_Period`),
- les couleurs des lignes Open / High / Low / Close,
- l'épaisseur des lignes OHLC (`TFn_LineWidth`),
- l'épaisseur des lignes Fibonacci (`TFn_FiboWidth`),
- la couleur et l'épaisseur de la ligne « ouverture de la période en cours ».

Les valeurs par défaut correspondent à un profil swing (MN1 / W1 / D1), personnalisable librement.

### Contrainte : trois timeframes distincts

Les trois timeframes doivent être **différents deux à deux**. Deux TF identiques produiraient les mêmes préfixes d'objets graphiques, et le second jeu écraserait le premier. Depuis la 2.01, l'indicateur refuse de démarrer dans ce cas :

```text
K-OHLC+FIBO-3TF : les trois timeframes doivent être différents (reçu : H1 / H1 / D1)
```

Le message apparaît dans l'onglet **Experts** et l'indicateur n'est pas chargé. Corrigez le profil ou les `TFn_Period` puis rechargez.

> [!TIP]
> **Ordre conseillé** : TF1 = le plus large (contexte), TF2 = intermédiaire, TF3 = le plus fin (exécution). C'est l'ordre dans lequel les boutons apparaissent.

---

## 4. Le tableau de bord (dashboard)

Un panneau apparaît sur le graphique, en haut à gauche par défaut, positionnable et dimensionnable via `Dashboard_X`, `Dashboard_Y`, `Dashboard_Width`, `Dashboard_Height`. Il contient deux rangées de boutons :

| Bouton | Rôle |
|---|---|
| **[ZONES]** | Active/désactive globalement l'affichage des zones de confluence Fibonacci (voir [section 6](#zones-de-confluence)). Vert = actif. |
| **[TF1] [TF2] [TF3]** | Un bouton par timeframe, libellé avec le timeframe réellement résolu (par exemple `MN1`, `W1`, `D1`). Cliquer active/désactive l'affichage complet (OHLC + Fibonacci) de ce timeframe. Vert = actif. |

### Comportement des boutons

- **Couleur** : vert foncé = actif, gris = inactif. La couleur est toujours relue depuis l'état interne réel, jamais depuis une supposition.
- **Le bouton ne reste pas enfoncé** : après chaque clic, il reprend son état visuel normal tout en conservant sa couleur d'état (correctif 2.01 ; en 2.00 il restait en surbrillance).
- **Clic sur un bouton TF** : affiche (ou efface) les niveaux OHLC et Fibonacci de ce timeframe, et force la mise à jour de la ligne d'ouverture de période courante.
- **Clic sur [ZONES]** : recalcule les trois timeframes pour la détection de confluence, même si un TF n'est pas individuellement activé. C'est le comportement de la 2.00, conservé : la détection parcourt les trois jeux de niveaux, donc un TF non calculé ne produirait aucune zone.
  - Conséquence : une zone de confluence peut apparaître alors que les lignes de son timeframe sont masquées (son bouton TF est éteint).
  - Lorsque vous éteignez [ZONES], les niveaux Fibonacci qui n'étaient dessinés **que** pour la détection sont supprimés ; ceux des timeframes activés individuellement restent affichés, ils appartiennent à leur bouton.

> [!NOTE]
> Rien ne s'affiche par défaut à l'ouverture : cliquez sur les boutons TF souhaités pour faire apparaître les niveaux.

Si le panneau paraît à l'étroit, augmentez `Dashboard_Width` (le bouton [ZONES] est centré sur cette largeur) et `Dashboard_Height`. Les boutons TF ont une largeur fixe de 44 px et sont espacés de 49 px.

---

## 5. Couche OHLC

Pour chaque timeframe activé, l'indicateur affiche les données de la dernière session clôturée (et, si `HistoricalSessions > 1`, des sessions précédentes) :

- **4 lignes horizontales** : Open, High, Low, Close, avec étiquette de prix (`O 12345.67`, etc.).
- **Zone de range** : rectangle entre l'ouverture et la clôture de la session (vert = haussière, rouge = baissière par défaut).
- **Zone de résistance** : entre la clôture (ou l'ouverture, selon le sens de la session) et le plus haut.
- **Zone de support** : entre le plus bas et l'ouverture (ou la clôture).
- **Ouverture de la période en cours** : ligne distincte montrant l'open de la bougie en formation sur ce timeframe (activable/désactivable via `ShowCurrentOpen`, style réglable via `CurrentOpenStyle_Param`).

### Paramètres clés

| Paramètre | Rôle |
|---|---|
| `OHLCEnabled` | Active ou non toute la couche OHLC |
| `HistoricalSessions` | Nombre de sessions passées conservées à l'écran — borné à **1..10** |
| `ShowLines` | Afficher ou non les lignes O/H/L/C (les zones restent dessinées) |
| `ZoneTransparency` | Transparence des zones de range/support/résistance (0..100) |
| `RangeBullishColor` / `RangeBearishColor` | Couleurs de la zone de range selon le sens |
| `ResistZoneColor` / `SupportZoneColor` | Couleurs des zones support/résistance |
| `ExtendLines` | Prolonge vers la droite les lignes, les zones et les zones de confluence |
| `TFn_LineWidth` | Épaisseur des lignes OHLC du timeframe *n* |

`HistoricalSessions` est validé au démarrage : une valeur hors 1..10 fait échouer l'initialisation avec un message explicite, au lieu de provoquer un dépassement de tableau plus tard.

### Détection de cassure (breakout)

À chaque nouvelle bougie du timeframe suivi, l'indicateur vérifie si la clôture de la bougie précédente a dépassé le high ou le low de la session active. Si oui, la session est considérée comme cassée : l'historique des sessions est décalé, une nouvelle session est calculée et les niveaux sont redessinés — sans intervention de votre part. La vérification n'a lieu qu'**une fois par bougie** et seulement pour les timeframes activés.

### Ouverture de période courante

La ligne d'ouverture suit l'open de la bougie en cours. Depuis la 2.01, elle est rafraîchie **au maximum une fois par minute** (et forcée au changement de bougie, au chargement et à chaque clic sur un bouton) : en 2.00, elle était réécrite à chaque tick, ce qui constituait la principale charge CPU de l'indicateur.

---

## 6. Couche Fibonacci

Pour chaque timeframe activé, l'indicateur trace un retracement / extension Fibonacci basé sur le dernier plus haut et plus bas clôturés de ce timeframe (bougie précédente, indices 0 % et 100 %) :

- **Retracements** : 23,6 % / 38,2 % / 50 % / 61,8 % / 78,6 %
- **Extensions haussières** : +127,2 % / +161,8 % / +261,8 % / +361,8 %, tracées au-dessus du plus haut
- **Extensions baissières** : symétriques, sous le plus bas
- Une **ligne principale** relie le plus bas au plus haut ayant servi de base au calcul
- Chaque niveau porte une **étiquette** avec le préfixe du timeframe et le ratio exact (par exemple `D1-61.8%`, `D1+127.2%`)

Depuis la 2.01, les étiquettes d'extension sont ancrées **au-dessus** de leur ligne pour les extensions haussières (+) et **en dessous** pour les baissières (-) : le signe et la position concordent.

### Zones de confluence

Quand le bouton **[ZONES]** est activé, l'indicateur rassemble les niveaux Fibonacci des trois timeframes, les trie par prix, puis examine chaque paire de niveaux voisins **appartenant à deux timeframes différents**. Si l'écart entre les deux niveaux est inférieur à la tolérance (voir plus bas), une zone rectangulaire de confluence est tracée entre eux.

C'est cette comparaison **inter-timeframes** qui a du sens : à l'intérieur d'un même timeframe, les ratios Fibonacci sont régulièrement espacés (11 % à 24 % de l'amplitude), donc deux niveaux voisins n'y sont jamais « proches » au sens d'une confluence. Ce sont les coïncidences entre un niveau H4 et un niveau H1 — ou D1 et W1 — qui marquent une zone de prix réellement significative.

- **Couleur selon la nature des niveaux** : retracements (`ConfluenceRetrColor`), extensions haussières (`ConfluenceExtUpColor`), extensions baissières (`ConfluenceExtDownColor`). Une paire mixte prend la couleur de l'extension.
- La zone est calculée pour les trois timeframes, même ceux dont l'affichage est éteint (voir [section 4](#4-le-tableau-de-bord-dashboard)).
- Le nombre de zones trouvées est écrit dans l'onglet **Experts** à chaque changement (`zones de confluence = N`), ce qui permet de vérifier que la détection fonctionne.
- La détection est inter-timeframes par défaut. Mettre `ConfluenceIntraTF = true` ajoute **aussi** les paires de niveaux d'un même timeframe (rarement utiles, sauf sur une amplitude très faible).
- Chaque zone porte une description au format `H4 78.6% / H1 61.8%` (visible si l'option *Afficher la description des objets du graphique* est active).

#### La tolérance : `ConfluenceTolPct` et le plancher `FiboConfluencePoints`

La tolérance admise entre deux niveaux est **relative au symbole et au timeframe**, sinon un seuil exprimé en prix absolu serait trop serré sur un instrument à 60 000 et trop large sur une paire à 1,05 :

```text
tolérance = MAX( FiboConfluencePoints × unité_point ,
                 ConfluenceTolPct % × amplitude du plus large des deux TF comparés )
```

`ConfluenceTolPct = 2.0` par défaut : sur l'exemple réel H4 (amplitude 1 754) contre H1 (amplitude 1 002), la tolérance vaut 2 % × 1 754 ≈ **35 points de prix**. Deux niveaux à 7 ou 20 points l'un de l'autre forment donc une zone, deux niveaux à 400 points non.

`FiboConfluencePoints` reste le **plancher absolu**, exprimé en points de l'instrument. La conversion dépend de la cotation, pour rester utilisable aussi bien sur un indice que sur une paire de devises :

| Cotation | Conversion appliquée | Effet de `FiboConfluencePoints = 15` |
|---|---|---|
| Indice / CFD à 2 décimales (NAS100, GER40, SP500, DJ30…) | 1 point = 1,00 de prix | 15,00 de prix = 15 points d'indice |
| Forex 5 décimales (EURUSD, GBPUSD…) | 1 point = `_Point` = 0,00001 | 0,00015 de prix ≈ 1,5 pip |
| Forex 3 décimales (USDJPY…) | 1 point = `_Point` = 0,001 | 0,015 de prix ≈ 1,5 pip |
| Symbole à 0 ou 1 décimale | 1 point = 1,00 de prix | 15,00 de prix |

La règle exacte du plancher est : `_Digits <= 2` → 1 point vaut 1,00 de prix ; sinon 1 point vaut `_Point`. Le plancher ne sert que si `ConfluenceTolPct = 0` ou si l'amplitude est minuscule : dans la pratique, c'est le terme en pourcentage qui décide.

**Conséquences pratiques :**

- **Aucune zone ?** Augmentez `ConfluenceTolPct` (3, 5, 8…) : la tolérance suit l'amplitude, donc le réglage se transporte d'un symbole à l'autre et d'un timeframe à l'autre. À l'inverse, `1.0` rend la détection très sélective.
- Sur indice, la valeur 15 de la 2.00 donnait 0,15 de prix (bug d'unité) : plus aucune zone ne pouvait apparaître. Le réglage à 15 est désormais un plancher correct, et `ConfluenceTolPct = 2` suffit à faire apparaître les grappes H4/H1/M15.
- **Timing** : les zones sont recalculées au clic sur [ZONES], à chaque nouvelle bougie et à chaque changement de plus haut / plus bas de référence — jamais à chaque tick.

#### Rendu des zones

Corrections 2.01, qui expliquent pourquoi les zones de la 2.00 restaient souvent invisibles :

- **Fenêtre de temps bornée** : la zone commence au plus tôt 3 jours avant l'instant présent (et non à la date du plus bas, qui peut précéder l'historique chargé — un rectangle commençant avant l'historique n'est pas dessiné par le terminal). Elle se termine à +7 jours si `ExtendLines = true`, sinon à l'instant présent.
- **Remplissage par canal alpha** dans `OBJPROP_BGCOLOR` (la transparence est convertie en alpha 0..255), avec un contour de 2 px dans la couleur du type de confluence.
- **Épaisseur minimale** : un quart de la tolérance, centrée sur la paire. Deux niveaux exactement confondus (deux 0 % par exemple) donnent donc une bande lisible au lieu d'un trait d'un pixel.
- Dessinées en arrière-plan, non sélectionnables, sans entrée dans la liste des objets.

### Paramètres de la couche Fibonacci

| Paramètre | Rôle |
|---|---|
| `FiboEnabled` | Active ou non toute la couche Fibonacci |
| `FiboConfluencePoints` | Plancher absolu de la tolérance, en points de l'instrument (voir tableau ci-dessus) |
| `ConfluenceTolPct` | Tolérance relative, en % de l'amplitude du plus large des deux TF comparés (défaut 2.0) |
| `ConfluenceIntraTF` | Ajoute les paires de niveaux d'un même timeframe (défaut `false`) |
| `ConfluenceTransparency` | Transparence des zones de confluence (0..100) |
| `ConfluenceRetrColor` / `ConfluenceExtUpColor` / `ConfluenceExtDownColor` | Couleurs selon le type de niveaux en confluence |
| `FiboRetrColor` / `FiboExtUpColor` / `FiboExtDownColor` / `FiboMainColor` | Couleurs des lignes de niveaux |
| `FiboLineStyle` / `MainLineWidth` | Style des lignes de niveaux / épaisseur de la ligne principale |
| `TFn_FiboWidth` | Épaisseur des lignes Fibonacci du timeframe *n* |

### Personnalisation des étiquettes

Groupe **FIBONACCI LABELS** : police (Arial, taille `LabelFontSize`), couleur `LabelTextColor`, ancrage `FiboLabelAnchor` (`ANCHOR_LEFT` = étiquette à droite de la ligne, autre valeur = à gauche) et décalage `LabelOffset` en bougies.

Avec `AutoAdjustLabels = true`, le décalage est réduit automatiquement quand le graphique est très dézoomé (1 bougie sous 50 bougies visibles, 2 bougies sous 100) : les étiquettes restent lisibles et ne partent pas hors écran. La géométrie des étiquettes est recalculée à chaque nouvelle bougie, donc elles suivent le zoom et le défilement.

---

## 7. Workflow recommandé

1. **Choisissez un profil de trading** adapté à votre style (`PROFIL_SCALPER`, `PROFIL_DAYTRADER`, `PROFIL_SWING`), ou réglez TF1 / TF2 / TF3 manuellement (`PROFIL_MANUEL`).
2. **Activez d'abord le timeframe le plus large (TF1)** pour situer le contexte général : O/H/L/C de la session précédente, zones de range et d'extension.
3. **Activez progressivement TF2 puis TF3** pour affiner la zone d'intérêt.
4. **Activez le bouton ZONES** pour repérer les grappes de niveaux Fibonacci. Vérifiez dans l'onglet Experts le nombre de zones trouvées : s'il est nul alors que des niveaux sont affichés, augmentez `ConfluenceTolPct` (3 puis 5).
5. **Surveillez les cassures automatiques** : lorsqu'une session casse son high/low, les niveaux de cette session se recalculent seuls.
6. **Croisez les deux couches** : un prix qui atteint une zone de confluence Fibonacci *et* le high de la session précédente d'un timeframe supérieur est un **point de décision**, pas un signal d'entrée en soi.

---

## 8. Notes techniques

- **Aucune dépendance externe** : un seul fichier `.mq5`, aucune bibliothèque, aucun indicateur auxiliaire, aucun accès fichier.
- **Pas de buffer** : `indicator_buffers 0` / `indicator_plots 0`. L'indicateur ne produit aucune valeur dans la fenêtre de données ; tout passe par des objets graphiques.

### Préfixes des objets

Tous les objets sont préfixés `K3_` pour éviter toute collision avec d'autres indicateurs ou avec vos objets manuels :

| Préfixe | Objets |
|---|---|
| `K3_Dashboard` | Panneau du tableau de bord |
| `K3_ConfBtn` | Bouton [ZONES] |
| `K3_ZoneTF0/1/2` | Boutons TF1/TF2/TF3 |
| `K3_OHLC_TFn_Sm_*` | Lignes O/H/L/C et zones de la session *m* du timeframe *n* |
| `K3_CUR_TFn_*` | Ligne d'ouverture de la période courante |
| `K3_FIBO_<TF>-*` | Lignes et étiquettes Fibonacci (`K3_FIBO_D1-Retr3`, …) |
| `K3_ConfZone_<TF>-*` | Zones de confluence |

### Désinstallation

`OnDeinit` supprime le panneau, les boutons, toutes les lignes OHLC, toutes les lignes Fibonacci, toutes les zones de confluence et vide les tableaux de suivi. Plus aucun objet résiduel après un retrait de l'indicateur ou un changement de timeframe (correctif 2.01 : la 2.00 laissait les lignes OHLC et les zones).

### Cadence de recalcul

Les niveaux sont réécrits au changement de bougie ou quand le plus haut / plus bas de référence change ; les confluences sont recalculées sur ces mêmes événements et non à chaque tick ; l'ouverture de période courante est limitée à une mise à jour par minute. Un graphique calme ne consomme donc presque rien.

### Robustesse

Amplitude nulle (marché fermé, bougie plate) ignorée ; données non encore chargées ignorées ; auto-réparation du tableau de bord si un autre programme ou une manipulation a supprimé le panneau ou les boutons.

### Validation des paramètres au démarrage

`INIT_PARAMETERS_INCORRECT` + message dans l'onglet Experts, pour :

- `HistoricalSessions` entre 1 et 10 ;
- `ZoneTransparency` et `ConfluenceTransparency` entre 0 et 100 ;
- `Dashboard_X` / `Dashboard_Y` positifs, `Dashboard_Width` / `Dashboard_Height` non nuls ;
- trois timeframes distincts.

**Changement de timeframe du graphique** : l'indicateur est désinitialisé puis réinitialisé proprement ; rien ne subsiste, les boutons repartent éteints.

**Nom court** : `K-OHLC+FIBO-3TF v2.01`, visible sur le graphique et dans la liste des indicateurs.

### Limites connues

- Confluence entre deux timeframes différents uniquement (le mode intra-TF existe en option).
- Aucune alerte, aucun son, aucune notification : l'indicateur n'avertit pas d'une entrée en zone.
- Aucune donnée historique des zones : elles sont recalculées, jamais archivées.
- Un seul symbole à la fois (celui du graphique).

---

## 9. Crédits et licence

### Origine

Indicateur basé sur la suite **K-Equinoxe** (indicateurs propriétaires), © Krysopée, représentée par Jean-Luc Manzaroli, dans une version adaptée et rendue librement configurable (3 timeframes au choix, profils de trading, zones de confluence) pour un usage communautaire.

### Licence du code publié ici

Le code source de cette adaptation — le fichier `K-OHLC+FIBO-3TF.mq5` de ce dépôt — est distribué sous **licence MIT**. Le texte intégral, qui fait seul foi, se trouve dans le fichier [LICENSE](LICENSE).

En résumé :

- vous pouvez utiliser, copier, modifier, fusionner, publier, distribuer et vendre ce code, y compris dans un produit commercial ;
- une seule obligation : conserver la mention de copyright et le texte de la licence dans toutes les copies ou parties substantielles du logiciel ;
- le logiciel est fourni « en l'état », sans garantie d'aucune sorte, expresse ou implicite.

Le fichier `.mq5` porte en en-tête la ligne `SPDX-License-Identifier: MIT` et le renvoi au fichier `LICENSE`.

### Ce que la licence MIT ne couvre pas

La licence MIT porte sur **cette adaptation communautaire**, pas sur la suite dont elle est issue. Restent la propriété de leurs titulaires :

- la suite **K-Equinoxe** et ses indicateurs propriétaires, dont les versions commerciales **K-V2FIBO…**, ainsi que leurs noms et identités visuelles ;
- la marque **Krysopée** et le nom de l'auteur.

Autrement dit : ce fichier peut être republié, modifié et vendu librement, mais la suite K-Equinoxe ne peut pas être revendiquée ni présentée comme un travail de ses auteurs.

### Avertissement

> [!CAUTION]
> Le code est fourni en l'état, sans garantie de résultat. Ce n'est pas un conseil en investissement : les niveaux affichés sont des repères techniques, pas des signaux d'achat ou de vente. Un backtest réussi ne garantit pas les performances futures.

---

## Annexe A — Journal des versions

### 2.01 — correctifs (30 novembre 2026)

Aucun input renommé, aucune fonctionnalité retirée, préfixes d'objets inchangés. Les `.set` de la 2.00 restent valides, sauf `FiboConfluencePoints` à remettre à 15 si vous l'aviez compensé.

| # | Correctif | Effet visible |
|---|---|---|
| 1 | `OnDeinit` complet (OHLC, zones de confluence, tableaux) | Plus de lignes fantômes après retrait de l'indicateur ou changement de TF |
| 2 | Seuil de confluence : unité corrigée et adaptée au symbole | Les zones apparaissent enfin sur les indices ; le FX conserve une sensibilité correcte |
| 3 | Zones de confluence réellement rendues (fenêtre bornée -3 j / +7 j, remplissage alpha, contour 2 px, épaisseur minimale) | Zones visibles au lieu de rectangles inexistants ou d'un trait d'un pixel |
| 3 bis | Détection inter-timeframes + tolérance relative `ConfluenceTolPct` ; boucle sans accolades corrigée (elle lisait `fibo_data[3]`, donc aucune zone n'était produite) | Le bouton [ZONES] affiche enfin des zones |
| 4 | Confluences recalculées sur changement de niveau ou nouvelle bougie | Plus de recalcul à chaque tick, moins de charge CPU |
| 5 | Ouverture de période courante limitée à 1 mise à jour / minute, forcée au clic | Idem |
| 6 | `OBJPROP_STATE` remis à `false` après clic | Les boutons ne restent plus enfoncés |
| 7 | Validation des inputs dans `OnInit` | Refus explicite au lieu d'un dépassement de tableau |
| 8 | Style, épaisseur, `RAY_RIGHT` et `FILL` réaffirmés dans les branches de mise à jour | Un changement de paramètre s'applique sans rechargement |
| 9 | Étiquettes d'extension ancrées au-dessus (+) / en dessous (-), géométrie réécrite à chaque barre | Libellés lisibles et bien placés, qui suivent zoom et défilement |
| 10 | `EnsureObjects()` : panneau et boutons recréés s'ils ont disparu | Auto-réparation du tableau de bord |
| 11 | Refus d'initialisation si deux timeframes identiques | Message explicite au lieu d'un écrasement silencieux des objets |
| 12 | Divers : nom court `… v2.01` affiché, garde sur une amplitude nulle (marché fermé) | Identification et robustesse |

### 2.00 — version diffusée

Version communautaire initiale : trois timeframes libres ou par profil, couche OHLC multi-session, couche Fibonacci avec extensions, zones de confluence, tableau de bord à quatre boutons.

---

## Annexe B — Référence des paramètres

| Groupe | Paramètre | Défaut | Rôle / contrainte |
|---|---|---|---|
| **PROFIL DE TRADING** | `TF_Profile` | `PROFIL_MANUEL` | Profil prédéfini ; écrase `TFn_Period` s'il n'est pas `MANUEL` |
| **FIBONACCI SETTINGS** | `FiboEnabled` | `true` | Active la couche Fibonacci |
| | `FiboRetrColor`, `FiboExtUpColor`, `FiboExtDownColor`, `FiboMainColor` | gris / rouge / vert / noir | Couleurs des niveaux |
| | `FiboLineStyle`, `MainLineWidth` | pointillé / 2 | Style et épaisseur |
| **FIBONACCI LABELS** | `FiboLabelAnchor` | `ANCHOR_LEFT` | Côté d'ancrage des étiquettes |
| | `AutoAdjustLabels`, `LabelFontSize`, `LabelTextColor`, `LabelOffset` | `true` / 8 / noir / 3 | Position et style des étiquettes |
| **CONFLUENCE ZONES** | `FiboConfluencePoints` | 15 | Plancher absolu de la tolérance, en points de l'instrument (cf. [§6](#zones-de-confluence)) |
| | `ConfluenceTolPct` | 2.0 | Tolérance en % de l'amplitude du plus large des deux TF comparés (0 = plancher seul) |
| | `ConfluenceIntraTF` | `false` | Ajoute les paires de niveaux d'un même timeframe |
| | `ConfluenceTransparency` | 70 | Transparence 0..100 |
| | `ConfluenceRetrColor`, `ConfluenceExtUpColor`, `ConfluenceExtDownColor` | jaune / orange / aqua | Couleur selon le type de confluence |
| **TF1 / TF2 / TF3 SETTINGS** | `TFn_Period` | MN1 / W1 / D1 | Timeframe du slot *n* (utilisé si profil MANUEL) |
| | `TFn_OpenColor`, `TFn_HighColor`, `TFn_LowColor`, `TFn_CloseColor` | — | Couleurs O/H/L/C du slot *n* |
| | `TFn_LineWidth`, `TFn_FiboWidth` | 6/5/4, 3/3/2 | Épaisseurs des lignes |
| | `TFn_CurrentOpenColor`, `TFn_CurrentOpenWidth` | noir, 6/5/4 | Ligne d'ouverture de période |
| **OHLC SETTINGS** | `OHLCEnabled` | `true` | Active la couche OHLC |
| | `ShowLines` | `true` | Lignes O/H/L/C (zones conservées) |
| | `HistoricalSessions` | 3 | Nombre de sessions, 1..10 |
| **ZONES SETTINGS** | `ZoneTransparency` | 90 | Transparence 0..100 |
| | `RangeBullishColor`, `RangeBearishColor` | vert / rouge | Couleur de la zone de range |
| | `ResistZoneColor`, `SupportZoneColor` | rose clair / vert clair | Couleurs des zones |
| **CURRENT PERIOD OPEN** | `ShowCurrentOpen` | `true` | Affiche l'open de la bougie en cours |
| | `CurrentOpenStyle_Param` | 4 | Style de ligne (`ENUM_LINE_STYLE`) |
| **DASHBOARD SETTINGS** | `Dashboard_X`, `Dashboard_Y` | 10, 600 | Position du panneau (positifs) |
| | `Dashboard_Width`, `Dashboard_Height` | 160, 70 | Taille du panneau (non nulle) |
| **STYLE** | `ExtendLines` | `true` | Prolonge lignes et zones vers la droite |

---

<div align="center">

Pour toute question, suggestion ou contribution, ouvrez une **issue** sur le dépôt GitHub du projet.

</div>
