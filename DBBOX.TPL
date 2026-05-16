{$IFNDEF DEBUG}

{$A+,B-,D-,E-,F-,I-,L-,N-,O-,R-,S-,V-}
{$M 16384,0,655360}

{$ENDIF}

unit dbbox;

Interface
uses crt,dbrun,dbmouse;

const
  BX_RIGHT_ARROW=#16;
  BX_LEFT_ARROW=#17;
  BX_UP_ARROW=#30;
  BX_DOWN_ARROW=#31;

type
  t_box_proc=function(var wstr:string):boolean;
  pstring=^string;
  t_typ_box=(select_box,input_box,check_box);
  p_input_box=^t_input_box;
  t_box_select=procedure(var wcontext;wlin:word;whilite:boolean);
  t_exit_select=function(var wcontext;wlin:word):boolean;
  t_input_box=record
    b_typ:t_typ_box;
    b_col,b_lin,b_len:byte; (* HEIGHT always = 3 *)
    b_lstr:byte;
    b_pstr:pstring;         (* length(B_PSTR) <= B_LEN - 2 , ALWAYS *)
    next_box,prev_box:p_input_box;
    b_cur_prn,b_cur_char:byte;
    case t_typ_box of
      input_box:
        (b_right_arrow,b_left_arrow:boolean;b_out_proc:t_box_proc;);
      check_box:
        (b_nmsg:word;);
      select_box:(
        b_hei:byte;
        b_select,
        b_draw,
        b_draw_frame,
        b_up_arrow,
        b_down_arrow:boolean;
        b_in_print:t_box_select;  (* Le bien aim‚ CALL_BACK... *)
        b_prn_context:pointer;
        b_exit_sel:t_exit_select;
        b_imax,
        b_itab:word;
        b_iofs:byte;
        b_is_drop:boolean;
        b_stat:boolean;
        );
  end;
  p_box_man=^t_box_man;
  t_box_man=record
    first_box,last_box,cur_box:p_input_box;
    prev_box_man:p_box_man;
  end;

var
  last_box_man:p_box_man;

procedure clear_screen_box(c1,l1,c2,l2:byte);
function fstr(x:longint):string;
function max(x,y:longint):longint;

function no_out_box(var wstr:string):boolean;

procedure init_box;
function add_check_box(wcol,wlin:byte;wstr:string;wlen:byte;nmsg:word)
                      :p_input_box;
function add_input_box(wcol,wlin:byte;var wstr:string;wlen:byte;
                       woutproc:t_box_proc):p_input_box;
function add_select_box(wcol,wlin,wlen,whei:byte;
                        winprint:t_box_select;var wcontext;
                        wexitprn:t_exit_select;
                        wmax,wcur:word;do_select:boolean):p_input_box;
procedure get_select_box(wbox:p_input_box;var wcol,wlin,wlen,whei:byte;
                         var wmax,wcur:word;var do_select:boolean);
procedure put_select_box(wbox:p_input_box;wcol,wlin,wlen,whei:byte;
                         wmax,wcur:word;do_select:boolean);
function add_drop_box(wcol,wlin,wlen,whei:byte;
                       winprint:t_box_select;var wcontext;
                       wexitprn:t_exit_select;
                       wmax,wcur:word;do_select:boolean):p_input_box;

procedure redraw_box(wbox:p_input_box);
procedure goto_box(wbox:p_input_box);
procedure remove_box(wbox:p_input_box);
procedure box_dispose;

procedure box_run;

Implementation

{$L dbbox.obj}

procedure clear_screen_box(c1,l1,c2,l2:byte);
var
  i,j:byte;
begin
  for j:=l1 to l2 do
  begin
    gotoxy(c1,j);
    for i:=c1 to c2 do
      write(' ');
  end;
end;

procedure update_box_man;
begin
  with last_box_man^ do
  begin
    if first_box=nil then
        begin
          new(first_box);
          last_box:=first_box;
          cur_box:=first_box;
          cur_box^.prev_box:=nil;
        end
      else
        begin
          new(last_box^.next_box);
          last_box^.next_box^.prev_box:=last_box;
          last_box:=last_box^.next_box;
        end;
    last_box^.next_box:=nil;
  end;
end;

