{$IFNDEF DEBUG}

{$A+,B-,D-,E-,F-,I-,L-,N-,O-,R-,S-,V-}
{$M 16384,0,655360}

{$ENDIF}

unit dbmenu;

Interface
uses crt,dbrun;

type
  t_item_stat=(mn_act,mn_disab,mn_grayed,mn_checked);
  p_menu_item=^t_menu_item;
  t_menu_item=record
    lib_item:string[40];
    nmsg:word;
    item_stat:t_item_stat;
    good_col,max_len,item_rank:byte;
    next_item,sub_menu,parent_menu:p_menu_item;
  end;
  p_menu=^t_menu;
  t_exit_menu=function(var wdat):boolean;
  t_menu=record
    fn_exit_menu:t_exit_menu;
    data_exit:pointer;
    cur_item,
    first_item:p_menu_item;
    prev_menu:p_menu;
  end;
  o_menu=record
    x_cur_item:word;
  end;

var
  last_menu:p_menu;

procedure init_menu(when_exit_menu:t_exit_menu;var menu_exit_data);
function dflt_menu_exit(var wdata):boolean;
function add_menu_item(parent_item:p_menu_item;lstr:string;lmsg:word;
                       lstat:t_item_stat):p_menu_item;
function insert_menu_item(friend_item:p_menu_item;lstr:string;lmsg:word;
                          lstat:t_item_stat):p_menu_item;
procedure get_menu_item(wpitem:p_menu_item;var lstr:string;var lmsg:word;
                        var lstat:t_item_stat;var wcol,lmax,lrank:byte);
procedure put_menu_item(wpitem:p_menu_item;lstr:string;lmsg:word;
                        lstat:t_item_stat;wcol,lmax,lrank:byte);
procedure put_menu(wpitem:p_menu_item;do_save:boolean);
procedure kill_menu;
procedure menu_run;

Implementation

function dflt_menu_exit(var wdata):boolean;
begin
  dflt_menu_exit:=true;
end;

procedure init_menu(when_exit_menu:t_exit_menu;var menu_exit_data);
var
  wmenu:p_menu;
begin
  new(wmenu);
  with wmenu^ do
  begin
    fn_exit_menu:=when_exit_menu;
    data_exit:=@menu_exit_data;
    cur_item:=nil;
    first_item:=nil;
    prev_menu:=last_menu;
  end;
  last_menu:=wmenu;
end;

procedure init_menu_item(witem,parent_item:p_menu_item;
                         lstr:string;lmsg:word;lstat:t_item_stat);
begin
  with witem^ do
  begin
    lib_item:=lstr;
    nmsg:=lmsg;
    item_stat:=lstat;
    sub_menu:=nil;
    parent_menu:=parent_item;
  end;
end;

function add_menu_item(parent_item:p_menu_item;
                       lstr:string;lmsg:word;lstat:t_item_stat):p_menu_item;
var
  witem:p_menu_item;
begin
  with last_menu^ do
  begin
    if parent_item=nil then
        witem:=first_item
      else
        witem:=parent_item^.sub_menu;
    if witem=nil then
        begin
          new(witem);
          if parent_item=nil then
              first_item:=witem
            else
              parent_item^.sub_menu:=witem;
        end
      else
        begin
          while witem^.next_item<>nil do
            witem:=witem^.next_item;
          new(witem^.next_item);
          witem:=witem^.next_item;
        end;
    init_menu_item(witem,parent_item,lstr,lmsg,lstat);
    witem^.next_item:=nil;
  end;
  add_menu_item:=witem;
end;

procedure get_menu_item(wpitem:p_menu_item;var lstr:string;var lmsg:word;
                        var lstat:t_item_stat;var wcol,lmax,lrank:byte);
begin
  with wpitem^ do
  begin
    lstr:=lib_item;
    lmsg:=nmsg;
    lstat:=item_stat;
    wcol:=good_col;
    lmax:=max_len;
    lrank:=item_rank;
  end;
end;

procedure get_pred_item(var wpitem:p_menu_item;var lstr:string;
                        var lmsg:word;var lstat:t_item_stat);
var
  wppitem:p_menu_item;
