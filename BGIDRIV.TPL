{**************************************************************}
{********** B G I D R I V                          *** (TP) ***}
{**************************************************************}
{ Copyright (c) 1985, 1990 by Borland International, Inc. }

UNIT BGIDriv;  
{ Unit‚ de d‚monstration pour BGILINK.PAS. Elle rassemble en un seul fichier
  TPU tous les pilotes graphiques BGI disponibles. Vous pouvez ensuite 
  ais‚ment int‚grer ceux-ci … votre code ex‚cutable lors de l'‚dition de 
  liens. Reportez-vous … BGILINK.PAS pour plus de d‚tails.
}

INTERFACE
PROCEDURE ATTDriverProc;
PROCEDURE CgaDriverProc;
PROCEDURE EgaVgaDriverProc;
PROCEDURE HercDriverProc;
PROCEDURE PC3270DriverProc;

IMPLEMENTATION
PROCEDURE ATTDriverProc; EXTERNAL;
{$L ATT.OBJ }

PROCEDURE CgaDriverProc; EXTERNAL;
{$L CGA.OBJ }

PROCEDURE EgaVgaDriverProc; EXTERNAL;
{$L EGAVGA.OBJ }

PROCEDURE HercDriverProc; EXTERNAL;
{$L HERC.OBJ }

PROCEDURE PC3270DriverProc; EXTERNAL;
{$L PC3270.OBJ }

END.

{********** FIN DE BGIDRIV.PAS                        *** (TP) ***}