procedure fill_box_man(wcol,wlin:byte;wstr:string;wlen:byte);
begin
  update_box_man;
  with last_box_man^.last_box^ do
  begin
    b_col:=wcol;
    b_lin:=wlin;
    b_len:=wlen;
    b_lstr:=length(wstr);
    b_cur_prn:=1;
    b_cur_char:=1;
    if b_len=0 then
        b_len:=b_lstr+2;
    if b_len>80 then
        b_len:=80;
  end;
end;

function max(x,y:longint):longint;
begin
  if x>=y then
      max:=x
    else
      max:=y;
end;

procedure init_box;
var
  wbox_man:p_box_man;
begin
  new(wbox_man);
  wbox_man^.prev_box_man:=last_box_man;
  last_box_man:=wbox_man;
  last_box_man^.first_box:=nil;
end;

function add_check_box(wcol,wlin:byte;wstr:string;wlen:byte;nmsg:word)
                      :p_input_box;
begin
  fill_box_man(wcol,wlin,wstr,wlen);
  with last_box_man^,last_box^ do
  begin
    b_typ:=check_box;
    getmem(b_pstr,b_len-1);
    b_pstr^:=wstr;
    b_nmsg:=nmsg;
    add_check_box:=last_box;
  end;
end;

function no_out_box(var wstr:string):boolean;
begin
  no_out_box:=true;
end;

function add_input_box(wcol,wlin:byte;var wstr:string;wlen:byte;
                       woutproc:t_box_proc):p_input_box;
begin
  fill_box_man(wcol,wlin,wstr,wlen);
  with last_box_man^,last_box^ do
  begin
    b_typ:=input_box;
    b_pstr:=@wstr;
    b_left_arrow:=false;
    b_right_arrow:=false;
    b_out_proc:=woutproc;
    add_input_box:=last_box;
  end;
end;

procedure set_select_cur(wbox:p_input_box;wcur:word);
begin
  with wbox^ do
  begin
    if wcur>b_imax then
        wcur:=b_imax;
    if wcur>0 then
        if b_itab+b_hei-2>wcur then
            b_iofs:=wcur-b_itab+1
          else
            if wcur+b_hei<=b_imax+3 then
                b_itab:=wcur
              else
                begin
                  b_itab:=b_imax-b_hei+3;
                  b_iofs:=wcur-b_itab+1;
                end;
  end;
end;

function add_select_box(wcol,wlin,wlen,whei:byte;
                        winprint:t_box_select;var wcontext;
                        wexitprn:t_exit_select;
                        wmax,wcur:word;do_select:boolean):p_input_box;
begin
  fill_box_man(wcol,wlin,'',wlen);
  with last_box_man^,last_box^ do
  begin
    b_typ:=select_box;
    if whei<4 then
        whei:=4;
    b_hei:=whei;
    b_select:=do_select;
    b_draw:=true;
    b_draw_frame:=true;
    b_up_arrow:=false;
    b_down_arrow:=false;
    b_in_print:=winprint;  (* Le bien aim‚ CALL_BACK... *)
    b_prn_context:=@wcontext;
    b_exit_sel:=wexitprn;
    b_imax:=wmax;
    b_itab:=1;
    b_iofs:=1;
    set_select_cur(last_box,wcur);
    b_is_drop:=false;
    add_select_box:=last_box;
  end;
end;

function add_drop_box(wcol,wlin,wlen,whei:byte;
                       winprint:t_box_select;var wcontext;
                       wexitprn:t_exit_select;
                       wmax,wcur:word;do_select:boolean):p_input_box;
begin
  add_drop_box:=add_select_box(wcol,wlin,wlen,whei,winprint,wcontext,
                                wexitprn,wmax,wcur,do_select);
  with last_box_man^.last_box^ do
  begin
    b_is_drop:=true;
    inc(b_lin,2);
    inc(b_col);
    b_stat:=false;
  end;
end;

procedure get_select_box(wbox:p_input_box;var wcol,wlin,wlen,whei:byte;
                         var wmax,wcur:word;var do_select:boolean);
begin
  with wbox^ do
  begin
    wcol:=b_col;
    wlin:=b_lin;
    wlen:=b_len;
    whei:=b_hei;
    do_select:=b_select;
    wmax:=b_imax;
    wcur:=b_itab+b_iofs-1;
  end;