begin
  if wpitem^.parent_menu<>nil then
      wppitem:=wpitem^.parent_menu^.sub_menu
    else
      wppitem:=last_menu^.first_item;
  if wppitem=wpitem then
      wppitem:=nil
    else
      begin
        while wppitem^.next_item<>wpitem do
          wppitem:=wppitem^.next_item;
        with wppitem^ do
        begin
          lstr:=lib_item;
          lmsg:=nmsg;
          lstat:=item_stat;
        end;
     end;
  wpitem:=wppitem;
end;

procedure get_succ_item(var wpitem:p_menu_item;var lstr:string;
                        var lmsg:word;var lstat:t_item_stat);
begin
  wpitem:=wpitem^.next_item;
  if wpitem<>nil then
      with wpitem^ do
      begin
        lstr:=lib_item;
        lmsg:=nmsg;
        lstat:=item_stat;
      end;
end;

procedure get_pred_niv(var wpitem:p_menu_item;var lstr:string;
                       var lmsg:word;var lstat:t_item_stat);
begin
  wpitem:=wpitem^.parent_menu;
  if wpitem<>nil then
      with wpitem^ do
      begin
        lstr:=lib_item;
        lmsg:=nmsg;
        lstat:=item_stat;
      end;
end;

procedure get_succ_niv(var wpitem:p_menu_item;var lstr:string;
                       var lmsg:word;var lstat:t_item_stat);
begin
  wpitem:=wpitem^.sub_menu;
  if wpitem<>nil then
      with wpitem^ do
      begin
        lstr:=lib_item;
        lmsg:=nmsg;
        lstat:=item_stat;
      end;
end;

function get_first_of_niv(wpitem:p_menu_item):p_menu_item;
begin
  if wpitem^.parent_menu<>nil then
      wpitem:=wpitem^.parent_menu^.sub_menu
    else
      wpitem:=last_menu^.first_item;
  get_first_of_niv:=wpitem;
end;

function get_last_of_niv(wpitem:p_menu_item):p_menu_item;
begin
  while wpitem^.next_item<>nil do
    wpitem:=wpitem^.next_item;
  get_last_of_niv:=wpitem;
end;

function get_scr_line_of(wpitem:p_menu_item):byte;
var
  wcol,lmax,lrank:byte;
  lmsg:word;
  lstr:string;
  lstat:t_item_stat;
begin
  get_menu_item(wpitem,lstr,lmsg,lstat,wcol,lmax,lrank);
  get_scr_line_of:=lrank;
end;

function get_scr_width_of(wpitem:p_menu_item):byte;
var
  wcol,lmax,lrank:byte;
  lmsg:word;
  lstr:string;
  lstat:t_item_stat;
begin
  get_menu_item(wpitem,lstr,lmsg,lstat,wcol,lmax,lrank);
  if wpitem^.parent_menu=nil then
      get_scr_width_of:=length(lstr)
    else
      get_scr_width_of:=lmax;
end;

procedure xget_col_menu(wcol:byte;wfpitem:p_menu_item;wlin:byte);
var
  lmax:byte;
  wpitem:p_menu_item;
begin
  lmax:=0;
  wpitem:=wfpitem;
  while wpitem<>nil do
  begin
    with wpitem^ do
    begin
      good_col:=wcol;
      item_rank:=wlin;
      if lmax<length(lib_item) then
          lmax:=length(lib_item);
      if parent_menu=nil then
          begin
            xget_col_menu(wcol,wpitem^.sub_menu,3);
            inc(wcol,length(lib_item)+2);
          end
        else
          begin
            inc(wlin);
            xget_col_menu(wcol+3,wpitem^.sub_menu,wlin+1);
          end;
    end;
    wpitem:=wpitem^.next_item;
  end;
  lmax:=lmax+5;
  if (wfpitem^.parent_menu<>nil) and (wcol+lmax>81) then
      wcol:=81-lmax
    else
      wcol:=0;
  if wlin>25 then
      wlin:=wlin-25
    else
      wlin:=0;
  wpitem:=wfpitem;
  while wpitem<>nil do
  begin
    with wpitem^ do
    begin
      max_len:=lmax;
      if wcol<>0 then
          good_col:=wcol;
      if wlin<>0 then
          item_rank:=item_rank-wlin;
    end;
    wpitem:=wpitem^.next_item;
  end;
end;

procedure get_col_menu;
begin
  xget_col_menu(3,last_menu^.first_item,1);
end;

procedure show_item_menu(wpitem:p_menu_item;sel_stat:boolean);
var
  lstr:string;
  lmsg:word;
  lstat:t_item_stat;
  wcol,lmax,i,lrank:byte;
