# K-OHLC+FIBO-3TF — Guide d'utilisation

**Version 2.00** — Indicateur autonome pour MetaTrader 5
Basé sur la suite K-Equinoxe (indicateurs propriétaires) © Krysopée, représentée par Jean-Luc Manzaroli — adaptation communautaire librement configurable

---

## 1. Présentation

K-OHLC+FIBO-3TF est un indicateur MT5 qui superpose sur un même graphique deux couches d'analyse complémentaires, calculées simultanément sur **trois unités de temps (timeframes) que vous choisissez librement** :

- **OHLC multi-TF** : niveaux Open / High / Low / Close des sessions passées de chaque timeframe, avec zones de range, de support et de résistance, et détection automatique des cassures (breakouts).
- **Fibonacci multi-TF** : retracements et extensions calculés sur le dernier plus haut/plus bas de chaque timeframe, avec détection automatique des **zones de confluence** entre timeframes.

L'indicateur est entièrement autonome : il ne dépend d'aucun fichier externe, d'aucune bibliothèque, d'aucun autre indicateur. Un seul fichier `.mq5` suffit.

---

## 2. Installation

1. Copier `K-OHLC+FIBO-3TF.mq5` dans le dossier `MQL5/Indicators` de votre terminal MT5 (accessible via *Fichier > Ouvrir le dossier des données*).
2. Redémarrer MetaEditor ou faire un clic droit sur le fichier dans MetaEditor puis **Compiler**.
3. Dans MT5, glisser l'indicateur depuis le Navigateur sur le graphique souhaité.
4. Ajuster les paramètres à l'ouverture (voir sections suivantes), puis valider.

L'indicateur ne trace rien tant que vous n'avez pas activé au moins un timeframe via le tableau de bord (voir section 4).

---

## 3. Choix des timeframes analysés

Deux façons de définir les trois timeframes suivis (TF1, TF2, TF3) :

### a) Profils prédéfinis (`TF_Profile`)

| Profil | TF1 | TF2 | TF3 |
|---|---|---|---|
| **Manuel** | selon vos réglages TF1/TF2/TF3 | — | — |
| **Scalper** | M15 | M5 | M1 |
| **Daytrader** | H4 | H1 | M15 |
| **Swing** | MN1 (mensuel) | W1 (hebdo) | D1 (journalier) |

### b) Réglage manuel

Si `TF_Profile = MANUEL`, chaque timeframe est réglé indépendamment dans les groupes de paramètres **TF1 SETTINGS**, **TF2 SETTINGS**, **TF3 SETTINGS** (choix parmi M1 à MN1), avec pour chacun :
- couleurs distinctes pour Open / High / Low / Close,
- épaisseur des lignes OHLC,
- épaisseur des lignes Fibonacci,
- couleur et épaisseur de la ligne "ouverture de la période en cours".

Les valeurs par défaut correspondent à un profil swing (MN1 / W1 / D1), personnalisable librement.

---

## 4. Le tableau de bord (dashboard)

Un panneau apparaît sur le graphique (position et taille réglables via `Dashboard_X`, `Dashboard_Y`, `Dashboard_Width`, `Dashboard_Height`) avec 4 boutons :

- **[TF1] [TF2] [TF3]** — un bouton par timeframe. Cliquer active/désactive l'affichage complet (OHLC + Fibonacci) de ce timeframe. Bouton vert = actif.
- **[ZONES]** — active/désactive globalement l'affichage des **zones de confluence Fibonacci** entre les trois timeframes (voir section 6). Ce bouton recalcule au passage les niveaux Fibonacci des trois TF pour la détection, même si un TF n'est pas individuellement activé.

Rien ne s'affiche par défaut à l'ouverture : cliquez sur les boutons TF souhaités pour faire apparaître les niveaux.

---

## 5. Couche OHLC

Pour chaque timeframe activé, l'indicateur affiche les données de la **dernière session clôturée** (et, si `HistoricalSessions` > 1, des sessions précédentes) :

