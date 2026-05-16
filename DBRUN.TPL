{$IFNDEF DEBUG}

{$A+,B-,D-,E-,F-,I-,L-,N-,O-,R-,S-,V-}
{$M 16384,0,655360}

{$ENDIF}

unit dbrun;

Interface
uses crt,dbmouse;

const
  MS_ESC=1;
  MS_KEY=2;
  MS_FNC=3;
  MS_MOV=4;
  MS_L1MOUS=5;
  MS_L2MOUS=6;
  MS_R1MOUS=7;
  MS_R2MOUS=8;
  MN_LOOP=9;
  MN_QUIT=10;
  BX_QUIT=11;
  MN_USER=511;
  BX_USER=1023;

  BX_DBL=true;
  BX_CLS=true;
  BX_DFT=false;
  ESC=#27;
  ARROW_UP=#72;
  ARROW_DOWN=#80;
  ARROW_LEFT=#75;
  ARROW_RIGHT=#77;
  HOME=#71;
  KEY_END=#79;
  PAGE_UP=#73;
  PAGE_DOWN=#81;
  SUPP=#83;
  BCKSP=#8;
  CRLF=#13;
  BELL=#07;
  TAB=#9;
  sTAB=#15;
  PF=127;
  KEY_PF=59;
  SHIFT_PF=84;
  CTL_PF=94;
  ALT_PF=104;
  b_d:string[11]='É»È¼ºÍÎÌ¹ÊË';
  b_s:string[11]='Ú¿ÀÙ³ÄÅÃ´ÁÂ';
  NO_DATA:pointer=NIL;

type
  typ_move=(no_mov,mov_cr,mov_up,mov_down,mov_left,mov_right,mov_begin,mov_end,
            mov_page_up,mov_page_down,mov_supp,mov_tab,mov_stab);
  p_str_sta=^t_str_sta;
  t_str_sta=record
    msg_st:string[80];
    prev_st:p_str_sta;
  end;
  t_vid_item=record
    asc_val:char;
    att_val:byte;
  end;
  p_sav_box=^t_sav_box;
  t_sav_inf=record
    col1,lin1,col2,lin2:byte;
    cur_x,cur_y:byte;
    prev_box:p_sav_box;
  end;
  t_sav_box=record
    sav_inf:t_sav_inf;
    sav_box:array[1..2000] of t_vid_item;
  end;
  t_vid_scr=array[1..25,1..80] of t_vid_item;
  t_msg_proc=procedure(var pmsg;nmsg:word);
  p_stack_proc=^t_stack_proc;
  t_stack_proc=record
    fproc:t_msg_proc;
    fdata:pointer;
    prev_proc:p_stack_proc;
  end;
  p_list_msg=^t_list_msg;
  t_list_msg=record
    nmsg:word;
    last_proc:p_stack_proc;
    next_msg:p_list_msg
  end;
  p_list_send=^t_list_send;
  t_list_send=record
    nmsg:word;
    next_send:p_list_send;
  end;
  t_list_man=record
    first_send,last_send:p_list_send;
  end;
  p_env_msg_man=^t_env_msg_man;
  t_env_msg_man=record
    first_msg:p_list_msg;
    list_man:t_list_man;
    first_wait:p_list_send;
    prev_env:p_env_msg_man;
  end;
  pchar=^char;
  pstring=^string;


var
  sh,kp,mb,av,ap,rs:pstring;
  VID_PTR:t_vid_scr absolute $B800:0;
  last_st:p_str_sta;
  last_box:p_sav_box;
  ctl_fnc:byte;
  sys_key:char;
  mov_exit:typ_move;
  last_msg_man:p_env_msg_man;
  click_mouse:record
    col,lin:byte;
    mouse_disabled:boolean;
  end;

procedure reverse_attr;
procedure save_box(c1,l1,c2,l2:byte);
procedure restore_box;
procedure draw_box(c1,l1,c2,l2:byte;lin_typ,box_cls:boolean);
procedure push_msg(nmsg:word;mproc:t_msg_proc;var mdata);
procedure pop_msg(nmsg:word);
procedure send_message(nmsg:word);
procedure post_message(nmsg:word);
procedure wait_message(nmsg:word);
procedure del_wait(nmsg:word);
procedure init_main;
procedure run_main;
procedure print_xy(c,l:byte;s:string;t:integer);
procedure str_write(s:string);
procedure print_st;
procedure push_st(st:string);
procedure pop_st;
procedure msg_box(l1:byte;err_msg:string);
procedure del_msg_box;
procedure warning_box(l1:byte;err_msg:string);
function sys_mouse_col:byte;
function sys_mouse_lin:byte;
procedure disable_mouse;
procedure enable_mouse;
function is_mouse_enabled:boolean;
procedure write_zstr(p:pchar);
procedure writeln_zstr(p:pchar);
procedure write_str(p:pstring);
procedure writeln_str(p:pstring);
procedure write_char(p:char);
procedure mem_move(p_org,p_dest:pointer;s:word);

