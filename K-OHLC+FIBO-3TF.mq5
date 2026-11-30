//+------------------------------------------------------------------+
//| K-OHLC+FIBO-3TF.mq5                                              |
//| Basé sur la suite K-Equinoxe (indicateurs propriétaires)          |
//| (c) Krysopée, représentée par Jean-Luc Manzaroli                 |
//| Version adaptable communautaire — 3 TF librement configurables   |
//| Version 2.01 — Indicateur autonome (sans dépendance externe)     |
//|                                                                  |
//| SPDX-License-Identifier: MIT                                     |
//| Licence : MIT — voir le fichier LICENSE du depot.                |
//| La suite K-Equinoxe d'origine reste la propriete de Krysopee ;   |
//| la licence MIT ne couvre que cette adaptation communautaire.     |
//+------------------------------------------------------------------+
#property copyright "(c) Krysopée, représentée par Jean-Luc Manzaroli — adaptation communautaire"
#property version   "2.01"
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0
//+------------------------------------------------------------------+
//| CHANGELOG v2.01 — correctifs, aucune fonctionnalité retirée      |
//|                                                                  |
//|  1. OnDeinit complet. La v2.00 ne retirait que le dashboard, les  |
//|     boutons et les niveaux Fibonacci : les lignes OHLC et les     |
//|     zones de confluence restaient sur le graphique après un       |
//|     changement de timeframe ou un retrait de l'indicateur.        |
//|  2. Seuil de confluence corrigé. FiboConfluencePoints était       |
//|     multiplié par _Point (0.01 sur un indice) : 15 valait 0.15 de |
//|     prix au lieu de 15.00. Le seuil suit desormais le symbole.      |
//|  3. Zones de confluence réellement rendues : fenêtre bornée        |
//|     (début à -3 jours au plus tôt, fin à +7 jours), remplissage    |
//|     par canal alpha dans OBJPROP_BGCOLOR, contour 2 px, hauteur    |
//|     minimale de 2 points. Un rectangle commençant avant           |
//|     l'historique chargé n'est pas dessiné par le terminal.         |
//|  4. Confluences recalculées sur changement de niveau ou nouvelle   |
//|     barre, et non plus à chaque tick.                             |
//|  5. Open de période courante : mise à jour limitée à 1x/minute,    |
//|     forcée sur clic bouton et à la première passe.                |
//|  6. Boutons : OBJPROP_STATE remis à false après chaque clic (le    |
//|     bouton ne reste plus enfoncé).                                |
//|  7. Validation des inputs dans OnInit (INIT_PARAMETERS_INCORRECT) |
//|     au lieu d'un dépassement de tableau sur HistoricalSessions.    |
//|  8. Style, épaisseur, RAY_RIGHT et FILL réaffirmés dans les        |
//|     branches de mise à jour : un changement d'input est pris en    |
//|     compte sans réinitialisation.                                 |
//|  9. Libellés : ancrage des extensions (au-dessus pour +, en        |
//|     dessous pour -) et repositionnement à chaque nouvelle barre.   |
//| 10. EnsureObjects() : dashboard et boutons recréés s'ils ont été   |
//|     supprimés à la main ou par un autre programme.                 |
//| 11. Refus d'initialisation si deux TF identiques sont choisis :    |
//|     les préfixes d'objets entraient en collision et le second jeu  |
//|     écrasait le premier.                                          |
//| 12. Confluences : detection INTER-TF (paires voisines de TF        |
//|     differents) et tolerance relative a l'amplitude                |
//|     (ConfluenceTolPct). Correction d'une boucle sans accolades qui |
//|     laissait la detection hors boucle (lecture de fibo_data[3]) :  |
//|     aucune zone n'etait produite.                                  |
//|                                                                  |
//| Aucun input n'est renommé ni supprimé : les .set existants         |
//| restent valides. Les préfixes d'objets (K3_) sont inchangés.       |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| CHOIX DES TIMEFRAMES (scalper / daytrader / swingueur)           |
//+------------------------------------------------------------------+
enum ENUM_KOHLC_TF
  {
   KTF_M1   = 0,
   KTF_M5   = 1,
   KTF_M15  = 2,
   KTF_M30  = 3,
   KTF_H1   = 4,
   KTF_H4   = 5,
   KTF_D1   = 6,
   KTF_W1   = 7,
   KTF_MN1  = 8
  };
//+------------------------------------------------------------------+
//| PROFIL DE TRADING — remplace TF1/TF2/TF3 si différent de MANUEL  |
//+------------------------------------------------------------------+
enum ENUM_KOHLC_PROFILE
  {
   PROFIL_MANUEL     = 0, // Manuel — utilise TF1/TF2/TF3 ci-dessous
   PROFIL_SCALPER    = 1, // Scalper — M15 / M5 / M1
   PROFIL_DAYTRADER  = 2, // Daytrader — H4 / H1 / M15
   PROFIL_SWING      = 3  // Swing — MN1 / W1 / D1
  };
input group "=== PROFIL DE TRADING ==="
input ENUM_KOHLC_PROFILE TF_Profile = PROFIL_MANUEL;
//+------------------------------------------------------------------+
//| PARAMÈTRES FIBONACCI (communs aux 3 TF)                          |
//+------------------------------------------------------------------+
input group "=== FIBONACCI SETTINGS ==="
input bool             FiboEnabled            = true;
input color            FiboRetrColor          = clrGray;
input color            FiboExtUpColor         = clrRed;
input color            FiboExtDownColor       = clrLimeGreen;
input color            FiboMainColor          = clrBlack;
input ENUM_LINE_STYLE  FiboLineStyle          = STYLE_DOT;
input int              MainLineWidth          = 2;
input group "=== FIBONACCI LABELS ==="
input ENUM_ANCHOR_POINT FiboLabelAnchor = ANCHOR_LEFT;
input bool  AutoAdjustLabels = true;
input int   LabelFontSize    = 8;
input color LabelTextColor   = clrBlack;
input int   LabelOffset      = 3;
input group "=== CONFLUENCE ZONES ==="
// --- Detection inter-timeframes (v2.01) ---
input int    FiboConfluencePoints  = 15;
// v2.01 : la detection compare des niveaux de TIMEFRAMES DIFFERENTS. La
// tolerance d'une paire vaut ConfluenceTolPct % de l'amplitude du plus large
// des deux TF compares, avec un plancher absolu de FiboConfluencePoints
// (exprime en points de l'instrument : 1 point = 1.00 de prix sur un indice
// a 2 decimales, _Point ailleurs).
input double ConfluenceTolPct      = 2.0;
input bool   ConfluenceIntraTF     = false;
input int   ConfluenceTransparency = 70;
input color ConfluenceRetrColor    = clrYellow;
input color ConfluenceExtUpColor   = clrOrange;
input color ConfluenceExtDownColor = clrAqua;
//+------------------------------------------------------------------+
//| TF1 — par défaut MN1 (profil swing)                              |
//+------------------------------------------------------------------+
input group "=== TF1 SETTINGS — utilisé si Profil=MANUEL (defaut: swing / MN1) ==="
input ENUM_KOHLC_TF TF1_Period          = KTF_MN1;
input color         TF1_OpenColor       = clrBlack;
input color         TF1_HighColor       = clrCrimson;
input color         TF1_LowColor        = clrLimeGreen;
input color         TF1_CloseColor      = clrDodgerBlue;
input int           TF1_LineWidth       = 6;
input int           TF1_FiboWidth       = 3;
input color         TF1_CurrentOpenColor= clrBlack;
input int           TF1_CurrentOpenWidth= 6;
//+------------------------------------------------------------------+
//| TF2 — par défaut W1 (profil swing/day)                           |
//+------------------------------------------------------------------+
input group "=== TF2 SETTINGS — utilisé si Profil=MANUEL (defaut: swing-day / W1) ==="
input ENUM_KOHLC_TF TF2_Period          = KTF_W1;
input color         TF2_OpenColor       = clrBlack;
input color         TF2_HighColor       = clrRed;
input color         TF2_LowColor        = clrGreen;
input color         TF2_CloseColor      = clrBlue;
input int           TF2_LineWidth       = 5;
input int           TF2_FiboWidth       = 3;
input color         TF2_CurrentOpenColor= clrBlack;
input int           TF2_CurrentOpenWidth= 5;
//+------------------------------------------------------------------+
//| TF3 — par défaut D1 (profil day)                                 |
//+------------------------------------------------------------------+
input group "=== TF3 SETTINGS — utilisé si Profil=MANUEL (defaut: day / D1) ==="
input ENUM_KOHLC_TF TF3_Period          = KTF_D1;
input color         TF3_OpenColor       = clrBlack;
input color         TF3_HighColor       = clrMaroon;
input color         TF3_LowColor        = clrDarkGreen;
input color         TF3_CloseColor      = clrNavy;
input int           TF3_LineWidth       = 4;
input int           TF3_FiboWidth       = 2;
input color         TF3_CurrentOpenColor= clrBlack;
input int           TF3_CurrentOpenWidth= 4;
//+------------------------------------------------------------------+
//| PARAMÈTRES OHLC                                                  |
//+------------------------------------------------------------------+
input group "=== OHLC SETTINGS ==="
input bool OHLCEnabled        = true;
input bool ShowLines          = true;
input int  HistoricalSessions = 3;   // v2.01 : borné à 1..10 (refus d'init hors bornes)
input group "=== ZONES SETTINGS ==="
input int   ZoneTransparency  = 90;
input color RangeBullishColor = clrLimeGreen;
input color RangeBearishColor = clrCrimson;
input color ResistZoneColor   = clrLightPink;
input color SupportZoneColor  = clrLightGreen;
//+------------------------------------------------------------------+
//| CURRENT PERIOD OPEN                                              |
//+------------------------------------------------------------------+
input group "=== CURRENT PERIOD OPEN ==="
input bool  ShowCurrentOpen        = true;
input int   CurrentOpenStyle_Param = 4;
input group "=== DASHBOARD SETTINGS ==="
input int Dashboard_X      = 10;
input int Dashboard_Y      = 600;
input int Dashboard_Width  = 160;
input int Dashboard_Height = 70;
input group "=== STYLE ==="
input bool ExtendLines = true;
//+------------------------------------------------------------------+
//| CONSTANTES — Préfixes locaux (autonomes)                         |
//+------------------------------------------------------------------+
double FiboRetr[] = {0.236, 0.382, 0.5, 0.618, 0.786};
double FiboExt[]  = {1.272, 1.618, 2.618, 3.618};