- 4 lignes horizontales : **O**pen, **H**igh, **L**ow, **C**lose, avec étiquette de prix.
- **Zone de range** : rectangle entre l'ouverture et la clôture de la session (vert = haussière, rouge = baissière par défaut).
- **Zone de résistance** : entre la clôture (ou l'ouverture, selon le sens de la session) et le plus haut.
- **Zone de support** : entre le plus bas et l'ouverture (ou la clôture).
- **Ouverture de la période en cours** : ligne distincte, mise à jour en temps réel, montrant l'open de la bougie en formation sur ce timeframe (activable/désactivable via `ShowCurrentOpen`).

### Paramètres clés

| Paramètre | Rôle |
|---|---|
| `HistoricalSessions` | Nombre de sessions passées conservées à l'écran (max 10) |
| `ShowLines` | Afficher ou non les lignes O/H/L/C |
| `ZoneTransparency` | Transparence des zones de range/support/résistance |
| `RangeBullishColor` / `RangeBearishColor` | Couleurs de la zone de range selon le sens |
| `ResistZoneColor` / `SupportZoneColor` | Couleurs des zones support/résistance |

### Détection de cassure (breakout)

À chaque nouvelle bougie du timeframe suivi, l'indicateur vérifie si la clôture précédente a dépassé le high ou le low de la session active. Si oui, une nouvelle session est calculée automatiquement et les niveaux sont redessinés — sans intervention de votre part.

---

## 6. Couche Fibonacci

Pour chaque timeframe activé, l'indicateur trace un retracement/extension Fibonacci basé sur le **dernier plus haut et plus bas clôturés** de ce timeframe :

- **Retracements** : 23.6 % / 38.2 % / 50 % / 61.8 % / 78.6 %
- **Extensions haussières** : +127.2 % / +161.8 % / +261.8 % / +361.8 %
- **Extensions baissières** : symétriques, sous le plus bas
- Une **ligne principale** relie le plus bas au plus haut ayant servi de base au calcul.
- Chaque niveau porte une étiquette avec le préfixe du timeframe et le prix exact.

### Zones de confluence

Quand le bouton **[ZONES]** du tableau de bord est activé, l'indicateur compare les niveaux Fibonacci des trois timeframes deux à deux. Si deux niveaux (de TF différents ou non) sont distants de moins de `FiboConfluencePoints` points, une **zone rectangulaire de confluence** est tracée entre les deux — signalant une zone de prix où plusieurs logiques techniques se superposent.

| Paramètre | Rôle |
|---|---|
| `FiboConfluencePoints` | Distance maximale (en points) entre deux niveaux pour qu'ils soient considérés en confluence |
| `ConfluenceRetrColor` / `ConfluenceExtUpColor` / `ConfluenceExtDownColor` | Couleurs selon le type de niveaux en confluence |
| `ConfluenceTransparency` | Transparence des zones de confluence |

### Personnalisation visuelle

`FiboRetrColor`, `FiboExtUpColor`, `FiboExtDownColor`, `FiboMainColor`, `FiboLineStyle`, `MainLineWidth` permettent d'adapter le rendu à votre charte graphique. Les étiquettes (police, taille, ancrage, décalage) se règlent dans le groupe **FIBONACCI LABELS**, avec un ajustement automatique de la position selon le zoom du graphique si `AutoAdjustLabels = true`.

---

## 7. Workflow recommandé

1. Choisissez un profil de trading adapté à votre style (`PROFIL_SCALPER`, `PROFIL_DAYTRADER`, `PROFIL_SWING`), ou réglez TF1/TF2/TF3 manuellement.
2. Activez d'abord le timeframe le plus large (TF1) pour situer le contexte général.
3. Activez progressivement TF2 puis TF3 pour affiner la zone d'intérêt.
4. Activez le bouton **ZONES** pour repérer les confluences entre les trois timeframes — ce sont typiquement les niveaux de prix les plus significatifs.
5. Surveillez les cassures automatiques : lorsqu'une session casse son high/low, les niveaux de cette session se recalculent seuls.

---

## 8. Notes techniques

- Aucune dépendance externe : un seul fichier `.mq5`, aucune bibliothèque à installer.
- Tous les objets graphiques sont préfixés (`K3_...`) pour éviter toute collision avec d'autres indicateurs ou objets manuels sur le même graphique.
- La désinstallation de l'indicateur (`OnDeinit`) supprime automatiquement tous les objets qu'il a créés, sans laisser de résidus sur le graphique.
- Les calculs lourds (repositionnement des lignes, étiquettes) ne sont refaits qu'au changement de bougie, pas à chaque tick, pour limiter la charge CPU.

## 9. Crédits et licence

Indicateur basé sur la suite K-Equinoxe (indicateurs propriétaires), © Krysopée, représentée par Jean-Luc Manzaroli, dans une version adaptée et rendue librement configurable (3 timeframes au choix, profils de trading, zones de confluence) pour un usage communautaire libre et gratuit.

---

*Pour toute question, suggestion ou contribution, ouvrez une issue sur le dépôt GitHub du projet.*
