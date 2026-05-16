{$DEFINE debug} (* A remettre en REM *)

{$IFNDEF DEBUG}

{$A+,B-,D-,E+,F-,I-,L-,N-,O-,R-,S-,V-}

{$ENDIF}

{$M 32768,0,655360}
{$N+,E+}

program bd_dialog;
uses dos,crt,graph,dbfil,dbexp,dbrun,dbmenu,dbbox,bgifont,bgidriv;

const
  MN_OPEN=1;
  MN_SORT=2;
  MN_SCREEN=3;
  MN_GRAPH=4;
  MN_DRAW=5;
  MN_GET=6;
  MN_UNT=7;

  BX_OK=1;
  BX_CANCEL=2;
  BX_NOTDBF=3;
  BX_LOOPDRAWFILE=4;
  BX_NOTREADY=5;
  BX_SORT=6;
  BX_RESTE=7;
  BX_OK_PASS=8;
  BX_FIRST_PASS=9;
  BX_CANCEL_PASS=10;
  BX_DRAWING=11;

{$I dbgraph.dcl}

type
  p_dir=^t_dir;
  t_dir=record
    dir_name:string[12];
    last_son:boolean;
    same_level,sub_dir:p_dir;
  end;
  p_file=^t_file;
  t_file=record
    file_name:array[1..16] of string[12];
    next_tab:p_file;
  end;
  p_dir_context=^t_dir_context;
  t_dir_context=record
    cur_dir:p_dir;
    cur_lin:word;    (* Initialis‚e au d‚but … 0 *)
    cur_lev:byte;
    long_name:string;
    cur_1fil,cur_fil:word;
    cur_tab:p_file;
    fil_cancel:boolean;
    p_long:array[1..16] of byte;
    p_trait:array[0..15] of boolean;
    dir_is_changing,is_update_file_box:boolean;
    last_updated_dir:word;
    loop_counter:byte;
    f_dbf:dbf_file;
    last_dbf,cur_dbf,num_exp,log_exp,str_exp,unt_exp:string;
    num_sav,log_sav,str_sav,unt_sav:string;
  end;

var
  dir_nbr:word;
  root_dir:p_dir;
  fil_nbr,unit_nbr:word;
  files_list:p_file;
  file_box_ok,saisir_box_ok,graph_box_ok,
  box_cancel,box_dir_list,box_file_list,box_unit_list:p_input_box;
  dir_context:p_dir_context;
  unit_list:longint; (* <========= Chaque unit‚ UN SEUL bit... *)
  sv:string;
  cur_unit:^string;
  first_hd,last_unit:byte;
  file_is_selected:boolean;
  screen_context:record
    box_drv_list,box_mod_list:p_input_box;
    graph_drv_sav,cur_graph_drv,
    graph_mod_sav,cur_graph_mod:integer;
    cur_pal_num:byte;
    org_x,org_y,max_x,max_y:word;
  end;
  graph_context:record
    graph_typ_sav,cur_graph_typ,
    graph_coul_sav,cur_graph_coul,
    graph_back_sav,cur_graph_back,
    graph_axes_sav,cur_graph_axes:byte;
  end;
  is_exit_ok:boolean;
  draw_context:record
    num_cpl,str_cpl,log_cpl:p_tab_exec;
    max_val,cur_val:extended;
    nbr_rec,cur_rec:longint;
    cur_absc:word;
    rec_width,rec2_width:integer;
    f_dbf:dbf_file;
    rec_wait:word;
    avg_rec:extended;
  end;
  ptr_compatib_drv,nbr_compatib_drv:byte;

function dec2hex(l:longint):string;
const
  x:string[16]='0123456789ABCDEF';
var
  s:string;
begin
  s:='';
  while l>0 do
  begin
    s:=x[l mod 16+1]+s;
    l:=l div 16;
  end;
  dec2hex:='$'+s;
end;

function ptr2hex(p:pointer):string;
var
  s:string;
  ptr2word:record
    p_lo,p_hi:word;
  end absolute p;
begin
  if p=nil then
      s:='NIL'
    else
      begin
        s:='ptr(';
        with ptr2word do
        begin
          if p_hi=0 then
              s:=s+'NIL'
            else
              s:=s+dec2hex(p_hi);
          s:=s+',';
          if p_lo=0 then
              s:=s+'NIL'
            else
              s:=s+dec2hex(p_lo);
        end;
        s:=s+')';
      end;
  ptr2hex:=s;
end;