end;

procedure put_select_box(wbox:p_input_box;wcol,wlin,wlen,whei:byte;
                         wmax,wcur:word;do_select:boolean);
begin
  with wbox^ do
  begin
    if wcol=0 then
        wcol:=b_col;
    if wlin=0 then
        wlin:=b_lin;
    if wlen=0 then
        wlen:=b_len;
    if whei=0 then
        whei:=b_hei;
    if (wcol<>b_col) or (wlin<>b_lin) or (wlen<>b_len) or (whei<>b_hei) then
        begin
          clear_screen_box(wcol,wlin,wcol+wlen-1,wlin+whei-1);
          b_draw:=true;
        end;
    if wcur=0 then
        wcur:=b_itab+b_iofs-1;
    b_col:=wcol;
    b_lin:=wlin;
    b_len:=wlen;
    b_hei:=whei;
    if b_iofs+2>b_hei then
        begin
          b_draw:=true;
          b_iofs:=1;
        end;
    b_imax:=wmax;
    if b_itab+b_iofs-1>wmax then
        begin
          b_draw:=true;
          b_itab:=1;
          b_iofs:=1;
        end;
    set_select_cur(wbox,wcur);
    b_select:=do_select;
    if b_draw then
        begin
          b_draw_frame:=true;
          redraw_box(wbox);
        end;
  end;
end;

procedure remove_box(wbox:p_input_box);
begin
  with last_box_man^ do
  begin
    if wbox^.b_typ=check_box then
        freemem(wbox^.b_pstr,wbox^.b_len-1);
    if wbox=last_box then
        last_box:=last_box^.prev_box;
    if wbox=first_box then
        first_box:=first_box^.next_box;
    if wbox=cur_box then
        cur_box:=cur_box^.next_box;
    if wbox^.prev_box<>nil then
        wbox^.prev_box^.next_box:=wbox^.next_box;
    if wbox^.next_box<>nil then
        wbox^.next_box^.prev_box:=wbox^.prev_box;
    dispose(wbox);
  end;
end;

procedure goto_prev_box(wbox:p_input_box);
begin
  with last_box_man^,cur_box^ do
    if prev_box=nil then
        goto_box(last_box)
      else
        goto_box(cur_box^.prev_box);
end;

procedure goto_next_box(wbox:p_input_box);
begin
  with last_box_man^,cur_box^ do
    if next_box=nil then
        goto_box(first_box)
      else
        goto_box(cur_box^.next_box);
end;

procedure remove_all_box;
var
  wbox_man:p_box_man;
begin
  last_box_man^.cur_box:=last_box_man^.first_box;
  while last_box_man^.cur_box<>nil do
    remove_box(last_box_man^.cur_box);
  wbox_man:=last_box_man^.prev_box_man;
  dispose(last_box_man);
  last_box_man:=wbox_man;
end;

procedure box_dispose;
begin
  pop_msg(MS_ESC);
  pop_msg(MS_KEY);
  pop_msg(MS_MOV);
  pop_msg(MS_L1MOUS);
  pop_msg(MS_L2MOUS);
  remove_all_box;
end;

procedure draw_input_box(wbox:p_input_box);forward;

procedure post_quit_box_message(nmsg:word);
var
  sav_cur_box:p_input_box;
begin
  with last_box_man^ do
  begin
    sav_cur_box:=cur_box;
    cur_box:=nil;
    draw_input_box(sav_cur_box);
    cur_box:=sav_cur_box;
  end;
  post_message(nmsg);
end;
{$F+}
procedure box_cancel(var pdata;nmsg:word);
begin
  post_quit_box_message(BX_QUIT);
end;
{$F-}
procedure mouse_cursor(wbox:p_input_box);
var
  k:array[boolean] of char;