Implementation
{$F-}

{$L dbrun.obj}

procedure enable_mouse;
begin
  click_mouse.mouse_disabled:=false;
  show_mouse;
end;

procedure disable_mouse;
begin
  click_mouse.mouse_disabled:=true;
  hide_mouse;
end;

function is_mouse_enabled:boolean;
begin
  is_mouse_enabled:=not(click_mouse.mouse_disabled);
end;

function sys_mouse_col:byte;external;

function sys_mouse_lin:byte;external;

procedure reverse_attr;external;

procedure save_box(c1,l1,c2,l2:byte);
var
  i,j,k:word;
  w_box:p_sav_box;
begin
  if is_mouse_enabled then
      hide_mouse;
  i:=c2-c1+1;
  j:=l2-l1+1;
  getmem(w_box,sizeof(t_sav_inf)+2*i*j);
  with w_box^ do
  begin
    with sav_inf do
    begin
      col1:=c1;
      lin1:=l1;
      col2:=c2;
      lin2:=l2;
      cur_x:=wherex;
      cur_y:=wherey;
      prev_box:=last_box;
    end;
    k:=1;
    for j:=l1 to l2 do
    begin
      if checksnow then
          while port[$3DA]=$08 do;
      for i:=c1 to c2 do
      begin
        sav_box[k]:=VID_PTR[j,i];
        inc(k);
      end;
    end;
  end;
  last_box:=w_box;
end;

procedure restore_box;
var
  i,j,k:word;
  w_box:p_sav_box;
begin
  if is_mouse_enabled then
      hide_mouse;
  with last_box^,sav_inf do
  begin
    k:=1;
    for j:=lin1 to lin2 do
    begin
      if checksnow then
          while port[$3DA]=$08 do;
      for i:=col1 to col2 do
      begin
        VID_PTR[j,i]:=sav_box[k];
        inc(k);
      end;
    end;
    i:=col2-col1+1;
    j:=lin2-lin1+1;
    gotoxy(cur_x,cur_y);
  end;
  w_box:=last_box;
  last_box:=last_box^.sav_inf.prev_box;
  freemem(w_box,sizeof(t_sav_inf)+2*i*j);
end;

procedure draw_box(c1,l1,c2,l2:byte;lin_typ,box_cls:boolean);
  (*  É   »   È   ¼   º   Í   Î   Ì   ¹   Ê   Ë  *)
  (*  Ú   ¿   À   Ù   ³   Ä   Å   Ã   ´   Á   Â  *)
  (*  1   2   3   4   5   6   7   8   9   10  11 *)
var
  i,j:byte;
  b_t:string;
begin
  if is_mouse_enabled then
      hide_mouse;
  if lin_typ then
      b_t:=b_d
    else
      b_t:=b_s;
  gotoxy(c1,l1);
  write(b_t[1]);
  for i:=c1+1 to c2-1 do
    write(b_t[6]);
  write(b_t[2]);
  for i:=l1+1 to l2-1 do
  begin
    gotoxy(c1,i);
    write(b_t[5]);
    if box_cls then
        for j:=c1+1 to c2-1 do
          write(' ')
      else
        gotoxy(c2,i);
    write(b_t[5]);
  end;
  gotoxy(c1,l2);
  write(b_t[3]);
  for i:=c1+1 to c2-1 do
    write(b_t[6]);
  write(b_t[4]);
end;

procedure push_msg(nmsg:word;mproc:t_msg_proc;var mdata);external;

procedure pop_msg(nmsg:word);external;

procedure wait_message(nmsg:word);external;

procedure del_wait(nmsg:word);external;

function waited_msg(nmsg:word):boolean;external;

procedure run_msg(nmsg:word);external;

procedure send_message(nmsg:word);external;

procedure post_message(nmsg:word);external;

function read_message:word;external;

procedure done_main;external;

procedure run_main;external;

procedure str_write(s:string);
begin
  if is_mouse_enabled then
      hide_mouse;
  write(s);
end;

procedure print_xy(c,l:byte;s:string;t:integer);
begin
  gotoxy(c,l);
  if length(s)<abs(t) then
      begin
        while length(s)<abs(t) do
          s:=s+' ';
      end
    else
      if (t<>0) and (length(s)>abs(t)) then
          if t<0 then
              s:=copy(s,length(s)+t+1,-t)
            else
              s:=copy(s,1,t);
  if is_mouse_enabled then
      hide_mouse;
  write(s);
end;

procedure print_st;
var
  i:word;
  st,sst:string;
begin
  if is_mouse_enabled then
      hide_mouse;
  st:=last_st^.msg_st;
  gotoxy(1,25);
  reverse_attr;
  clreol;
  while st<>'' do
  begin
    i:=pos(';',st+';');
    sst:=copy(st,1,i-1);
    if i<length(st) then
        st:=copy(st,i+1,length(st)-i)
      else
        st:='';
    i:=pos('/',sst);
    HighVideo;
    write(copy(sst,1,i-1));
    LowVideo;
    write(' ',copy(sst,i+1,length(sst)-i),'  ');
  end;
  reverse_attr;