// Identité du programme (nom court et journaux)
#define KOHLC_NAME          "K-OHLC+FIBO-3TF"
#define KOHLC_VERSION       "2.01"

#define FIBO_PREFIX          "K3_FIBO_"
#define DASHBOARD_PANEL       "K3_Dashboard"
#define CONFLUENCE_BTN         "K3_ConfBtn"
#define CONFLUENCE_PREFIX      "K3_ConfZone_"
#define OHLC_PREFIX_BASE        "K3_OHLC_TF"   // + index + "_"
#define CURRENT_PREFIX_BASE     "K3_CUR_TF"    // + index + "_"

// v2.01 : bornes de temps et de hauteur des zones de confluence.
// Un rectangle qui commence avant l'historique chargé n'est pas rendu
// par le terminal : c'est la cause racine des zones invisibles.
#define CONF_BACK_DAYS        3
#define CONF_FWD_DAYS         7
#define CONF_MIN_HEIGHT_PTS   2.0

string ZoneBtnNames[3]  = {"K3_ZoneTF0", "K3_ZoneTF1", "K3_ZoneTF2"};
string ZoneBtnLabels[3]; // rempli dynamiquement dans OnInit selon le TF choisi
//+------------------------------------------------------------------+
//| STRUCTURES                                                       |
//+------------------------------------------------------------------+
struct FiboData
  {
   double            high;
   double            low;
   datetime          time_high;
   datetime          time_low;
   bool              valid;
   string            prefix;
   int               line_width;
   bool              show_retracements;
   bool              objects_created;
  };
struct SessionData
  {
   datetime          start_time;
   datetime          end_time;
   double            open;
   double            high;
   double            low;
   double            close;
   bool              is_bullish;
   string            obj_prefix;
   int               slot_index;      // 0, 1 ou 2
   bool              is_active;
   datetime          last_check_time;
   bool              breakout_occurred;
   bool              objects_created;
  };
struct FiboLevel
  {
   double            price;
   int               level_type;
   string            level_name;
   int               tf_index;
  };
struct ConfluenceZone
  {
   double            price1;
   double            price2;
   int               zone_type;
   string            obj_name;
   datetime          time1;
   datetime          time2;
   int               tf_index;
   string            label;      // v2.01 : description lisible ("H4 78.6% / H1 61.8%")
  };
//+------------------------------------------------------------------+
//| VARIABLES GLOBALES                                                |
//+------------------------------------------------------------------+
FiboData    fibo_data[3];
SessionData slot0_sessions[], slot1_sessions[], slot2_sessions[];
bool        zones_visible[3];
bool        first_run = true;

// --- Résolution des 3 TF choisis par l'utilisateur ---
ENUM_TIMEFRAMES g_period[3];
string           g_label[3];
color            g_open_color[3], g_high_color[3], g_low_color[3], g_close_color[3];
int              g_line_width[3];
color            g_current_open_color[3];
int              g_current_open_width[3];

// Cache par barre — calculé une seule fois dans OnCalculate()
datetime g_right_time    = 0;
datetime g_label_time    = 0;
datetime g_last_bar_time = 0;
datetime g_last_current_open = 0;   // v2.01 : throttle de l'open courant (1x/minute)
bool             confluence_zones_visible = false;
ConfluenceZone   confluence_zones[];
//+------------------------------------------------------------------+
//| Conversion ENUM_KOHLC_TF -> ENUM_TIMEFRAMES / libellé             |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES KTF_ToPeriod(ENUM_KOHLC_TF k)
  {
   switch(k)
     {
      case KTF_M1:  return PERIOD_M1;
      case KTF_M5:  return PERIOD_M5;
      case KTF_M15: return PERIOD_M15;
      case KTF_M30: return PERIOD_M30;
      case KTF_H1:  return PERIOD_H1;
      case KTF_H4:  return PERIOD_H4;
      case KTF_D1:  return PERIOD_D1;
      case KTF_W1:  return PERIOD_W1;
      case KTF_MN1: return PERIOD_MN1;
      default:      return PERIOD_D1;
     }
  }
string KTF_ToLabel(ENUM_KOHLC_TF k)
  {
   switch(k)
     {
      case KTF_M1:  return "M1";
      case KTF_M5:  return "M5";
      case KTF_M15: return "M15";
      case KTF_M30: return "M30";
      case KTF_H1:  return "H1";
      case KTF_H4:  return "H4";
      case KTF_D1:  return "D1";
      case KTF_W1:  return "W1";
      case KTF_MN1: return "MN1";
      default:      return "TF";
     }
  }
//+------------------------------------------------------------------+
//| Initialisation SessionData                                       |
//+------------------------------------------------------------------+
void InitSessionData(SessionData &session, string prefix = "", int slot = 0)
  {
   session.start_time       = 0;
   session.end_time         = 0;
   session.open             = 0;
   session.high             = 0;
   session.low              = 0;
   session.close            = 0;
   session.is_bullish       = false;
   session.obj_prefix       = prefix;
   session.slot_index       = slot;
   session.is_active        = false;
   session.last_check_time  = 0;
   session.breakout_occurred= false;
   session.objects_created  = false;
  }

void CopySessionData(const SessionData &source, SessionData &dest)
  {
   dest.start_time        = source.start_time;
   dest.end_time           = source.end_time;
   dest.open               = source.open;
   dest.high               = source.high;
   dest.low                = source.low;
   dest.close              = source.close;
   dest.is_bullish         = source.is_bullish;
   dest.obj_prefix         = source.obj_prefix;
   dest.slot_index         = source.slot_index;
   dest.is_active          = source.is_active;
   dest.last_check_time    = source.last_check_time;
   dest.breakout_occurred  = source.breakout_occurred;
   dest.objects_created    = source.objects_created;
  }
//+------------------------------------------------------------------+
//| Position labels — utilise g_label_time (calculé une fois/barre)  |
//+------------------------------------------------------------------+
void RefreshLabelPosition()
  {
   datetime current_time = iTime(_Symbol, _Period, 0);
   int period_seconds = PeriodSeconds(_Period);
   int offset = LabelOffset;
   if(AutoAdjustLabels)
     {
      int visible_bars = (int)ChartGetInteger(0, CHART_VISIBLE_BARS);
      if(visible_bars < 50) offset = 1;
      else if(visible_bars < 100) offset = 2;
     }
   if(FiboLabelAnchor == ANCHOR_LEFT)
      g_label_time = current_time + (offset * period_seconds);
   else
      g_label_time = current_time - (offset * period_seconds);
  }
