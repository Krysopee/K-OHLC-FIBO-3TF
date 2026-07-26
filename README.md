# K-OHLC+FIBO-3TF

**Indicateur MT5 gratuit — OHLC et Fibonacci multi-timeframe, 3 timeframes librement configurables.**

Basé sur la suite K-Equinoxe (indicateurs propriétaires) © Krysopée, représentée par Jean-Luc Manzaroli — adaptation communautaire, autonome, sans aucune dépendance externe.

---

## En bref

K-OHLC+FIBO-3TF superpose sur un même graphique, pour **trois timeframes de votre choix** (scalping, day trading ou swing) :

- les niveaux **Open / High / Low / Close** des sessions passées, avec zones de range, de support et de résistance, et détection automatique des cassures ;
- des **retracements et extensions Fibonacci** calculés sur le dernier plus haut/bas de chaque timeframe ;
- une détection automatique des **zones de confluence** entre les Fibonacci des trois timeframes.

Un tableau de bord interactif directement sur le graphique permet d'activer/désactiver chaque timeframe et les zones de confluence en un clic.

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
