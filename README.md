# K-OHLC+FIBO-3TF

**Indicateur MT5 gratuit — OHLC et Fibonacci multi-timeframe, 3 timeframes librement configurables.**

Basé sur la suite K-Equinoxe (indicateurs propriétaires) © Krysopée, représentée par Jean-Luc Manzaroli — adaptation communautaire, autonome, sans aucune dépendance externe.

## Avertissement

[#avertissement](#avertissement)

**Cet indicateur est un outil d'aide à la lecture graphique. Ce n'est en aucun cas un conseil en investissement, une recommandation de trading, ni une garantie de performance.**

- Les niveaux OHLC, les zones Fibonacci et les confluences affichées sont des constructions techniques calculées sur des données historiques — elles ne prédisent pas les mouvements futurs du marché.
- Le trading sur les marchés financiers comporte un risque de perte en capital. Les performances passées ne préjugent pas des performances futures.
- Cet outil est distribué à titre gratuit et communautaire, sous licence MIT (voir `LICENSE`), **sans garantie d'exactitude, de fiabilité ou d'adéquation à un objectif particulier**. Son utilisation relève de la seule responsabilité de l'utilisateur.
- Krysopée et ses représentants ne sauraient être tenus responsables de décisions de trading prises sur la base de cet indicateur.

Si vous n'êtes pas certain de la manière d'interpréter ces informations dans votre propre stratégie, consultez un conseiller financier qualifié avant toute prise de décision.
---

## En bref

K-OHLC+FIBO-3TF superpose sur un même graphique, pour **trois timeframes de votre choix** (scalping, day trading ou swing) :

- les niveaux **Open / High / Low / Close** des sessions passées, avec zones de range, de support et de résistance, et détection automatique des cassures ;
- des **retracements et extensions Fibonacci** calculés sur le dernier plus haut/bas de chaque timeframe ;
- une détection automatique des **zones de confluence** entre les Fibonacci des trois timeframes.

Un tableau de bord interactif directement sur le graphique permet d'activer/désactiver chaque timeframe et les zones de confluence en un clic.

## Aperçu

<p align="center">
  <img src="1.png" width="45%" alt="Tableau de bord de l'indicateur" />
  <img src="2.png" width="45%" alt="Niveaux mensuels en journalier" />
</p>
<p align="center">
  <img src="3.png" width="45%" alt="Niveaux hebdomadaires en H1" />
  <img src="4.png" width="45%" alt="Niveaux D1 en M30" />
</p>
<p align="center">
  <img src="5.png" width="45%" alt="Zones de confluence (bouton ZONES) en M30" />
  <img src="6.png" width="45%" alt="Sélection du profil de trading dans les paramètres" />
</p>

*De gauche à droite, de haut en bas : le tableau de bord sur le graphique · niveaux mensuels affichés en timeframe journalier · niveaux hebdomadaires affichés en H1 · niveaux journaliers affichés en M30 · zones de confluence activées via le bouton "ZONES" en M30 · écran de sélection du profil de trading (Manuel / Scalper / Daytrader / Swing) dans les paramètres de l'indicateur.*

## Installation

1. Copier `K-OHLC+FIBO-3TF.mq5` dans le dossier `MQL5/Indicators` de votre terminal MT5 (*Fichier > Ouvrir le dossier des données*).
2. Compiler dans MetaEditor.
3. Glisser l'indicateur sur un graphique.
4. Choisir un profil de trading (Scalper / Daytrader / Swing) ou régler les 3 timeframes manuellement.
5. Activer les timeframes voulus via les boutons du tableau de bord.

## Guide d'utilisation complet

Toutes les options, réglages et le fonctionnement détaillé des couches OHLC et Fibonacci sont décrits dans :
👉 [`docs/GUIDE-UTILISATION.md`](docs/GUIDE-UTILISATION.md)

## Licence

Distribué sous licence MIT — libre d'utilisation, de modification et de redistribution. Voir [`LICENSE`](LICENSE).

## Crédits

Basé sur la suite K-Equinoxe (indicateurs propriétaires), © Krysopée, représentée par Jean-Luc Manzaroli, adaptée et étendue pour un usage communautaire libre.

## Contribuer

Les suggestions, retours d'utilisation et pull requests sont bienvenus via l'onglet *Issues* du dépôt.