//+------------------------------------------------------------------+
//| INITIALISATION                                                    |
//+------------------------------------------------------------------+
int OnInit()
  {
   //--- v2.01 : validation des inputs. On refuse proprement plutôt que
   //    de risquer un dépassement de tableau plus loin.
   if(HistoricalSessions < 1 || HistoricalSessions > 10)
     {
      Print(KOHLC_NAME, " : HistoricalSessions doit être compris entre 1 et 10 (reçu : ",
            HistoricalSessions, ")");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(ConfluenceTransparency < 0 || ConfluenceTransparency > 100 ||
      ZoneTransparency       < 0 || ZoneTransparency       > 100)
     {
      Print(KOHLC_NAME, " : les transparences doivent être comprises entre 0 et 100 (reçu : ConfluenceTransparency=",
            ConfluenceTransparency, ", ZoneTransparency=", ZoneTransparency, ")");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(Dashboard_Width <= 0 || Dashboard_Height <= 0 || Dashboard_X < 0 || Dashboard_Y < 0)
     {
      Print(KOHLC_NAME, " : Dashboard_X/Y doivent être positifs et Dashboard_Width/Height non nuls (reçu : X=",
            Dashboard_X, ", Y=", Dashboard_Y, ", W=", Dashboard_Width, ", H=", Dashboard_Height, ")");
      return(INIT_PARAMETERS_INCORRECT);
     }

   IndicatorSetString(INDICATOR_SHORTNAME, KOHLC_NAME + " v" + KOHLC_VERSION);

// --- Résolution des 3 TF : profil prédéfini ou réglages manuels TF1/TF2/TF3 ---
   ENUM_KOHLC_TF eff_tf1, eff_tf2, eff_tf3;
   switch(TF_Profile)
     {
      case PROFIL_SCALPER:
         eff_tf1 = KTF_M15; eff_tf2 = KTF_M5; eff_tf3 = KTF_M1;
         break;
      case PROFIL_DAYTRADER:
         eff_tf1 = KTF_H4; eff_tf2 = KTF_H1; eff_tf3 = KTF_M15;
         break;
      case PROFIL_SWING:
         eff_tf1 = KTF_MN1; eff_tf2 = KTF_W1; eff_tf3 = KTF_D1;
         break;
      default: // PROFIL_MANUEL
         eff_tf1 = TF1_Period; eff_tf2 = TF2_Period; eff_tf3 = TF3_Period;
         break;
     }

   g_period[0] = KTF_ToPeriod(eff_tf1);
   g_period[1] = KTF_ToPeriod(eff_tf2);
   g_period[2] = KTF_ToPeriod(eff_tf3);

   g_label[0] = KTF_ToLabel(eff_tf1);
   g_label[1] = KTF_ToLabel(eff_tf2);
   g_label[2] = KTF_ToLabel(eff_tf3);

   //--- v2.01 : deux TF identiques produiraient les mêmes préfixes d'objets
   //    (le second jeu écraserait le premier). On refuse au lieu de deviner.
   if(g_label[0] == g_label[1] || g_label[0] == g_label[2] || g_label[1] == g_label[2])
     {
      Print(KOHLC_NAME, " : les trois timeframes doivent être différents (reçu : ",
            g_label[0], " / ", g_label[1], " / ", g_label[2], ")");
      return(INIT_PARAMETERS_INCORRECT);
     }

   g_open_color[0]=TF1_OpenColor;  g_high_color[0]=TF1_HighColor;  g_low_color[0]=TF1_LowColor;  g_close_color[0]=TF1_CloseColor;
   g_open_color[1]=TF2_OpenColor;  g_high_color[1]=TF2_HighColor;  g_low_color[1]=TF2_LowColor;  g_close_color[1]=TF2_CloseColor;
   g_open_color[2]=TF3_OpenColor;  g_high_color[2]=TF3_HighColor;  g_low_color[2]=TF3_LowColor;  g_close_color[2]=TF3_CloseColor;

   g_line_width[0]=TF1_LineWidth; g_line_width[1]=TF2_LineWidth; g_line_width[2]=TF3_LineWidth;

   g_current_open_color[0]=TF1_CurrentOpenColor; g_current_open_color[1]=TF2_CurrentOpenColor; g_current_open_color[2]=TF3_CurrentOpenColor;
   g_current_open_width[0]=TF1_CurrentOpenWidth; g_current_open_width[1]=TF2_CurrentOpenWidth; g_current_open_width[2]=TF3_CurrentOpenWidth;

   ZoneBtnLabels[0] = g_label[0];
   ZoneBtnLabels[1] = g_label[1];
   ZoneBtnLabels[2] = g_label[2];

   for(int i = 0; i < 3; i++)
     {
      fibo_data[i].prefix            = g_label[i] + "-";
      fibo_data[i].show_retracements = true;
      fibo_data[i].valid             = false;
      fibo_data[i].objects_created   = false;
      zones_visible[i] = false;
     }
   //--- v2.01 : affectation explicite (un initialiseur de tableau local
   //    ne peut pas contenir des inputs)
   fibo_data[0].line_width = TF1_FiboWidth;
   fibo_data[1].line_width = TF2_FiboWidth;
   fibo_data[2].line_width = TF3_FiboWidth;

   if(OHLCEnabled)
     {
      ArrayResize(slot0_sessions, HistoricalSessions);
      ArrayResize(slot1_sessions, HistoricalSessions);
      ArrayResize(slot2_sessions, HistoricalSessions);
      for(int j = 0; j < HistoricalSessions; j++)
        {
         InitSessionData(slot0_sessions[j], OHLC_PREFIX_BASE + "0_S" + IntegerToString(j) + "_", 0);
         InitSessionData(slot1_sessions[j], OHLC_PREFIX_BASE + "1_S" + IntegerToString(j) + "_", 1);
         InitSessionData(slot2_sessions[j], OHLC_PREFIX_BASE + "2_S" + IntegerToString(j) + "_", 2);
        }
     }
   CreateDashboard();
   RefreshZoneButtons();
   Print("🟢 ", KOHLC_NAME, " v", KOHLC_VERSION, " INITIALISÉE — Profil=", EnumToString(TF_Profile),
         " TF1=", g_label[0], " TF2=", g_label[1], " TF3=", g_label[2]);
   return(INIT_SUCCEEDED);
  }
//+------------------------------------------------------------------+
//| Couleur des boutons TF = état réel de zones_visible[]             |
//+------------------------------------------------------------------+
void RefreshZoneButtons()
  {
   for(int i = 0; i < 3; i++)
      if(ObjectFind(0, ZoneBtnNames[i]) >= 0)
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_BGCOLOR,
                          zones_visible[i] ? C'0,120,0' : C'60,60,60');
  }
//+------------------------------------------------------------------+
//| Création Dashboard                                                |
//+------------------------------------------------------------------+
void CreateDashboard()
  {
   if(ObjectFind(0, DASHBOARD_PANEL) < 0)
     {
      ObjectCreate(0, DASHBOARD_PANEL, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_XDISTANCE, Dashboard_X);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_YDISTANCE, Dashboard_Y);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_XSIZE, Dashboard_Width);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_YSIZE, Dashboard_Height);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_BGCOLOR, C'20,20,20');
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_COLOR, clrGold);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_HIDDEN, false);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_BACK, false);
      ObjectSetInteger(0, DASHBOARD_PANEL, OBJPROP_ZORDER, 0);
     }
   int btn_w = 44;
   int btn_h = 24;
   int start_x = Dashboard_X + 10;
   int start_y = Dashboard_Y + 10;
   int spacing_x = 49;
   if(ObjectFind(0, CONFLUENCE_BTN) < 0)
     {
      int conf_btn_x = Dashboard_X + (Dashboard_Width - 60) / 2;
      ObjectCreate(0, CONFLUENCE_BTN, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_XDISTANCE, conf_btn_x);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_YDISTANCE, start_y);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_XSIZE, 60);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_YSIZE, btn_h);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_BGCOLOR, C'60,60,60');
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_COLOR, clrWhite);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_FONTSIZE, 8);
      ObjectSetString (0, CONFLUENCE_BTN, OBJPROP_FONT, "Arial Bold");
      ObjectSetString (0, CONFLUENCE_BTN, OBJPROP_TEXT, "ZONES");
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_HIDDEN, false);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_ZORDER, 0);
     }
   start_y += 35;
   for(int i = 0; i < 3; i++)
     {
      if(ObjectFind(0, ZoneBtnNames[i]) < 0)
        {
         int btn_x = start_x + i * spacing_x;
         ObjectCreate(0, ZoneBtnNames[i], OBJ_BUTTON, 0, 0, 0);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_XDISTANCE, btn_x);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_YDISTANCE, start_y);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_XSIZE, btn_w);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_YSIZE, btn_h);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_BGCOLOR, C'60,60,60');
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_COLOR, clrWhite);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_FONTSIZE, 8);
         ObjectSetString (0, ZoneBtnNames[i], OBJPROP_FONT, "Arial Bold");
         ObjectSetString (0, ZoneBtnNames[i], OBJPROP_TEXT, ZoneBtnLabels[i]);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_HIDDEN, false);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_ZORDER, 0);
        }
     }
  }
//+------------------------------------------------------------------+
//| v2.01 : auto-réparation — dashboard et boutons recréés si absents|
//+------------------------------------------------------------------+
void EnsureObjects()
  {
   CreateDashboard();
   if(ShowCurrentOpen)
      UpdateCurrentPeriodOpen(true);
  }
//+------------------------------------------------------------------+
//| Désinitialisation                                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   //--- v2.01 : nettoyage complet. La v2.00 laissait les lignes OHLC et
   //    les zones de confluence sur le graphique.
   ObjectDelete(0, DASHBOARD_PANEL);
   ObjectDelete(0, CONFLUENCE_BTN);
   for(int i = 0; i < 3; i++)
      ObjectDelete(0, ZoneBtnNames[i]);
   FiboDeleteAll();
   RemoveAllOHLCObjects();
   DeleteAllConfluenceZones();
   ArrayResize(confluence_zones, 0);
   g_last_bar_time      = 0;
   g_last_current_open  = 0;
   Print("🔴 ", KOHLC_NAME, " v", KOHLC_VERSION, " DÉSINITIALISÉE (raison ", reason, ")");
  }
