{**************************************************************}
{********** B G I F O N T                          *** (TP) ***}
{**************************************************************}
{ Copyright (c) 1985, 1990 by Borland International, Inc. }

UNIT BGIFont;
{ Unit‚ de d‚monstration pour BGILINK.PAS. Elle rassemble en un seul fichier
  TPU toutes les polices graphiques BGI disponibles. Vous pouvez ensuite 
  ais‚ment int‚grer celles-ci … votre code ex‚cutable lors de l'‚dition de 
  liens. Reportez-vous … BGILINK.PAS pour plus de d‚tails.
}

INTERFACE

PROCEDURE GothicFontProc;
PROCEDURE SansSerifFontProc;
PROCEDURE SmallFontProc;
PROCEDURE TriplexFontProc;

IMPLEMENTATION

PROCEDURE GothicFontProc; EXTERNAL;
{$L GOTH.OBJ }

PROCEDURE SansSerifFontProc; EXTERNAL;
{$L SANS.OBJ }

PROCEDURE SmallFontProc; EXTERNAL;
{$L LITT.OBJ }

PROCEDURE TriplexFontProc; EXTERNAL;
{$L TRIP.OBJ }

END.

{********** FIN DE BGIFONT.PAS                         *** (TP) ***}