begin
  k[false]:=b_s[5];
  k[true]:=b_d[5];
  with wbox^ do
    case b_typ of
      input_box:
      begin
        if b_cur_prn+b_len-3<length(b_pstr^) then
            begin
              if not(b_right_arrow) then
                  begin
                    print_xy(b_col+b_len-1,b_lin+1,BX_RIGHT_ARROW,0);
                    b_right_arrow:=true;
                  end;
            end
          else
            if b_right_arrow then
                begin
                  print_xy(b_col+b_len-1,b_lin+1,
                           k[wbox=last_box_man^.cur_box],0);
                  b_right_arrow:=false;
                end;
        if b_cur_prn>1 then
            begin
              if not(b_left_arrow) then
                  begin
                    print_xy(b_col,b_lin+1,BX_LEFT_ARROW,0);
                    b_left_arrow:=true;
                  end;
            end
          else
            if b_left_arrow then
                begin
                  print_xy(b_col,b_lin+1,k[wbox=last_box_man^.cur_box],0);
                  b_left_arrow:=false;
                end;
      end;
      select_box:
      begin
        if not(b_is_drop) or b_stat then
            begin
              if b_itab>1 then
                  begin
                    if not(b_up_arrow) then
                        begin
                          print_xy(b_col+b_len-1,b_lin+1,BX_UP_ARROW,0);
                          b_up_arrow:=true;
                        end;
                  end
                else
                  if b_up_arrow then
                      begin
                        print_xy(b_col+b_len-1,b_lin+1,
                                 k[wbox=last_box_man^.cur_box],0);
                        b_up_arrow:=false;
                      end;
              if b_itab+b_hei-2<=b_imax then
                  begin
                    if not(b_down_arrow) then
                        begin
                          print_xy(b_col+b_len-1,b_lin+b_hei-2,
                                   BX_DOWN_ARROW,0);
                          b_down_arrow:=true;
                        end;
                  end
                else
                  if b_down_arrow then
                      begin
                        print_xy(b_col+b_len-1,b_lin+b_hei-2,
                                 k[wbox=last_box_man^.cur_box],0);
                        b_down_arrow:=false;
                      end;
            end;
      end;
  end;
end;

procedure x_new_cursor_box(wbox:p_input_box;wcol:byte);
var
  h,h1:shortint;
begin
  with wbox^ do
  begin
    h1:=0;
    if wcol>0 then
        b_cur_char:=wcol;
    if (b_typ=select_box) then
        if not(b_is_drop) or b_stat then
            h:=b_iofs
          else
            begin
              h:=-1;
              h1:=1;
            end
      else
        h:=1;
    gotoxy(b_col-h1+b_cur_char-b_cur_prn+1,b_lin+h);
  end;
end;

procedure new_cursor_box(wbox:p_input_box;wcol:byte);
begin
  mouse_cursor(wbox);
  x_new_cursor_box(wbox,wcol);
end;

procedure x_print_in_box(wbox:p_input_box;whilite:boolean);
begin
  with wbox^ do
  begin
    if b_typ=select_box then
        begin
          if b_is_drop then
              begin
                if not(b_stat) and whilite then
                    reverse_attr;
                print_xy(b_col,b_lin-1,'',b_len-2);
                gotoxy(b_col,b_lin-1);
                b_in_print(b_prn_context^,b_itab+b_iofs-1,false);
                if not(b_stat) and whilite then
                    reverse_attr;
              end;
          if not(b_is_drop) or b_stat then
              begin
                if b_itab+b_iofs-1<=b_imax then
                    begin
                      print_xy(b_col+1,b_lin+b_iofs,'',b_len-2);
                      gotoxy(b_col+1,b_lin+b_iofs);
                      b_in_print(b_prn_context^,b_itab+b_iofs-1,whilite);
                    end;
              end;
        end
      else
        begin
          if whilite then
              reverse_attr;
          print_xy(b_col+1,b_lin+1,
                   copy(b_pstr^,b_cur_prn,length(b_pstr^)-b_cur_prn+1),
                   b_len-2);
          if whilite then
              reverse_attr;
        end;
    x_new_cursor_box(wbox,0);
  end;
end;

procedure print_in_box(wbox:p_input_box);
begin
  mouse_cursor(wbox);
  x_print_in_box(wbox,false);
end;

procedure draw_select_box(wbox:p_input_box);
var
  i:byte;
begin
  with wbox^ do
  begin
    if not(b_is_drop) or b_stat then
        begin
          for i:=0 to b_hei-3 do
            if b_itab+i<=b_imax then
                begin
                  print_xy(b_col+1,b_lin+1+i,'',b_len-2);
                  gotoxy(b_col+1,b_lin+1+i);
                  b_in_print(b_prn_context^,b_itab+i,false);
                end
              else
                print_xy(b_col+1,b_lin+1+i,'',b_len-2);
          b_draw:=false;
        end;
  end;
