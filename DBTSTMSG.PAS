{$F+}
program db_dialog;
uses graph,dos,crt,dbfil,dbexp,dbmouse,dbrun,dbmenu,dbbox;

const
  max_draw=3;
  typ_draw:array[1..max_draw] of string[20]=(
           'Histogrammes 2D','Histogrammes 3D',
           'Courbes');
  stat_choix='CR/Valider;'#24'/Haut;'#25'/Bas;ESC/Quitter';
  MN_FILE=1;
  MN_OPEN=2;
  MN_SCREEN=3;
  MN_DESSIN=4;
  MN_SORT=5;
  MN_PRES=6;
  MN_COCH=7;
  MN_HELP=8;
  MN_REST=9;
  BX_B1=1;
  BX_B2=2;
  BX_B3=3;

type
  test_typ_box=^t_test_typ_box;
  t_test_typ_box=record
    wpstr1:^string;
    wpw:^word;
    p_b1,p_b2,p_b3,p_inp1,p_sel1,p_sel2:p_input_box;
  end;
  far_proc=procedure(var pdata);
  t_tab_proc=array[1..16] of far_proc;
  p_tab_get=^t_tab_get;
  t_tab_get=record
    tab_proc:t_tab_proc;
    next_tab,prev_tab:p_tab_get;
  end;
  f_proc_w_cb=procedure(var pdata;w1,w2,w3:word;c1,l1,c2,l2:byte);
  f_proc_w_b=procedure(var pdata;w1,w2:word;c1,l1,c2,l2:byte;b:boolean);
  p_file_tab=^t_file_tab;
  t_file_rec=record
    name_fil:string[12];
    attr_fil:byte;
  end;
  t_file_tab=record
    file_tab:array[1..25] of t_file_rec;
    next_tab,prev_tab:p_file_tab;
  end;

var
  quit_prog:boolean;
  dbf_name,log_exp,num_exp,str_exp,used_unit:string;
  log_ptr,num_ptr,str_ptr:p_tab_exec;
  file_dbf:dbf_file;
  max_get:word;
  i_input_proc:word;
  this_get:p_tab_get;
  ptr_dbg:array[1..128] of record
                             p:pointer;
                             l:word;
                           end;
  iptr_dbg:byte;
  i_draw:word;
  dbg_p_ptr:pointer;

procedure test_file(var pdata;nmsg:word);
begin
  warning_box(10,'Option fichier');
end;

procedure test_open(var pdata;nmsg:word);
begin
  warning_box(10,'Ouvrir fichier');
end;

procedure test_ecran(var pdata;nmsg:word);
begin
  warning_box(10,'Configurer ‚cran');
end;

procedure test_draw(var pdata;nmsg:word);
begin
  warning_box(10,'Dessiner');
end;

procedure test_sort(var pdata;nmsg:word);
begin
  warning_box(10,'Sortir');
end;

procedure test_rest(var pdata;nmsg:word);
begin
  warning_box(10,'Rester');
end;

procedure test_pres(var pdata;nmsg:word);
begin
  warning_box(10,'A propos');
end;

procedure test_coch(var pdata;nmsg:word);
var
  lniv:byte;
  lstr:string;
  lmsg:word;
  lstat:t_item_stat;
  wcol,lmax,lrank:byte;
begin
  warning_box(10,'Case … cocher');
  get_menu_item(last_menu^.cur_item,lstr,lmsg,lstat,wcol,lmax,lrank);
  if lstat=mn_checked then
      lstat:=mn_act
    else
      lstat:=mn_checked;
  put_menu_item(last_menu^.cur_item,lstr,lmsg,lstat,wcol,lmax,lrank);
end;

procedure test_help(var pdata;nmsg:word);
begin
  warning_box(10,'Aide');
end;