begin
  get_menu_item(wpitem,lstr,lmsg,lstat,wcol,lmax,lrank);
  if not(sel_stat) then
      reverse_attr;
  if (lstat in [MN_GRAYED,MN_DISAB]) then
      if sel_stat then
          lowvideo
        else
          highvideo;
  if wpitem^.parent_menu=nil then
      print_xy(wcol,1,lstr,0)
    else
      if lstr='' then
          begin
            gotoxy(wcol,lrank);
            str_write(b_s[8]);
            for i:=3 to lmax do
              str_write(b_s[6]);
            str_write(b_s[9]);
          end
        else
          begin
            if lstat=MN_CHECKED then
                lstr:='û'+' '+lstr
              else
                lstr:='  '+lstr;
            print_xy(wcol+1,lrank,lstr,lmax-2);
          end;
  if (lstat in [MN_GRAYED,MN_DISAB]) then
      if not(sel_stat) then
          lowvideo;
  if not(sel_stat) then
      reverse_attr;
end;

procedure put_menu_item(wpitem:p_menu_item;lstr:string;lmsg:word;
                        lstat:t_item_stat;wcol,lmax,lrank:byte);
var
  i:word;
  wtab:p_menu_item;
begin
  with wpitem^ do
  begin
    lib_item:=lstr;
    nmsg:=lmsg;
    item_stat:=lstat;
    good_col:=wcol;
    max_len:=lmax;
    item_rank:=lrank;
  end;
  with last_menu^ do
    if (cur_item<>nil) and (cur_item^.parent_menu=wpitem^.parent_menu) then
        show_item_menu(wpitem,wpitem=cur_item);
end;

procedure del_menu(wpitem:p_menu_item);forward;
{$F+}
procedure restore_pred_menu(var pdata;nmsg:word);
var
  this_put:^p_menu_item;
  wpitem:p_menu_item;
begin
  this_put:=@pdata;
  pop_msg(MS_ESC);
  wpitem:=this_put^;
  dispose(this_put);
  del_menu(wpitem);
end;
{$F-}
procedure put_menu(wpitem:p_menu_item;do_save:boolean);
var
  m,l:byte;
  lstr:string;
  lmsg:word;
  lstat:t_item_stat;
  wcol,lmax,lrank:byte;
  wppitem:p_menu_item;
  this_put:^p_menu_item;
begin
  reverse_attr;
  m:=0;
  get_menu_item(wpitem,lstr,lmsg,lstat,wcol,lmax,lrank);
  if wpitem^.parent_menu=nil then
      print_xy(1,1,'',80)
    else
      begin
        if do_save then
            begin
              new(this_put);
              this_put^:=wpitem;
              push_msg(MS_ESC,restore_pred_menu,this_put^);
            end;
        wppitem:=wpitem;
        while wppitem<>nil do
        begin
          inc(m);
          get_succ_item(wppitem,lstr,lmsg,lstat);
        end;
        inc(m,2);
        l:=get_scr_line_of(get_first_of_niv(wpitem))-1;
        if do_save then
            save_box(wcol,l,wcol+lmax-1,l+m-1);
        draw_box(wcol,l,wcol+lmax-1,l+m-1,BX_DFT,BX_CLS);
      end;
  wpitem:=get_first_of_niv(wpitem);
  while wpitem<>nil do
  begin
    show_item_menu(wpitem,true); (* En fait devrait etre FALSE *)
    get_succ_item(wpitem,lstr,lmsg,lstat);
  end;
  show_item_menu(last_menu^.cur_item,false); (* En fait devrait etre TRUE *)
  reverse_attr;
end;

procedure del_menu_item(wpitem:p_menu_item);
var
  wppitem:p_menu_item;
begin
  while wpitem<>nil do
  begin
    wppitem:=wpitem^.next_item;
    del_menu_item(wpitem^.sub_menu);
    dispose(wpitem);
    wpitem:=wppitem;
  end;
end;

procedure del_menu(wpitem:p_menu_item);
var
  wmenu:p_menu;
  lstr:string;
  lmsg:word;
  lstat:t_item_stat;
  f:boolean;