//+------------------------------------------------------------------+
//| CALCUL PRINCIPAL                                                   |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                 const int prev_calculated,
                 const datetime &time[],
                 const double &open[],
                 const double &high[],
                 const double &low[],
                 const double &close[],
                 const long &tick_volume[],
                 const long &volume[],
                 const int &spread[])
  {
   if(rates_total < 10) return 0;

// --- Cache par barre : recalcul unique au changement de bougie ---
   datetime current_bar = iTime(_Symbol, _Period, 0);
   bool     is_new_bar  = (current_bar != g_last_bar_time);
   if(is_new_bar)
     {
      g_last_bar_time = current_bar;
      g_right_time = TimeCurrent() + (ExtendLines ? 3600 * 24 * CONF_FWD_DAYS : 0);
      RefreshLabelPosition();
     }

   bool fibo_changed = false;
   if(FiboEnabled)
     {
      for(int i = 0; i < 3; i++)
        {
         if(!zones_visible[i]) continue;
         //--- v2.01 : la géométrie est aussi réécrite à chaque nouvelle barre,
         //    sinon les libellés restent à leur ancienne position (zoom, scroll).
         if(UpdateFiboData(fibo_data[i], g_period[i]) ||
            (is_new_bar && fibo_data[i].valid))
           {
            UpdateFiboLevelsForTF(fibo_data[i]);
            fibo_changed = true;
           }
        }
      //--- v2.01 : confluences recalculées sur changement ou nouvelle barre,
      //    et non plus à chaque tick.
      if(confluence_zones_visible && (fibo_changed || is_new_bar))
         UpdateAllConfluenceZones();
     }

   if(OHLCEnabled)
     {
      if(first_run)
        {
         UpdateAllSessionsSmart();
         DrawAllVisibleLevels();
         DrawCurrentPeriodOpen();
         first_run = false;
        }
      else if(is_new_bar)
        {
         EnsureObjects();                       // v2.01 : auto-réparation UI
         for(int i = 0; i < 3; i++)
            if(zones_visible[i])
               UpdateVisibleLevelsForTF(i);
        }

      if(zones_visible[0] && DetectBreakout(slot0_sessions[0], g_period[0]))
        {
         UpdateSessionsSmart(0, g_period[0]);
         UpdateVisibleLevelsForTF(0);
        }
      if(zones_visible[1] && DetectBreakout(slot1_sessions[0], g_period[1]))
        {
         UpdateSessionsSmart(1, g_period[1]);
         UpdateVisibleLevelsForTF(1);
        }
      if(zones_visible[2] && DetectBreakout(slot2_sessions[0], g_period[2]))
        {
         UpdateSessionsSmart(2, g_period[2]);
         UpdateVisibleLevelsForTF(2);
        }

      UpdateCurrentPeriodOpen(is_new_bar);      // v2.01 : limité à 1x/minute
     }
   return(rates_total);
  }
//+------------------------------------------------------------------+
//| Mise à jour données Fibonacci                                     |
//+------------------------------------------------------------------+
bool UpdateFiboData(FiboData &fibo, ENUM_TIMEFRAMES period)
  {
   double high = iHigh(_Symbol, period, 1);
   double low  = iLow (_Symbol, period, 1);
   if(high == 0 || low == 0) return false;
   if(high <= low) return false;               // v2.01 : amplitude nulle (marché fermé)
   datetime time_high = iTime(_Symbol, period, 1);
   datetime time_low  = time_high;
   if(high != fibo.high || low != fibo.low ||
      time_high != fibo.time_high || time_low != fibo.time_low)
     {
      fibo.high      = high;
      fibo.low       = low;
      fibo.time_high = time_high;
      fibo.time_low  = time_low;
      fibo.valid     = true;
      return true;
     }
   return false;
  }