procedure test_quit(var pdata;nmsg:word);
begin
  msg_box(10,'Au revoir...');
  pop_msg(MN_USER+MN_FILE);
  pop_msg(MN_USER+MN_OPEN);
  pop_msg(MN_USER+MN_SCREEN);
  pop_msg(MN_USER+MN_DESSIN);
  pop_msg(MN_USER+MN_SORT);
  pop_msg(MN_USER+MN_REST);
  pop_msg(MN_USER+MN_PRES);
  pop_msg(MN_USER+MN_COCH);
  pop_msg(MN_USER+MN_HELP);
  pop_msg(MN_QUIT);
  restore_box;
end;

procedure test_menu;
var
  p0,p1,p2:p_menu_item;
begin
  init_menu(dflt_menu_exit,no_data);
  p0:=add_menu_item(nil,'Fichier',0{MN_USER+MN_FILE},MN_ACT);
    p1:=add_menu_item(p0,'Ouvrir',MN_USER+MN_OPEN,MN_ACT);
    p1:=add_menu_item(p0,'Configurer ‚cran',MN_USER+MN_SCREEN,MN_GRAYED);
    p1:=add_menu_item(p0,'Dessiner',MN_USER+MN_DESSIN,MN_GRAYED);
    p1:=add_menu_item(p0,'',0,MN_DISAB);
    p1:=add_menu_item(p0,'Sortir',0{MN_USER+MN_SORT},MN_ACT);
      p2:=add_menu_item(p1,'Sortir vraiment',MN_USER+MN_SORT,MN_ACT);
      p2:=add_menu_item(p1,'Rester',MN_USER+MN_REST,MN_ACT);
  p0:=add_menu_item(nil,'A propos',0{MN_USER+MN_PRES},MN_ACT);
    p1:=add_menu_item(p0,'Case … cocher',MN_USER+MN_COCH,MN_CHECKED);
  p0:=add_menu_item(nil,'Aide',MN_USER+MN_HELP,MN_ACT);
  push_msg(MN_USER+MN_FILE,test_file,no_data);
  push_msg(MN_USER+MN_OPEN,test_open,no_data);
  push_msg(MN_USER+MN_SCREEN,test_ecran,no_data);
  push_msg(MN_USER+MN_DESSIN,test_draw,no_data);
  push_msg(MN_USER+MN_SORT,test_sort,no_data);
  push_msg(MN_USER+MN_REST,test_rest,no_data);
  push_msg(MN_USER+MN_PRES,test_pres,no_data);
  push_msg(MN_USER+MN_COCH,test_coch,no_data);
  push_msg(MN_USER+MN_HELP,test_help,no_data);
  push_msg(MN_QUIT,test_quit,no_data);
  menu_run;
end;

procedure test_fin_2_clk(var pdata;nmsg:word);
begin
  del_msg_box;
  pop_st;
  pop_msg(MS_L2MOUS);
  pop_msg(MS_R2MOUS);
  del_wait(MS_L2MOUS);
  del_wait(MS_R2MOUS);
end;

procedure test_2_clk(wstr:string);
begin
  msg_box(10,wstr);
  push_st(' /Double cliquer sur la souris pour continuer;');
  push_msg(MS_L2MOUS,test_fin_2_clk,no_data);
  push_msg(MS_R2MOUS,test_fin_2_clk,no_data);
  wait_message(MS_L2MOUS);
  wait_message(MS_R2MOUS);
end;

procedure test_box_fin(wdata:test_typ_box);
begin
  dispose(wdata^.wpstr1);
  dispose(wdata^.wpw);
  dispose(wdata);
  pop_msg(BX_QUIT);
  pop_msg(BX_USER+BX_B1);
  pop_msg(BX_USER+BX_B2);
  pop_msg(BX_USER+BX_B3);
  box_dispose;
end;

procedure test_box_cancel(var pdata;nmsg:word);
var
  wdata:test_typ_box;
begin
  wdata:=@pdata;
  test_box_fin(wdata);
  test_2_clk('ESCAPE, ligne='+fstr(wdata^.wpw^));
end;

procedure test_b1(var pdata;nmsg:word);
var
  wdata:test_typ_box;