begin
  f:=wpitem=nil;
  if not(f) then
      f:=wpitem^.parent_menu=nil;
  if not(f) then
      begin
        restore_box;
        get_pred_niv(wpitem,lstr,lmsg,lstat);
        last_menu^.cur_item:=wpitem;
        put_menu(get_first_of_niv(wpitem),false);
      end
    else
      begin
        wmenu:=last_menu^.prev_menu;
        del_menu_item(last_menu^.first_item);
        dispose(last_menu);
        last_menu:=wmenu;
        if last_menu<>nil then
            put_menu(last_menu^.first_item,false)
          else
            begin
              reverse_attr;
              gotoxy(1,1);
              clreol;
              reverse_attr;
            end;
      end;
end;
{$F+}
procedure dispose_menu(var pdata;nmsg:word);
var
  this_menu:^o_menu;
begin
  if last_menu^.fn_exit_menu(last_menu^.data_exit^) then
      begin
        this_menu:=@pdata;
        pop_msg(MS_ESC);
        pop_msg(MS_KEY);
        pop_msg(MS_MOV);
        pop_msg(MS_L1MOUS);
        dispose(this_menu);
        del_menu(nil);
        post_message(MN_QUIT);
      end;
end;
{$F-}
function item_niv(wpitem:p_menu_item):byte;
var
  i:byte;
begin
  i:=0;
  while wpitem^.parent_menu<>nil do
  begin
    inc(i);
    wpitem:=wpitem^.parent_menu;
  end;
  item_niv:=i;
end;
{$F+}
procedure menu_key(var pdata;nmsg:word);
var
  this_menu:^o_menu;
  wpitem:p_menu_item;
  lstr:string;
  lmsg:word;
  lstat:t_item_stat;
  wcol,lmax,lrank:byte;
begin
  this_menu:=@pdata;
  with this_menu^,last_menu^ do
  begin
    get_menu_item(cur_item,lstr,lmsg,lstat,wcol,lmax,lrank);
    case mov_exit of
      no_mov:warning_box(10,'Les raccourcis ne sont pas support‚s...');
      mov_cr:
      if not(lstat in [MN_GRAYED,MN_DISAB]) then
          begin
            post_message(lmsg);
            wpitem:=cur_item;
            get_succ_niv(wpitem,lstr,lmsg,lstat);
            if wpitem<>nil then
                begin
                  cur_item:=wpitem;
                  put_menu(cur_item,true);
                end;
          end;
      mov_up:
      if cur_item^.parent_menu<>nil then
          begin
            show_item_menu(cur_item,false);
            wpitem:=cur_item;
            get_pred_item(wpitem,lstr,lmsg,lstat);
            while (wpitem<>nil) and (lstr='') and
                  (lstat in [MN_GRAYED,MN_DISAB]) do
              get_pred_item(wpitem,lstr,lmsg,lstat);
            if wpitem<>nil then
                cur_item:=wpitem
              else
                cur_item:=get_last_of_niv(cur_item);
            show_item_menu(cur_item,true);
          end;
      mov_down:
      if cur_item^.parent_menu<>nil then
          begin
            show_item_menu(cur_item,false);
            wpitem:=cur_item;
            get_succ_item(wpitem,lstr,lmsg,lstat);
            while (wpitem<>nil) and (lstr='') and
                  (lstat in [MN_GRAYED,MN_DISAB]) do
              get_succ_item(wpitem,lstr,lmsg,lstat);
            if wpitem<>nil then
                cur_item:=wpitem
              else
                cur_item:=get_first_of_niv(cur_item);
            show_item_menu(cur_item,true);
          end;
      mov_right:
      if cur_item^.parent_menu=nil then
          begin
            show_item_menu(cur_item,false);
            wpitem:=cur_item;
            get_succ_item(wpitem,lstr,lmsg,lstat);
            while (wpitem<>nil) and (lstr='') and
                  (lstat in [MN_GRAYED,MN_DISAB]) do
              get_succ_item(wpitem,lstr,lmsg,lstat);
            if wpitem<>nil then
                cur_item:=wpitem
              else
                cur_item:=get_first_of_niv(cur_item);
            show_item_menu(cur_item,true);
          end
        else
          if item_niv(cur_item)=1 then
              begin
                send_message(MS_ESC);
                wpitem:=cur_item;
                get_succ_item(wpitem,lstr,lmsg,lstat);
                if wpitem=nil then
                    wpitem:=get_first_of_niv(cur_item);
                cur_item:=wpitem;
                put_menu(wpitem,false);
                get_succ_niv(wpitem,lstr,lmsg,lstat);
                if wpitem<>nil then
                    begin
                      cur_item:=wpitem;
                      put_menu(wpitem,true);
                    end;
                show_item_menu(cur_item,true);
              end;
      mov_left:
      if cur_item^.parent_menu=nil then
          begin
            show_item_menu(cur_item,false);
            wpitem:=cur_item;
            get_pred_item(wpitem,lstr,lmsg,lstat);
            while (wpitem<>nil) and (lstr='') and
                  (lstat in [MN_GRAYED,MN_DISAB]) do
              get_pred_item(wpitem,lstr,lmsg,lstat);
            if wpitem<>nil then
                cur_item:=wpitem
              else
                cur_item:=get_last_of_niv(cur_item);
            show_item_menu(cur_item,true);
          end
        else
          if item_niv(cur_item)=1 then
              begin
                send_message(MS_ESC);
                wpitem:=cur_item;
                get_pred_item(wpitem,lstr,lmsg,lstat);
                if wpitem=nil then
                    wpitem:=get_last_of_niv(cur_item);
                cur_item:=wpitem;
                put_menu(wpitem,false);
                get_succ_niv(wpitem,lstr,lmsg,lstat);
                if wpitem<>nil then
                    begin
                      put_menu(wpitem,true);
                      cur_item:=wpitem;
                    end;
                show_item_menu(cur_item,true);
              end;
    end;
  end;