end;

procedure push_st(st:string);
var
  w_st:p_str_sta;
begin
  new(w_st);
  w_st^.prev_st:=last_st;
  w_st^.msg_st:=st;
  last_st:=w_st;
  print_st;
end;

procedure pop_st;
var
  w_st:p_str_sta;
begin
  if last_st^.prev_st=nil then
      begin
        gotoxy(1,25);
        clreol;
        dispose(last_st);
        last_st:=nil;
      end
    else
      begin
        w_st:=last_st;
        last_st:=last_st^.prev_st;
        dispose(w_st);
        print_st;
      end;
end;

procedure msg_box(l1:byte;err_msg:string);
var
  c1:byte;
begin
  if err_msg<>'' then
      begin
        c1:=(80-length(err_msg)) div 2;
        save_box(c1,l1,c1+length(err_msg)+3,l1+2);
        reverse_attr;
        draw_box(c1,l1,c1+length(err_msg)+3,l1+2,bx_dbl,bx_cls);
        print_xy(c1+2,l1+1,err_msg,0);
        reverse_attr;
      end;
end;

procedure del_msg_box;
begin
  restore_box;
end;

procedure set_ctl_fnc(k:char);
begin
  ctl_fnc:=0;
  case ord(k) of
    KEY_PF..KEY_PF+9:ctl_fnc:=ord(k)-58;
    SHIFT_PF..SHIFT_PF+9:ctl_fnc:=ord(k)-83+10;
    CTL_PF..CTL_PF+9:ctl_fnc:=ord(k)-93+20;
    ALT_PF..ALT_PF+9:ctl_fnc:=ord(k)-103+30;
    else
      ctl_fnc:=0;
  end;
  if ctl_fnc<>0 then
      inc(ctl_fnc,PF);
end;

function get_sys_key:char;
var
  s:char;
begin
  s:=#0;
  ctl_fnc:=0;
  mov_exit:=no_mov;
  while (s=#0) and (ctl_fnc=0) and (mov_exit=no_mov) do
  begin
    s:=readkey;
    case s of
      #00:
      begin
        s:=readkey;
        case s of
          ARROW_UP:mov_exit:=mov_up;
          ARROW_DOWN:mov_exit:=mov_down;
          ARROW_LEFT:mov_exit:=mov_left;
          ARROW_RIGHT:mov_exit:=mov_right;
          PAGE_UP:mov_exit:=mov_page_up;
          PAGE_DOWN:mov_exit:=mov_page_down;
          HOME:mov_exit:=mov_begin;
          KEY_END:mov_exit:=mov_end;
          SUPP:mov_exit:=mov_supp;
          sTAB:mov_exit:=mov_stab;
          else
            begin
              set_ctl_fnc(s);
              if ctl_fnc=0 then
                  s:=#0;
            end;
        end;
      end;
      CRLF:
      begin
        mov_exit:=mov_cr;
        ctl_fnc:=ord(CRLF);
      end;
      ESC:ctl_fnc:=ord(ESC);
      TAB:mov_exit:=mov_tab;
    end;
  end;
  get_sys_key:=s;
end;

procedure warning_box(l1:byte;err_msg:string);
begin
  if err_msg<>'' then
      begin
        write(BELL);
        msg_box(l1,err_msg);
        push_st('CR - ESC/Continuer;');
        while not(get_sys_key in [CRLF,ESC]) do;
        pop_st;
        del_msg_box;
      end;
end;

procedure init_main;external;

function xport(x:word):byte;
begin
  xport:=port[x];
end;

function xget_mem(s:word):pointer;
var
  p:pointer;
begin
  getmem(p,s);
  xget_mem:=p;
end;

procedure xfree_mem(p:pointer;s:word);
begin
  freemem(p,s);
end;

const
  ssh:string[20]='show_mouse';
  skp:string[20]='keypressed';
  smb:string[20]='mouse_click';
  sav:string[20]='avant read';
  sap:string[20]='apr‚s read';
  srs:string[20]='rien du tout';

procedure write_zstr(p:pchar);
begin
  while p^<>#0 do
  begin
    write(p^);
    p:=pointer(longint(p)+1);
  end;
end;

procedure writeln_zstr(p:pchar);
begin
  write_zstr(p);
  writeln;
end;

procedure write_str(p:pstring);
begin
  write(p^);
end;

procedure writeln_str(p:pstring);
begin
  writeln(p^);
end;

procedure write_char(p:char);
begin
  write(p);
end;

procedure mem_move(p_org,p_dest:pointer;s:word);
begin
  move(p_org^,p_dest^,s);
end;

begin
  sh:=@ssh;kp:=@skp;mb:=@smb;av:=@sav;ap:=@sap;rs:=@srs;
  last_st:=nil;
  last_box:=nil;
  last_msg_man:=nil;
  text_mouse_on;
  enable_mouse;
  put_new_mouse(1,1);
end.