function bool2str(f:boolean):string;
const
  x:array[boolean] of string[5]=(
    'FALSE','TRUE');
begin
  if byte(f)>byte(true) then
      f:=true;
  bool2str:=x[f];
end;

function strip_no_ascii(s:string):string;
var
  i:byte;
begin
  for i:=1 to length(s) do
    if not(s[i] in [' '..#127]) then
        s[i]:='?';
  strip_no_ascii:=s;
end;

procedure mem_dump(var p;s:word);
var
  x:array[1..65520] of char absolute p;
  i:word;
begin
  writeln;
  for i:=1 to s do
    write(strip_no_ascii(x[i]));
  readln;
end;

procedure pause_readln;
begin
  write('Frapper <CR> pour continuer...');
  readln;
end;

procedure dbg_dir_context;
var
  i:integer;
begin
  directvideo:=false;
  writeln;
  writeln('dir_context=',ptr2hex(dir_context));
  if dir_context<>nil then
      with dir_context^ do
      begin
        writeln('cur_dir   = ',ptr2hex(cur_dir));clreol;
        writeln('cur_lin   = ',cur_lin);clreol;
        writeln('cur_lev   = ',cur_lev);clreol;
        writeln('long_name = ''',long_name,'''');clreol;
        writeln('cur_1fil  = ',cur_1fil,' ,cur_fil= ',cur_fil);clreol;
        writeln('cur_tab   = ',ptr2hex(cur_tab));clreol;
        writeln('fil_cancel= ',bool2str(fil_cancel));clreol;
        pause_readln;clreol;
        writeln('p_long[1..16] of byte=');clreol;
        for i:=1 to 16 do
        begin
          write(p_long[i]:4);clreol;
        end;
        writeln;clreol;
        writeln('p_trait[0..15] of boolean=');clreol;
        for i:=0 to 15 do
        begin
          write(bool2str(p_trait[i]),' ');clreol;
        end;
        writeln;clreol;
        writeln('dir_is_changing   = ',bool2str(dir_is_changing));clreol;
        writeln('is_update_file_box= ',bool2str(is_update_file_box));clreol;
            writeln('last_updated_dir  = ',last_updated_dir);clreol;
        writeln('loop_counter      = ',loop_counter);clreol;
        pause_readln;clreol;
        writeln('f_dbf   = ',ptr2hex(f_dbf));clreol;
        writeln('last_dbf= ''',strip_no_ascii(last_dbf),'''');clreol;
        writeln('cur_dbf = ''',strip_no_ascii(cur_dbf),'''');clreol;
        writeln('num_exp = ''',strip_no_ascii(num_exp),'''');clreol;
        writeln('log_exp = ''',strip_no_ascii(log_exp),'''');clreol;
        writeln('str_exp = ''',strip_no_ascii(str_exp),'''');clreol;
        writeln('unt_exp = ''',strip_no_ascii(unt_exp),'''');clreol;
        writeln('num_sav = ''',strip_no_ascii(num_sav),'''');clreol;
        writeln('log_sav = ''',strip_no_ascii(log_sav),'''');clreol;
        writeln('str_sav = ''',strip_no_ascii(str_sav),'''');clreol;
        writeln('unt_sav = ''',strip_no_ascii(unt_sav),'''');clreol;
      end;
  pause_readln;
  directvideo:=true;
end;

{$I dbfile.dlg}

{$I dbexit.dlg}

{$F-}
function is_init_dbf_ok:boolean;
var
  f:boolean;
begin
  if (dir_context<>nil) and (dir_context^.cur_dbf<>'') then
      with dir_context^ do
      begin
        f:=open_dbf(f_dbf,cur_dbf);
        if last_dbf<>cur_dbf then
            begin
              log_exp:='';
              num_exp:='';
              str_exp:='';
              last_dbf:=cur_dbf;
            end;
        is_init_dbf_ok:=true;
      end
    else
      begin
        is_init_dbf_ok:=false;
        init_warning_file;
        print_xy(28,10,'Pas de fichier s‚lectionn‚',0);
        run_warning_file;
      end;
end;

{$I dbexpr.dlg}

{$I dbunit.dlg}

{$I dbgraph.dlg}

{$I dbdraw.dlg}

{$F-}
procedure init_main_menu;
var
  p0,p1:p_menu_item;
begin
  init_main;
  init_menu(can_exit_app,no_data);
  p0:=add_menu_item(nil,'Fichier',0,MN_ACT);
    p1:=add_menu_item(p0,'Ouvrir',MN_USER+MN_OPEN,MN_ACT);
    p1:=add_menu_item(p0,'Saisir',MN_USER+MN_GET,MN_ACT);
    p1:=add_menu_item(p0,'Unit‚',MN_USER+MN_UNT,MN_ACT);
    p1:=add_menu_item(p0,'',0,MN_DISAB);
    p1:=add_menu_item(p0,'Sortir',MN_USER+MN_SORT,MN_ACT);
  p0:=add_menu_item(nil,'Configurer',0,MN_ACT);
    p1:=add_menu_item(p0,'‚cran',MN_USER+MN_SCREEN,MN_ACT);
    p1:=add_menu_item(p0,'graphe',MN_USER+MN_GRAPH,MN_ACT);
  p0:=add_menu_item(nil,'Dessiner',0,MN_ACT);
    p1:=add_menu_item(p0,'Lancer traitement',MN_USER+MN_DRAW,MN_ACT);
  push_msg(MN_USER+MN_OPEN,init_file_get,no_data);
  push_msg(MN_USER+MN_GET,init_saisie,no_data);
  push_msg(MN_USER+MN_UNT,init_saisie_unite,no_data);
  push_msg(MN_USER+MN_SORT,test_sort,no_data);
  push_msg(MN_USER+MN_SCREEN,init_ecran,no_data);
  push_msg(MN_USER+MN_GRAPH,init_typ_graph,no_data);
  push_msg(MN_USER+MN_DRAW,init_draw,no_data);
  push_msg(MN_QUIT,menu_sort,no_data);
  menu_run;
  run_main;
end;

procedure init_all;
begin
  getdir(0,sv);
  clrscr;
  root_dir:=nil;
  dir_nbr:=0;
  dir_context:=nil;
  files_list:=nil;
  fil_nbr:=0;
  last_unit:=0;
  new(cur_unit);
  file_is_selected:=false;
  with graph_context do
  begin
    cur_graph_typ:=1;
    cur_graph_coul:=black+1;
    cur_graph_back:=white+1;
    cur_graph_axes:=black+1;
  end;
  is_exit_ok:=false;
  saisir_box_ok:=nil;
  init_unit_list;
  init_main_menu;
  root_dir:=free_old_dir_list(root_dir);
  free_file_list;
  if dir_context<>nil then
      dispose(dir_context);
  dispose(cur_unit);
  {$I-}
  chdir(sv);
end;

procedure load_bgi_chr_drivers;
VAR
  GraphDriver, GraphMode, Error : INTEGER;

  PROCEDURE Abort(Msg : STRING);
  BEGIN
    Writeln(Msg, ': ', GraphErrorMsg(GraphResult));
    Halt(1);
  END;

BEGIN
  { Enregistrement des pilotes de p‚riph‚rique graphiques. }
  IF RegisterBGIdriver(@CGADriverProc)    < 0 THEN
    Abort('CGA');
  IF RegisterBGIdriver(@EGAVGADriverProc) < 0 THEN
    Abort('EGA/VGA');
  IF RegisterBGIdriver(@HercDriverProc)   < 0 THEN
    Abort('Herc');
  IF RegisterBGIdriver(@ATTDriverProc)    < 0 THEN
    Abort('AT&T');
  IF RegisterBGIdriver(@PC3270DriverProc) < 0 THEN
    Abort('PC 3270');


  { Enregistrement des polices de caractŠres graphiques. }
  IF RegisterBGIfont(@GothicFontProc)    < 0 THEN
    Abort('Gothic');
  IF RegisterBGIfont(@SansSerifFontProc) < 0 THEN
    Abort('SansSerif');
  IF RegisterBGIfont(@SmallFontProc)     < 0 THEN
    Abort('Small');
  IF RegisterBGIfont(@TriplexFontProc)   < 0 THEN
    Abort('Triplex');
end;

begin
  with screen_context do
  begin
    cur_graph_drv:=detect;
    cur_graph_mod:=detect;
    detectgraph(cur_graph_drv,cur_graph_mod);
    if (graphresult<>grok) or (cur_graph_drv=-2) then
        begin
          writeln('Ce programme ne peut pas marcher sur cette machine car,');
          writeln('          Votre systeme ne supporte pas le graphisme...');
        end
      else
        begin
          checksnow:=cur_graph_drv=CGA;
          seek_compatib_drv;
          load_bgi_chr_drivers;
          save_box(1,1,80,25);
          init_all;
          restore_box;
        end;
  end;
end.