//+------------------------------------------------------------------+
//| Mise à jour Fibonacci — utilise g_right_time et g_label_time      |
//+------------------------------------------------------------------+
void UpdateFiboLevelsForTF(FiboData &fibo)
  {
   if(!fibo.valid) return;
   double range = fibo.high - fibo.low;
   string mainline = FIBO_PREFIX + fibo.prefix + "MainLine";
   UpdateOrCreateTrendLine(mainline, fibo.time_low, fibo.low,
                            fibo.time_high, fibo.high,
                            FiboMainColor, MainLineWidth, STYLE_SOLID);

   string hline0   = FIBO_PREFIX + fibo.prefix + "0";
   string hline100 = FIBO_PREFIX + fibo.prefix + "100";
   UpdateOrCreateFiboLine(hline0, fibo.low, fibo.time_low, g_right_time, FiboMainColor,
                          MainLineWidth);
   UpdateOrCreateFiboLine(hline100, fibo.high, fibo.time_high, g_right_time, FiboMainColor,
                          MainLineWidth);
   UpdateOrCreateLabel(hline0 + "_lbl", fibo.low, fibo.prefix + "0.0%", FiboMainColor, g_label_time);
   UpdateOrCreateLabel(hline100 + "_lbl", fibo.high, fibo.prefix + "100%", FiboMainColor,
                       g_label_time);
   if(fibo.show_retracements)
     {
      for(int i = 0; i < ArraySize(FiboRetr); i++)
        {
         double level = fibo.high - range * FiboRetr[i];
         string obj_name = FIBO_PREFIX + fibo.prefix + "Retr" + IntegerToString(i);
         UpdateOrCreateFiboLine(obj_name, level, fibo.time_low, g_right_time, FiboRetrColor,
                                fibo.line_width);
         string level_text = fibo.prefix + DoubleToString(FiboRetr[i] * 100, 1) + "%";
         UpdateOrCreateLabel(obj_name + "_lbl", level, level_text, FiboRetrColor, g_label_time);
        }
     }
   for(int i = 0; i < ArraySize(FiboExt); i++)
     {
      double ext = FiboExt[i];
      double level = fibo.high + range * (ext - 1.0);
      string obj_name = FIBO_PREFIX + fibo.prefix + "ExtUp" + IntegerToString(i);
      UpdateOrCreateFiboLine(obj_name, level, fibo.time_high, g_right_time, FiboExtUpColor,
                             fibo.line_width);
      string ext_text = fibo.prefix + "+" + DoubleToString(ext * 100, 1) + "%";
      UpdateOrCreateLabel(obj_name + "_lbl", level, ext_text, FiboExtUpColor, g_label_time);
      //--- v2.01 : libellé d'extension HAUSSIÈRE au-dessus de sa ligne
      if(ObjectFind(0, obj_name + "_lbl") >= 0)
         ObjectSetInteger(0, obj_name + "_lbl", OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER);
     }
   for(int i = 0; i < ArraySize(FiboExt); i++)
     {
      double ext = FiboExt[i];
      double level = fibo.low - range * (ext - 1.0);
      string obj_name = FIBO_PREFIX + fibo.prefix + "ExtDown" + IntegerToString(i);
      UpdateOrCreateFiboLine(obj_name, level, fibo.time_low, g_right_time, FiboExtDownColor,
                             fibo.line_width);
      string ext_text = fibo.prefix + "-" + DoubleToString(ext * 100, 1) + "%";
      UpdateOrCreateLabel(obj_name + "_lbl", level, ext_text, FiboExtDownColor, g_label_time);
      //--- v2.01 : libellé d'extension BAISSIÈRE en dessous de sa ligne
      if(ObjectFind(0, obj_name + "_lbl") >= 0)
         ObjectSetInteger(0, obj_name + "_lbl", OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
     }
   fibo.objects_created = true;
  }
//+------------------------------------------------------------------+
//| Collecte niveaux Fibonacci                                        |
//+------------------------------------------------------------------+
void CollectFiboLevels(int tf_index, FiboLevel &levels[])
  {
   ArrayResize(levels, 0);
   if(!fibo_data[tf_index].valid) return;
   FiboData fibo = fibo_data[tf_index];
   double range = fibo.high - fibo.low;
   FiboLevel lvl_0;
   lvl_0.price      = fibo.low;
   lvl_0.level_type = 0;
   lvl_0.level_name = "0%";
   lvl_0.tf_index   = tf_index;
   ArrayResize(levels, 1);
   levels[0] = lvl_0;
   if(fibo.show_retracements)
     {
      for(int i = 0; i < ArraySize(FiboRetr); i++)
        {
         FiboLevel lvl;
         lvl.price      = fibo.high - range * FiboRetr[i];
         lvl.level_type = 0;
         lvl.level_name = DoubleToString(FiboRetr[i] * 100, 1) + "%";
         lvl.tf_index   = tf_index;
         int sz = ArraySize(levels);
         ArrayResize(levels, sz + 1);
         levels[sz] = lvl;
        }
     }
   FiboLevel lvl_100;
   lvl_100.price      = fibo.high;
   lvl_100.level_type = 0;
   lvl_100.level_name = "100%";
   lvl_100.tf_index   = tf_index;
   int sz = ArraySize(levels);
   ArrayResize(levels, sz + 1);
   levels[sz] = lvl_100;
   for(int i = 0; i < ArraySize(FiboExt); i++)
     {
      FiboLevel lvl;
      lvl.price      = fibo.high + range * (FiboExt[i] - 1.0);
      lvl.level_type = 1;
      lvl.level_name = "+" + DoubleToString(FiboExt[i] * 100, 1) + "%";
      lvl.tf_index   = tf_index;
      sz = ArraySize(levels);
      ArrayResize(levels, sz + 1);
      levels[sz] = lvl;
     }
   for(int i = 0; i < ArraySize(FiboExt); i++)
     {
      FiboLevel lvl;
      lvl.price      = fibo.low - range * (FiboExt[i] - 1.0);
      lvl.level_type = 2;
      lvl.level_name = "-" + DoubleToString(FiboExt[i] * 100, 1) + "%";
      lvl.tf_index   = tf_index;
      sz = ArraySize(levels);
      ArrayResize(levels, sz + 1);
      levels[sz] = lvl;
     }
  }
//+------------------------------------------------------------------+
//| Tri niveaux par prix                                              |
//+------------------------------------------------------------------+
void SortFiboLevelsByPrice(FiboLevel &levels[])
  {
   int size = ArraySize(levels);
   for(int i = 0; i < size - 1; i++)
      for(int j = i + 1; j < size; j++)
         if(levels[j].price < levels[i].price)
           {
            FiboLevel temp = levels[i];
            levels[i] = levels[j];
            levels[j] = temp;
           }
  }
//+------------------------------------------------------------------+
//| Confluences Fibonacci : tolerance, zones (v2.01)                  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| v2.01 : tolerance admise pour une paire de niveaux                |
//| Plancher absolu (points) + part de l'amplitude du plus large TF.  |
//+------------------------------------------------------------------+
double ConfluenceTolerance(int tf_a, int tf_b)
  {
   double unit = (_Digits <= 2 ? 1.0 : _Point);
   double tol  = (double)FiboConfluencePoints * unit;
   double range_a = fibo_data[tf_a].high - fibo_data[tf_a].low;
   double range_b = fibo_data[tf_b].high - fibo_data[tf_b].low;
   double range_max = MathMax(range_a, range_b);
   if(ConfluenceTolPct > 0.0 && range_max > 0.0)
     {
      double rel = range_max * ConfluenceTolPct / 100.0;
      if(rel > tol) tol = rel;
     }
   return tol;
  }
//+------------------------------------------------------------------+
//| v2.01 : ajout d'une zone (hauteur mini, fenetre de temps bornee)  |
//+------------------------------------------------------------------+
void AddConfluenceZone(string obj_name, double price_a, double price_b,
                        int level_type_a, int level_type_b,
                        datetime time_a, datetime time_b,
                        double tol, string label)
  {
   ConfluenceZone zone;
   zone.obj_name = obj_name;
   zone.label    = label;
   double p1 = MathMin(price_a, price_b);
   double p2 = MathMax(price_a, price_b);
   //--- epaisseur minimale : un quart de la tolerance, centree sur la paire
   double min_h = tol * 0.25;
   if(min_h < CONF_MIN_HEIGHT_PTS * _Point)
      min_h = CONF_MIN_HEIGHT_PTS * _Point;
   if(p2 - p1 < min_h)
     {
      double mid = (p1 + p2) / 2.0;
      p1 = mid - min_h / 2.0;
      p2 = mid + min_h / 2.0;
     }
   zone.price1   = p1;
   zone.price2   = p2;
   //--- garde-fou : la hauteur ne doit jamais etre nulle
   if(zone.price2 - zone.price1 < CONF_MIN_HEIGHT_PTS * _Point)
      zone.price2 = zone.price1 + CONF_MIN_HEIGHT_PTS * _Point;
   if(level_type_a == 1 || level_type_b == 1)
      zone.zone_type = 1;
   else if(level_type_a == 2 || level_type_b == 2)
      zone.zone_type = 2;
   else
      zone.zone_type = 0;
   //--- fenetre bornee : un rectangle qui commence avant l'historique
   //    charge n'est pas rendu par le terminal
   datetime back_limit = TimeCurrent() - 3600 * 24 * CONF_BACK_DAYS;
   datetime fwd_limit  = TimeCurrent() + (ExtendLines ? 3600 * 24 * CONF_FWD_DAYS : 0);
   datetime start = time_a;
   if(start == 0 || (time_b != 0 && time_b < start))
      start = time_b;
   if(start == 0 || start < back_limit)
      start = back_limit;
   zone.time1    = start;
   zone.time2    = fwd_limit;
   zone.tf_index = -1;                    // confluence inter-timeframes
   int sz = ArraySize(confluence_zones);
   ArrayResize(confluence_zones, sz + 1);
   confluence_zones[sz] = zone;
  }
//+------------------------------------------------------------------+
//| v2.01 : detection INTER-TIMEFRAMES (paires voisines de TF distincts)|
//| Une confluence intra-TF est presque impossible par construction :  |
//| les ratios d'un meme TF sont espaces de 11 a 24 % de l'amplitude.  |
//+------------------------------------------------------------------+
void DetectConfluenceZonesAcrossTF()
  {
   FiboLevel all[];
   int n = 0;
   for(int tf = 0; tf < 3; tf++)
     {
      if(!fibo_data[tf].valid) continue;
      FiboLevel lv[];
      CollectFiboLevels(tf, lv);
      int sz = ArraySize(lv);
      if(sz <= 0) continue;
      ArrayResize(all, n + sz);
      for(int k = 0; k < sz; k++)
         all[n + k] = lv[k];
      n += sz;
     }
   if(n < 2) return;
   SortFiboLevelsByPrice(all);

   //--- niveaux tries par prix : on ne compare que des voisins
   int idx = 0;
   for(int i = 0; i < n - 1; i++)
     {
      FiboLevel a = all[i];
      FiboLevel b = all[i + 1];
      if(a.tf_index == b.tf_index) continue;
      double diff = MathAbs(b.price - a.price);
      double tol  = ConfluenceTolerance(a.tf_index, b.tf_index);
      if(diff > tol) continue;
      string obj_name = CONFLUENCE_PREFIX + "X" + IntegerToString(idx);
      string label    = g_label[a.tf_index] + " " + a.level_name + " / " +
                        g_label[b.tf_index] + " " + b.level_name;
      AddConfluenceZone(obj_name, a.price, b.price,
                        a.level_type, b.level_type,
                        fibo_data[a.tf_index].time_low,
                        fibo_data[b.tf_index].time_low,
                        tol, label);
      idx++;
     }
  }
//+------------------------------------------------------------------+
//| Detection zones de confluence (intra-TF, option ConfluenceIntraTF)|
//+------------------------------------------------------------------+
void DetectConfluenceZonesForTF(int tf_index)
  {
   if(!fibo_data[tf_index].valid) return;
   FiboLevel levels[];
   CollectFiboLevels(tf_index, levels);
   int size = ArraySize(levels);
   if(size < 2) return;
   SortFiboLevelsByPrice(levels);

   //--- v2.01 : seuil de confluence. La v2.00 multipliait par _Point, soit
   //    0.15 au lieu de 15.00 de prix sur un indice à 2 décimales.
   //    Desormais le seuil suit l'usage du symbole : sur un indice cote
   //    a 2 decimales, "1 point" vaut 1.00 de prix ; ailleurs on garde le
   //    point MT5 (_Point), sinon un seuil de 15.00 de prix rendrait toute
   //    confluence impossible sur le FX (ou sur l'or).
   //--- tolerance intra-TF : plancher absolu + part de l'amplitude
   double threshold_price = ConfluenceTolerance(tf_index, tf_index);

   //--- v2.01 : fenêtre de temps bornée, sinon le terminal ne rend pas le
   //    rectangle (il commencerait avant l'historique chargé).
   datetime back_limit = TimeCurrent() - 3600 * 24 * CONF_BACK_DAYS;
   datetime fwd_limit  = TimeCurrent() + (ExtendLines ? 3600 * 24 * CONF_FWD_DAYS : 0);

   for(int i = 0; i < size - 1; i++)
     {
      double diff = MathAbs(levels[i+1].price - levels[i].price);
      if(diff <= threshold_price && diff > 0)
        {
         ConfluenceZone zone;
         zone.price1 = MathMin(levels[i].price, levels[i+1].price);
         zone.price2 = MathMax(levels[i].price, levels[i+1].price);
         //--- v2.01 : hauteur minimale, une confluence exacte reste visible
         if(zone.price2 - zone.price1 < CONF_MIN_HEIGHT_PTS * _Point)
            zone.price2 = zone.price1 + CONF_MIN_HEIGHT_PTS * _Point;
         zone.tf_index = tf_index;
         if(levels[i].level_type == 1 || levels[i+1].level_type == 1)
            zone.zone_type = 1;
         else if(levels[i].level_type == 2 || levels[i+1].level_type == 2)
            zone.zone_type = 2;
         else
            zone.zone_type = 0;
         zone.time1 = fibo_data[tf_index].time_low;
         if(zone.time1 < back_limit)
            zone.time1 = back_limit;
         zone.time2 = fwd_limit;
         //--- v2.01 : préfixe TF conservé, index de boucle suffixé : deux TF
         //    ne peuvent pas produire le même nom.
         zone.obj_name = CONFLUENCE_PREFIX + fibo_data[tf_index].prefix + IntegerToString(i);
         int current_size = ArraySize(confluence_zones);
         ArrayResize(confluence_zones, current_size + 1);
         confluence_zones[current_size] = zone;
        }
     }
  }
//+------------------------------------------------------------------+
//| Mise à jour toutes zones de confluence                            |
//+------------------------------------------------------------------+
void UpdateAllConfluenceZones()
  {
   DeleteAllConfluenceZones();
   ArrayResize(confluence_zones, 0);
   for(int i = 0; i < 3; i++)
     {
      //--- v2.01 : les donnees des trois TF sont relues avant la detection,
      //    sans redessiner les niveaux d'un TF masque (ils appartiennent a son bouton)
      UpdateFiboData(fibo_data[i], g_period[i]);
      if(ConfluenceIntraTF && fibo_data[i].valid)
         DetectConfluenceZonesForTF(i);
     }
   //--- v2.01 : detection principale inter-timeframes (puis intra si demande)
   DetectConfluenceZonesAcrossTF();
   DrawAllConfluenceZones();
   //--- trace du nombre de zones (journal), seulement si changement
   static int last_zone_count = -1;
   int zone_count = ArraySize(confluence_zones);
   if(zone_count != last_zone_count)
     {
      Print(KOHLC_NAME, " : zones de confluence = ", zone_count);
      last_zone_count = zone_count;
     }
  }
void DrawAllConfluenceZones()
  {
   for(int i = 0; i < ArraySize(confluence_zones); i++)
      DrawConfluenceZone(confluence_zones[i]);
  }
void DrawConfluenceZone(ConfluenceZone &zone)
  {
   color zone_color;
   switch(zone.zone_type)
     {
      case 1: zone_color = ConfluenceExtUpColor; break;
      case 2: zone_color = ConfluenceExtDownColor; break;
      default: zone_color = ConfluenceRetrColor;
     }

   //--- v2.01 : remplissage par canal alpha, la seule méthode dont le rendu
   //    est constaté à l'écran sur les zones D1 de la version industrielle.
   int alpha = (int)(255 * (100 - ConfluenceTransparency) / 100);
   if(alpha < 0)   alpha = 0;
   if(alpha > 255) alpha = 255;
   color fill_color = (color)((long)zone_color | ((long)alpha << 24));

   datetime end_time = zone.time2 > 0 ? zone.time2 : TimeCurrent();

   if(ObjectFind(0, zone.obj_name) >= 0)
     {
      ObjectSetInteger(0, zone.obj_name, OBJPROP_TIME, 0, zone.time1);
      ObjectSetDouble (0, zone.obj_name, OBJPROP_PRICE, 0, zone.price1);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_TIME, 1, end_time);
      ObjectSetDouble (0, zone.obj_name, OBJPROP_PRICE, 1, zone.price2);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_COLOR, zone_color);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_BGCOLOR, fill_color);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_FILL, true);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_BACK, true);
      //--- v2.01 : description lisible ("H4 78.6% / H1 61.8%"), affichee
      //    seulement si "Afficher la description des objets" est actif
      ObjectSetString (0, zone.obj_name, OBJPROP_TEXT, zone.label);
     }
   else
     {
      ObjectCreate(0, zone.obj_name, OBJ_RECTANGLE, 0,
                   zone.time1, zone.price1, end_time, zone.price2);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_COLOR, zone_color);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_FILL, true);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_BACK, true);
      //--- v2.01 : description lisible ("H4 78.6% / H1 61.8%"), affichee
      //    seulement si "Afficher la description des objets" est actif
      ObjectSetString (0, zone.obj_name, OBJPROP_TEXT, zone.label);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, zone.obj_name, OBJPROP_BGCOLOR, fill_color);
     }
  }