end;

procedure menu_mouse(var pdata;nmsg:word);
var
  this_menu:^o_menu;
  cm,lm:byte;
  wpitem:p_menu_item;
  lmsg:word;
  wcol,lmax,lrank:byte;
  lstr:string;
  lstat:t_item_stat;

  procedure get_mouse_item;
  begin
    get_menu_item(wpitem,lstr,lmsg,lstat,wcol,lmax,lrank);
    while (wpitem<>nil) and
          not((wcol<=cm) and (wcol+get_scr_width_of(wpitem)>cm) and
              (get_scr_line_of(wpitem)=lm)) do
    begin
      get_succ_item(wpitem,lstr,lmsg,lstat);
      get_menu_item(wpitem,lstr,lmsg,lstat,wcol,lmax,lrank);
    end;
  end;

begin
  this_menu:=@pdata;
  cm:=sys_mouse_col;
  lm:=sys_mouse_lin;
  with last_menu^ do
  begin
    wpitem:=first_item;
    get_mouse_item;
    if wpitem<>nil then
        begin
          while item_niv(cur_item)>0 do
            send_message(MS_ESC);
        end
      else
        if item_niv(cur_item)>0 then
            begin
              wpitem:=get_first_of_niv(cur_item);
              get_mouse_item;
              if wpitem=nil then
                  send_message(MS_ESC);
            end;
    if (wpitem<>nil) and (lstr<>'') and not(lstat in [MN_GRAYED,MN_DISAB]) then
        begin
          show_item_menu(cur_item,false);
          cur_item:=wpitem;
          show_item_menu(cur_item,true);
          mov_exit:=mov_cr;
          send_message(MS_MOV);
        end;
  end;
end;
{$F-}
procedure kill_menu;
begin
  post_message(MS_ESC);
end;

procedure menu_run;
var
  this_menu:^o_menu;
begin
  new(this_menu);
  last_menu^.cur_item:=last_menu^.first_item;
  get_col_menu;
  put_menu(last_menu^.first_item,true);
  show_item_menu(last_menu^.first_item,true);
  push_msg(MS_ESC,dispose_menu,this_menu^);
  push_msg(MS_KEY,menu_key,this_menu^);
  push_msg(MS_MOV,menu_key,this_menu^);
  push_msg(MS_L1MOUS,menu_mouse,this_menu^);
end;

function insert_menu_item(friend_item:p_menu_item;lstr:string;lmsg:word;
                          lstat:t_item_stat):p_menu_item;
var
  witem:p_menu_item;
begin
  if friend_item^.parent_menu=nil then
      witem:=last_menu^.first_item
    else
      witem:=get_first_of_niv(friend_item);
  while witem^.next_item<>friend_item do
    witem:=witem^.next_item;
  new(witem^.next_item);
  witem:=witem^.next_item;
  witem^.next_item:=friend_item;
  init_menu_item(witem,friend_item^.parent_menu,lstr,lmsg,lstat);
  insert_menu_item:=witem;
end;

begin
  last_menu:=nil;
end.
