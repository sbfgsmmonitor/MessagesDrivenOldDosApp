dbdialog.exe: dbdialog.pas dbxxxx.dcl dbxxxx.dlg bgidriv.tpu bgifont.tpu dbfil.tpu dbexp.tpu dbbox.tpu dbmenu.tpu
  tpc dbdialog

dbxxxx.dlg: dbgraph.dlg dbfile.dlg dbexpr.dlg dbunit.dlg dbexit.dlg dbdraw.dlg
  dbxxxx dbxxxx.dlg
dbxxxx.dcl: dbgraph.dcl
  dbxxxx dbxxxx.dcl

# Construction unit‚ int‚grant tous les fichiers de police
bgifont.tpu: bgifont.tpl goth.obj litt.obj sans.obj trip.obj
  tpc bgifont.tpl
goth.obj: goth.chr
  binobj goth.chr goth GothicFontProc
litt.obj: litt.chr
  binobj litt.chr litt SmallFontProc
sans.obj: sans.chr
  binobj sans.chr sans SansSerifFontProc
trip.obj: trip.chr
  binobj trip.chr trip TriplexFontProc

# Construction unit‚ int‚grant tous les fichiers de pilote
bgidriv.tpu: bgidriv.tpl cga.obj egavga.obj herc.obj pc3270.obj att.obj
  tpc bgidriv.tpl
cga.obj: cga.bgi
  binobj cga.bgi cga CGADriverProc
egavga.obj: egavga.bgi
  binobj egavga.bgi egavga EGAVGADriverProc
herc.obj: herc.bgi
  binobj herc.bgi herc HercDriverProc
pc3270.obj: pc3270.bgi
  binobj pc3270.bgi pc3270 PC3270DriverProc
att.obj: att.bgi
  binobj att.bgi att ATTDriverProc

dbexp.tpu: dbexp.tpl dbfil.tpu
  tpc dbexp.tpl
dbmenu.tpu: dbmenu.tpl dbrun.tpu
  tpc dbmenu.tpl
dbbox.tpu: dbbox.tpl dbbox.obj dbrun.tpu
  tpc dbbox.tpl
dbbox.obj: dbbox.c dbbox.h dbrun.h
  tcc dbbox.c
dbrun.tpu: dbrun.tpl dbrun.obj dbmouse.tpu
  tpc dbrun.tpl
dbrun.obj: dbrun.c dbrun.h
  tcc dbrun.c
dbmouse.tpu: dbmouse.tpl
  tpc dbmouse.tpl
dbdos.tpu: dbdos.tpl
  tpc dbdos.tpl
dbfil.tpu: dbfil.tpl dbdos.tpu
  tpc dbfil.tpl