//+------------------------------------------------------------------+
//| Suppression zones confluence — ObjectsDeleteAll O(1)               |
//+------------------------------------------------------------------+
void DeleteAllConfluenceZones()
  {
   ObjectsDeleteAll(0, CONFLUENCE_PREFIX);
  }
//+------------------------------------------------------------------+
//| Mise à jour ou création ligne Fibo                                 |
//+------------------------------------------------------------------+
void UpdateOrCreateFiboLine(string name, double price, datetime time1,
                             datetime time2, color clr, int width)
  {
   if(ObjectFind(0, name) >= 0)
     {
      ObjectSetDouble (0, name, OBJPROP_PRICE, 0, price);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 1, price);
      ObjectSetInteger(0, name, OBJPROP_TIME, 0, time1);
      ObjectSetInteger(0, name, OBJPROP_TIME, 1, time2);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
      //--- v2.01 : style et extension réaffirmés (un input modifié doit agir)
      ObjectSetInteger(0, name, OBJPROP_STYLE, FiboLineStyle);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, ExtendLines);
     }
   else
      CreateFiboLine(name, price, time1, time2, clr, width);
  }
void UpdateOrCreateTrendLine(string name, datetime t1, double p1,
                              datetime t2, double p2,
                              color clr, int width, ENUM_LINE_STYLE style)
  {
   if(ObjectFind(0, name) >= 0)
     {
      ObjectSetInteger(0, name, OBJPROP_TIME, 0, t1);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 0, p1);
      ObjectSetInteger(0, name, OBJPROP_TIME, 1, t2);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 1, p2);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
      ObjectSetInteger(0, name, OBJPROP_STYLE, style);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, name, OBJPROP_RAY_LEFT, false);
     }
   else
     {
      ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
      ObjectSetInteger(0, name, OBJPROP_STYLE, style);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, name, OBJPROP_RAY_LEFT, false);
      ObjectSetInteger(0, name, OBJPROP_BACK, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE,false);
     }
  }
void UpdateOrCreateLabel(string name, double price, string text,
                          color clr, datetime label_time)
  {
   string full_text = text + " (" + DoubleToString(price, _Digits) + ")";
   if(ObjectFind(0, name) >= 0)
     {
      ObjectSetInteger(0, name, OBJPROP_TIME, 0, label_time);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 0, price);
      ObjectSetString (0, name, OBJPROP_TEXT, full_text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, LabelFontSize);
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, FiboLabelAnchor);
     }
   else
      CreateFiboLabel(name, price, text, clr, label_time);
  }
void CreateFiboLine(string name, double price, datetime time1,
                     datetime time2, color clr, int width)
  {
   ObjectCreate(0, name, OBJ_TREND, 0, time1, price, time2, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE, FiboLineStyle);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, ExtendLines);
   ObjectSetInteger(0, name, OBJPROP_BACK, true);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
  }
void CreateFiboLabel(string name, double price, string text,
                      color clr, datetime label_time)
  {
   ObjectCreate(0, name, OBJ_TEXT, 0, label_time, price);
   ObjectSetString (0, name, OBJPROP_TEXT, text + " (" + DoubleToString(price, _Digits) + ")");
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, LabelFontSize);
   ObjectSetString (0, name, OBJPROP_FONT, "Arial Bold");
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR, FiboLabelAnchor);
  }
//+------------------------------------------------------------------+
//| Suppression Fibonacci — ObjectsDeleteAll O(1)                     |
//+------------------------------------------------------------------+
void FiboDeleteAll()
  {
   ObjectsDeleteAll(0, FIBO_PREFIX);
  }
void DeleteFiboForTF(int tf_index)
  {
   ObjectsDeleteAll(0, FIBO_PREFIX + fibo_data[tf_index].prefix);
   fibo_data[tf_index].objects_created = false;
  }
//+------------------------------------------------------------------+
//| Détecter breakout                                                  |
//+------------------------------------------------------------------+
bool DetectBreakout(SessionData &session, ENUM_TIMEFRAMES period)
  {
   if(!session.is_active) return false;
   double last_close = iClose(_Symbol, period, 1);
   if(last_close == 0) return false;
   datetime bar_time = iTime(_Symbol, period, 0);
   if(session.last_check_time == bar_time) return false;
   session.last_check_time = bar_time;
   if(last_close > session.high || last_close < session.low)
     {
      session.breakout_occurred = true;
      session.is_active = false;
      return true;
     }
   return false;
  }
//+------------------------------------------------------------------+
//| Sessions                                                           |
//+------------------------------------------------------------------+
void UpdateAllSessionsSmart()
  {
   UpdateSessionsSmart(0, g_period[0]);
   UpdateSessionsSmart(1, g_period[1]);
   UpdateSessionsSmart(2, g_period[2]);
  }
void UpdateSessionsSmart(int tf_index, ENUM_TIMEFRAMES period)
  {
   switch(tf_index)
     {
      case 0:
         for(int i = HistoricalSessions-1; i > 0; i--)
           {
            CopySessionData(slot0_sessions[i-1], slot0_sessions[i]);
            slot0_sessions[i].obj_prefix = OHLC_PREFIX_BASE + "0_S" + IntegerToString(i) + "_";
           }
         InitSessionData(slot0_sessions[0], OHLC_PREFIX_BASE + "0_S0_", 0);
         CalculatePreviousSession(slot0_sessions[0], period);
         slot0_sessions[0].is_active = true;
         slot0_sessions[0].breakout_occurred = false;
         break;
      case 1:
         for(int i = HistoricalSessions-1; i > 0; i--)
           {
            CopySessionData(slot1_sessions[i-1], slot1_sessions[i]);
            slot1_sessions[i].obj_prefix = OHLC_PREFIX_BASE + "1_S" + IntegerToString(i) + "_";
           }
         InitSessionData(slot1_sessions[0], OHLC_PREFIX_BASE + "1_S0_", 1);
         CalculatePreviousSession(slot1_sessions[0], period);
         slot1_sessions[0].is_active = true;
         slot1_sessions[0].breakout_occurred = false;
         break;
      case 2:
         for(int i = HistoricalSessions-1; i > 0; i--)
           {
            CopySessionData(slot2_sessions[i-1], slot2_sessions[i]);
            slot2_sessions[i].obj_prefix = OHLC_PREFIX_BASE + "2_S" + IntegerToString(i) + "_";
           }
         InitSessionData(slot2_sessions[0], OHLC_PREFIX_BASE + "2_S0_", 2);
         CalculatePreviousSession(slot2_sessions[0], period);
         slot2_sessions[0].is_active = true;
         slot2_sessions[0].breakout_occurred = false;
         break;
     }
  }