end;

procedure deselect_drop_box(wbox:p_input_box);
begin
  wbox^.b_stat:=false;
  restore_box;
end;

procedure draw_input_box(wbox:p_input_box);
var
  f:boolean;
begin
  with wbox^ do
  begin
    f:=wbox=last_box_man^.cur_box;
    if b_typ=select_box then
        begin
          if b_is_drop and b_stat and not(f) then
              deselect_drop_box(wbox);
          if b_is_drop and not(b_stat) then
              begin
                draw_box(b_col-1,b_lin-2,b_col+b_len-2,b_lin,f,BX_DFT);
                print_xy(b_col+b_len-2,b_lin-1,BX_DOWN_ARROW,0);
              end
            else
              if b_draw_frame then
                  begin
                    if b_is_drop then
                        draw_box(b_col-1,b_lin-2,b_col+b_len-2,b_lin,
                                 BX_DFT,BX_DFT);
                    draw_box(b_col,b_lin,b_col+b_len-1,b_lin+b_hei-1,f,BX_DFT);
                    if b_is_drop then
                        begin
                          print_xy(b_col,b_lin,b_d[1],0);
                          print_xy(b_col+b_len-2,b_lin,'Ï',0);
                        end;
                    b_up_arrow:=false;
                    b_down_arrow:=false;
                  end
                else
                  b_draw_frame:=true;
        end
      else
        draw_box(b_col,b_lin,b_col+b_len-1,b_lin+2,f,BX_DFT);
    case b_typ of
      input_box:
      begin
        b_left_arrow:=false;
        b_right_arrow:=false;
        if not((b_cur_char>=b_cur_prn) and (b_cur_char<b_cur_prn+b_len-2)) then
            b_cur_prn:=b_cur_char-b_len+3;
      end;
      select_box:
      begin
        if b_draw then
            draw_select_box(wbox);
      end;
    end;
    mouse_cursor(wbox);
    x_print_in_box(wbox,f);
  end;
end;

procedure draw_all_box;
var
  wbox:p_input_box;
begin
  wbox:=last_box_man^.last_box;
  while wbox<>nil do
  begin
    draw_input_box(wbox);
    wbox:=wbox^.prev_box;
  end;
end;

procedure redraw_box(wbox:p_input_box);
begin
  if wbox=nil then
      wbox:=last_box_man^.cur_box;
  with wbox^ do
  begin
    if b_typ=select_box then
        b_draw:=true;
    draw_input_box(wbox);
  end;
  if wbox<>last_box_man^.cur_box then
      x_new_cursor_box(last_box_man^.cur_box,0);
end;

procedure goto_box(wbox:p_input_box);
var
  wsbox:p_input_box;
begin
  with last_box_man^ do
    if wbox<>cur_box then
        begin
          wsbox:=cur_box;
          cur_box:=wbox;
          draw_input_box(wsbox);
          draw_input_box(cur_box);
        end;
end;

procedure key_check_box;external;

procedure key_input_box;external;

procedure select_drop_box(wbox:p_input_box);external;

procedure key_select_box;external;
{$F+}
procedure box_key(var pdata;nmsg:word);external;

procedure box_mouse(var pdata;nmsg:word);external;
{$F-}
procedure box_run;
begin
  push_msg(MS_ESC,box_cancel,no_data);
  push_msg(MS_KEY,box_key,no_data);
  push_msg(MS_MOV,box_key,no_data);
  push_msg(MS_L1MOUS,box_mouse,no_data);
  push_msg(MS_L2MOUS,box_mouse,no_data);
  draw_all_box;
end;

function fstr(x:longint):string;
var
  s:string;
begin
  str(x,s);
  fstr:=s;
end;

const
  ssh:string[20]='message CR';
  skp:string[20]='**j''entre';
  smb:string[20]='**je sors';
  sav:string[20]='j''entre';
  sap:string[20]='je sors';
  srs:string[20]='rien du tout';

begin
  sh:=@ssh;kp:=@skp;mb:=@smb;av:=@sav;ap:=@sap;rs:=@srs;
  last_box_man:=nil;
end.