begin
  wdata:=@pdata;
  test_box_fin(wdata);
  test_2_clk('Bouton B1, ligne='+fstr(wdata^.wpw^));
end;

procedure test_b2(var pdata;nmsg:word);
var
  wdata:test_typ_box;
begin
  wdata:=@pdata;
  test_box_fin(wdata);
  test_2_clk('Bouton B2, ligne='+fstr(wdata^.wpw^));
end;

procedure test_b3(var pdata;nmsg:word);
var
  wdata:test_typ_box;
begin
  wdata:=@pdata;
  test_box_fin(wdata);
  test_2_clk('Bouton B3, ligne='+fstr(wdata^.wpw^));
end;

function test_out_box(var wstr:string):boolean;
var
  f:boolean;
begin
  f:=wstr<>'';
  if not(f) then
      test_2_clk('Vous devez saisir des caract‚res...');
  test_out_box:=f;
end;

procedure test_select_box1(var pdata;wlin:word;whilite:boolean);
var
  wdata:test_typ_box;
begin
  wdata:=@pdata;
  wdata^.wpw^:=wlin;
  write('Ligne ');
  if whilite then
      reverse_attr;
  write(fstr(wlin));
  if whilite then
      reverse_attr;
end;

procedure test_select_box2(var pdata;wlin:word;whilite:boolean);
var
  wdata:test_typ_box;
begin
  wdata:=@pdata;
  wdata^.wpw^:=wlin;
  if whilite then
      reverse_attr;
  write(fstr(wlin));
  if wlin=1 then
      write('ere')
    else
      write('eme');
  if whilite then
      reverse_attr;
  write(' ligne');
end;

function test_exit_select(var pdata;wlin:word):boolean;
var
  wdata:test_typ_box;
begin
  wdata:=@pdata;
  wdata^.wpw^:=wlin;
  test_exit_select:=true;
(*  test_2_clk('Sortie sur ligne='+fstr(wdata^.wpw^)); *)
end;

procedure test_box;
var
  wdata:test_typ_box;
begin
  show_mouse;
  new(wdata);
  new(wdata^.wpstr1);
  new(wdata^.wpw);
  wdata^.wpstr1^:='AbCdEf';
  wdata^.wpw^:=0;
  push_msg(BX_QUIT,test_box_cancel,wdata^);
  push_msg(BX_USER+BX_B1,test_b1,wdata^);
  push_msg(BX_USER+BX_B2,test_b2,wdata^);
  push_msg(BX_USER+BX_B3,test_b3,wdata^);
  init_box;
  with wdata^ do
  begin
    p_b1:=add_check_box(3,5,'B1',0,BX_USER+BX_B1);
    p_b2:=add_check_box(7,7,'B2',0,BX_USER+BX_B2);
    p_b3:=add_check_box(11,9,'B3',0,BX_USER+BX_B3);
    p_inp1:=add_input_box(5,12,wdata^.wpstr1^,10,test_out_box);
    p_sel1:=add_select_box(3,15,20,7,test_select_box1,wdata^,test_exit_select,
                           30,1,true);
    p_sel2:=add_select_box(43,15,20,7,test_select_box2,wdata^,test_exit_select,
                           30,1,true);
  end;
  box_run;
end;

function fstr(x:longint):string;
var
  s:string;
begin
  str(x,s);
  fstr:=s;
end;

var
  i:word;

begin
  iptr_dbg:=0;
  this_get:=nil;
  max_get:=0;
  i_input_proc:=0;
  quit_prog:=false;
  save_box(1,1,80,25);
      begin
        init_main;
        (*test_get_dbf;*)
        clrscr;
        for i:=1 to 25*80 do
          write('A');
        test_menu;
       (* test_box; *)
        run_main;
      end;
(*  hide_mouse; *)
  restore_box;
  if test_memavail<>memavail then
      warning_box(10,'Erreur d''allocation memoire : '+
                  'Init-Fin='+fstr(test_memavail-memavail)+' ...');
end.