void CalculatePreviousSession(SessionData &session, ENUM_TIMEFRAMES period)
  {
   session.start_time = iTime(_Symbol, period, 1);
   session.end_time   = iTime(_Symbol, period, 0) - 1;
   CalculateOHLC(session, period);
  }
void CalculateOHLC(SessionData &session, ENUM_TIMEFRAMES period)
  {
   session.open  = iOpen (_Symbol, period, 1);
   session.high  = iHigh (_Symbol, period, 1);
   session.low   = iLow  (_Symbol, period, 1);
   session.close = iClose(_Symbol, period, 1);
   if(session.open == 0) { session.is_active = false; return; }
   session.is_bullish = (session.close > session.open);
  }
//+------------------------------------------------------------------+
//| Gestion événements chart                                          |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam,
                   const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_OBJECT_CLICK)
      return;

   if(sparam == CONFLUENCE_BTN)
     {
      confluence_zones_visible = !confluence_zones_visible;
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_BGCOLOR,
                        confluence_zones_visible ? C'0,120,0' : C'60,60,60');
      //--- v2.01 : le bouton ne reste pas enfoncé
      ObjectSetInteger(0, CONFLUENCE_BTN, OBJPROP_STATE, false);

      if(confluence_zones_visible)
        {
         for(int i = 0; i < 3; i++)
           {
            // v2.01 : les trois TF sont calcules pour la detection (comportement
            //         de la v2.00 conserve), meme si un TF n'est pas active.
            if(UpdateFiboData(fibo_data[i], g_period[i]) || fibo_data[i].valid)
               UpdateFiboLevelsForTF(fibo_data[i]);
           }
         UpdateAllConfluenceZones();
        }
      else
        {
         DeleteAllConfluenceZones();
         ArrayResize(confluence_zones, 0);
         // Les niveaux Fibo des TF qui ne sont pas activés individuellement
         // (bouton TF1/TF2/TF3) n'ont été dessinés que parce que ZONES était
         // actif : il faut les supprimer aussi. Ceux des TF activés
         // individuellement restent affichés, ils appartiennent à leur bouton.
         for(int i = 0; i < 3; i++)
            if(!zones_visible[i])
               DeleteFiboForTF(i);
        }
      ChartRedraw();
      return;
     }

   for(int i = 0; i < 3; i++)
     {
      if(sparam == ZoneBtnNames[i])
        {
         zones_visible[i] = !zones_visible[i];
         //--- v2.01 : couleur lue sur l'état réel + bouton relâché
         RefreshZoneButtons();
         ObjectSetInteger(0, ZoneBtnNames[i], OBJPROP_STATE, false);

         if(zones_visible[i])
           {
            if(FiboEnabled)
              {
               UpdateFiboData(fibo_data[i], g_period[i]);


               UpdateFiboLevelsForTF(fibo_data[i]);
              }
            if(OHLCEnabled)
               UpdateVisibleLevelsForTF(i);
           }
         else
           {
            DeleteFiboForTF(i);
            DeleteOHLCForTF(i);
           }

         if(confluence_zones_visible && FiboEnabled)
            UpdateAllConfluenceZones();
         UpdateCurrentPeriodOpen(true);      // v2.01 : forcé au clic
         ChartRedraw();
         break;
        }
     }
  }
//+------------------------------------------------------------------+
//| Mise à jour sélective par TF                                       |
//+------------------------------------------------------------------+
void UpdateVisibleLevelsForTF(int tf_index)
  {
   switch(tf_index)
     {
      case 0:
         for(int i = 0; i < HistoricalSessions; i++)
            if(slot0_sessions[i].start_time > 0)
               UpdateSessionLevels(slot0_sessions[i], i);
         break;
      case 1:
         for(int i = 0; i < HistoricalSessions; i++)
            if(slot1_sessions[i].start_time > 0)
               UpdateSessionLevels(slot1_sessions[i], i);
         break;
      case 2:
         for(int i = 0; i < HistoricalSessions; i++)
            if(slot2_sessions[i].start_time > 0)
               UpdateSessionLevels(slot2_sessions[i], i);
         break;
     }
  }
//+------------------------------------------------------------------+
//| Mise à jour session — utilise g_right_time et g_label_time         |
//+------------------------------------------------------------------+
void UpdateSessionLevels(const SessionData &session, int session_index)
  {
   string prefix = session.obj_prefix;
   int line_width = GetLineWidthForTF(session.slot_index);
   if(ShowLines)
     {
      color open_color, high_color, low_color, close_color;
      GetColorsForTimeframe(session.slot_index,
                             open_color, high_color, low_color, close_color);

      UpdateOrCreateHLineWithLabel(prefix + "Open", session.open, session.start_time, open_color,
                                   "O", line_width);
      UpdateOrCreateHLineWithLabel(prefix + "High", session.high, session.start_time, high_color, "H",
                                   line_width);
      UpdateOrCreateHLineWithLabel(prefix + "Low", session.low, session.start_time, low_color, "L",
                                   line_width);
      UpdateOrCreateHLineWithLabel(prefix + "Close", session.close, session.start_time, close_color, "C",
                                   line_width);
     }
   UpdateSessionZones(session, session_index);
  }
int GetLineWidthForTF(int slot_index)
  {
   if(slot_index < 0 || slot_index > 2) return 1;
   return g_line_width[slot_index];
  }
//+------------------------------------------------------------------+
//| HLine + label — utilise g_right_time et g_label_time              |
//+------------------------------------------------------------------+
void UpdateOrCreateHLineWithLabel(string name, double price,
                                   datetime time1, color clr,
                                   string description, int width)
  {
   string label_text = description + " " + DoubleToString(price, _Digits);
   if(ObjectFind(0, name) >= 0)
     {
      ObjectSetInteger(0, name, OBJPROP_TIME, 0, time1);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 0, price);
      ObjectSetInteger(0, name, OBJPROP_TIME, 1, g_right_time);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 1, price);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
      //--- v2.01 : style et extension réaffirmés
      ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, ExtendLines);
     }
   else
      CreateHLineWithLabel(name, price, time1, clr, description, width);
   string lbl_name = name + "_lbl";
   if(ObjectFind(0, lbl_name) >= 0)
     {
      ObjectSetInteger(0, lbl_name, OBJPROP_TIME, 0, g_label_time);
      ObjectSetDouble (0, lbl_name, OBJPROP_PRICE, 0, price);
      ObjectSetString (0, lbl_name, OBJPROP_TEXT, label_text);
      ObjectSetInteger(0, lbl_name, OBJPROP_COLOR, LabelTextColor);
      ObjectSetInteger(0, lbl_name, OBJPROP_FONTSIZE, LabelFontSize);
     }
   else
     {
      ObjectCreate(0, lbl_name, OBJ_TEXT, 0, g_label_time, price);
      ObjectSetString (0, lbl_name, OBJPROP_TEXT, label_text);
      ObjectSetInteger(0, lbl_name, OBJPROP_COLOR, LabelTextColor);
      ObjectSetInteger(0, lbl_name, OBJPROP_FONTSIZE, LabelFontSize);
      ObjectSetString (0, lbl_name, OBJPROP_FONT, "Arial");
      ObjectSetInteger(0, lbl_name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, lbl_name, OBJPROP_BACK, false);
      ObjectSetInteger(0, lbl_name, OBJPROP_ANCHOR, ANCHOR_LEFT);
     }
  }
//+------------------------------------------------------------------+
//| Zones session                                                      |
//+------------------------------------------------------------------+
void UpdateSessionZones(const SessionData &session, int session_index)
  {
   string prefix = session.obj_prefix;
   color range_color = session.is_bullish ? RangeBullishColor : RangeBearishColor;
   if(session.is_bullish)
     {
      UpdateOrCreateZone(prefix + "Range", session.open, session.close, session.start_time,
                         range_color);
      UpdateOrCreateZone(prefix + "Resist", session.close, session.high, session.start_time,
                         ResistZoneColor);
      UpdateOrCreateZone(prefix + "Support", session.low, session.open, session.start_time,
                         SupportZoneColor);
     }
   else
     {
      UpdateOrCreateZone(prefix + "Range", session.close, session.open, session.start_time,
                         range_color);
      UpdateOrCreateZone(prefix + "Resist", session.open, session.high, session.start_time,
                         ResistZoneColor);
      UpdateOrCreateZone(prefix + "Support", session.low, session.close, session.start_time,
                         SupportZoneColor);
     }
  }
void UpdateOrCreateZone(string name, double price1, double price2,
                         datetime time1, color clr)
  {
   int alpha = (int)(255 * (100 - ZoneTransparency) / 100);
   if(alpha < 0)   alpha = 0;
   if(alpha > 255) alpha = 255;
   color zone_color = (color)((long)clr | ((long)alpha << 24));
   if(ObjectFind(0, name) >= 0)
     {
      ObjectSetInteger(0, name, OBJPROP_TIME, 0, time1);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 0, price1);
      ObjectSetInteger(0, name, OBJPROP_TIME, 1, g_right_time);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 1, price2);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, zone_color);
      //--- v2.01 : remplissage et plan réaffirmés
      ObjectSetInteger(0, name, OBJPROP_FILL, true);
      ObjectSetInteger(0, name, OBJPROP_BACK, true);
     }
   else
      CreateZone(name, price1, price2, time1, clr);
  }
//+------------------------------------------------------------------+
//| Dessin initial (first_run)                                        |
//+------------------------------------------------------------------+
void DrawAllVisibleLevels()
  {
   RemoveAllOHLCObjects();
   if(zones_visible[0])
      for(int i = 0; i < HistoricalSessions; i++)
         if(slot0_sessions[i].start_time > 0)
            DrawSessionLevels(slot0_sessions[i], i);
   if(zones_visible[1])
      for(int i = 0; i < HistoricalSessions; i++)
         if(slot1_sessions[i].start_time > 0)
            DrawSessionLevels(slot1_sessions[i], i);
   if(zones_visible[2])
      for(int i = 0; i < HistoricalSessions; i++)
         if(slot2_sessions[i].start_time > 0)
            DrawSessionLevels(slot2_sessions[i], i);
  }
void DrawSessionLevels(const SessionData &session, int session_index)
  {
   string prefix = session.obj_prefix;
   int line_width = GetLineWidthForTF(session.slot_index);
   if(ShowLines)
     {
      color open_color, high_color, low_color, close_color;
      GetColorsForTimeframe(session.slot_index,
                             open_color, high_color, low_color, close_color);

      CreateHLineWithLabel(prefix + "Open", session.open, session.start_time, open_color, "O",
                           line_width);
      CreateHLineWithLabel(prefix + "High", session.high, session.start_time, high_color, "H",
                           line_width);
      CreateHLineWithLabel(prefix + "Low", session.low, session.start_time, low_color, "L",
                           line_width);
      CreateHLineWithLabel(prefix + "Close", session.close, session.start_time, close_color, "C",
                           line_width);
     }
   DrawSessionZones(session, session_index);
  }
void GetColorsForTimeframe(int slot_index,
                            color &open_clr, color &high_clr,
                            color &low_clr, color &close_clr)
  {
   if(slot_index < 0 || slot_index > 2)
     {
      open_clr = clrBlack; high_clr = clrBlack; low_clr = clrBlack; close_clr = clrBlack;
      return;
     }
   open_clr  = g_open_color[slot_index];
   high_clr  = g_high_color[slot_index];
   low_clr   = g_low_color[slot_index];
   close_clr = g_close_color[slot_index];
  }
void DrawSessionZones(const SessionData &session, int session_index)
  {
   string prefix = session.obj_prefix;
   color range_color = session.is_bullish ? RangeBullishColor : RangeBearishColor;
   if(session.is_bullish)
     {
      CreateZone(prefix + "Range", session.open, session.close, session.start_time, range_color);
      CreateZone(prefix + "Resist", session.close, session.high, session.start_time, ResistZoneColor);
      CreateZone(prefix + "Support", session.low, session.open, session.start_time, SupportZoneColor);
     }
   else
     {
      CreateZone(prefix + "Range", session.close, session.open, session.start_time, range_color);
      CreateZone(prefix + "Resist", session.open, session.high, session.start_time, ResistZoneColor);
      CreateZone(prefix + "Support", session.low, session.close, session.start_time, SupportZoneColor);
     }
  }
//+------------------------------------------------------------------+
//| Créer ligne horizontale avec label — utilise g_right_time         |
//+------------------------------------------------------------------+
void CreateHLineWithLabel(string name, double price, datetime time1,
                           color clr, string description, int width)
  {
   ObjectCreate(0, name, OBJ_TREND, 0, time1, price, g_right_time, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, ExtendLines);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_SOLID);
   ObjectSetInteger(0, name, OBJPROP_BACK, true);
   ObjectCreate(0, name + "_lbl", OBJ_TEXT, 0, g_label_time, price);
   ObjectSetString (0, name + "_lbl", OBJPROP_TEXT, description + " " + DoubleToString(price,
                    _Digits));
   ObjectSetInteger(0, name + "_lbl", OBJPROP_COLOR, LabelTextColor);
   ObjectSetInteger(0, name + "_lbl", OBJPROP_FONTSIZE, LabelFontSize);
   ObjectSetString (0, name + "_lbl", OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, name + "_lbl", OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name + "_lbl", OBJPROP_BACK, false);
   ObjectSetInteger(0, name + "_lbl", OBJPROP_ANCHOR, ANCHOR_LEFT);
  }
//+------------------------------------------------------------------+
//| Créer zone — utilise g_right_time et le canal alpha               |
//+------------------------------------------------------------------+
void CreateZone(string name, double price1, double price2,
                 datetime time1, color clr)
  {
   ObjectCreate(0, name, OBJ_RECTANGLE, 0, time1, price1, g_right_time, price2);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_FILL, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, true);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   //--- v2.01 : alpha borné (une transparence hors bornes était refusée par l'init)
   int alpha = (int)(255 * (100 - ZoneTransparency) / 100);
   if(alpha < 0)   alpha = 0;
   if(alpha > 255) alpha = 255;
   color zone_color = (color)((long)clr | ((long)alpha << 24));
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, zone_color);
  }
//+------------------------------------------------------------------+
//| Current Open — limité à 1x/minute, forcé sur clic / 1er run       |
//+------------------------------------------------------------------+
void UpdateCurrentPeriodOpen(bool force = false)
  {
   if(!ShowCurrentOpen) return;
   //--- v2.01 : la v2.00 réécrivait ces objets à chaque tick.
   datetime m1 = iTime(_Symbol, PERIOD_M1, 0);
   if(!force && m1 != 0 && m1 == g_last_current_open)
      return;
   g_last_current_open = m1;

   for(int i = 0; i < 3; i++)
     {
      if(!zones_visible[i]) continue;
      double open_price = iOpen(_Symbol, g_period[i], 0);
      datetime start_time = iTime(_Symbol, g_period[i], 0);
      if(open_price <= 0.0 || start_time == 0)
         continue;
      string name = CURRENT_PREFIX_BASE + IntegerToString(i) + "_Open";
      string label_text = g_label[i] + " Open " + DoubleToString(open_price, _Digits);
      if(ObjectFind(0, name) >= 0)
        {
         ObjectSetInteger(0, name, OBJPROP_TIME, 0, start_time);
         ObjectSetDouble (0, name, OBJPROP_PRICE, 0, open_price);
         ObjectSetInteger(0, name, OBJPROP_TIME, 1, g_right_time);
         ObjectSetDouble (0, name, OBJPROP_PRICE, 1, open_price);
         ObjectSetInteger(0, name, OBJPROP_COLOR, g_current_open_color[i]);
         ObjectSetInteger(0, name, OBJPROP_WIDTH, g_current_open_width[i]);
         ObjectSetInteger(0, name, OBJPROP_STYLE, CurrentOpenStyle_Param);
         ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, ExtendLines);
        }
      else
        {
         ObjectCreate(0, name, OBJ_TREND, 0, start_time, open_price, g_right_time, open_price);
         ObjectSetInteger(0, name, OBJPROP_COLOR, g_current_open_color[i]);
         ObjectSetInteger(0, name, OBJPROP_WIDTH, g_current_open_width[i]);
         ObjectSetInteger(0, name, OBJPROP_STYLE, CurrentOpenStyle_Param);
         ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, ExtendLines);
         ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, name, OBJPROP_BACK, false);
        }
      string lbl_name = name + "_lbl";
      if(ObjectFind(0, lbl_name) >= 0)
        {
         ObjectSetInteger(0, lbl_name, OBJPROP_TIME, 0, g_label_time);
         ObjectSetDouble (0, lbl_name, OBJPROP_PRICE, 0, open_price);
         ObjectSetString (0, lbl_name, OBJPROP_TEXT, label_text);
        }
      else
        {
         ObjectCreate(0, lbl_name, OBJ_TEXT, 0, g_label_time, open_price);
         ObjectSetString (0, lbl_name, OBJPROP_TEXT, label_text);
         ObjectSetInteger(0, lbl_name, OBJPROP_COLOR, g_current_open_color[i]);
         ObjectSetInteger(0, lbl_name, OBJPROP_FONTSIZE, LabelFontSize);
         ObjectSetString (0, lbl_name, OBJPROP_FONT, "Arial Bold");
         ObjectSetInteger(0, lbl_name, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, lbl_name, OBJPROP_BACK, false);
         ObjectSetInteger(0, lbl_name, OBJPROP_ANCHOR, ANCHOR_LEFT);
        }
     }
  }
void DrawCurrentPeriodOpen() { UpdateCurrentPeriodOpen(true); }
//+------------------------------------------------------------------+
//| Suppression OHLC — ObjectsDeleteAll O(1)                          |
//+------------------------------------------------------------------+
void DeleteOHLCForTF(int tf_index)
  {
   ObjectsDeleteAll(0, OHLC_PREFIX_BASE + IntegerToString(tf_index) + "_");
   ObjectsDeleteAll(0, CURRENT_PREFIX_BASE + IntegerToString(tf_index) + "_");
  }
void RemoveAllOHLCObjects()
  {
   for(int i = 0; i < 3; i++)
     {
      ObjectsDeleteAll(0, OHLC_PREFIX_BASE + IntegerToString(i) + "_");
      ObjectsDeleteAll(0, CURRENT_PREFIX_BASE + IntegerToString(i) + "_");
     }
  }
//+------------------------------------------------------------------+
//| Fin du fichier — v2.01                                           |
//+------------------------------------------------------------------+
