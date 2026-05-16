{$IFNDEF DEBUG}

{$A+,B-,D-,E-,F-,I-,L-,N-,O-,R-,S-,V-}
{$M 16384,0,655360}

{$ENDIF}

unit dbmouse;

Interface
uses dos;
const
  right_button=$02;
  left_button=$01;
  no_button=$ff;

var
  mouse_man:record
    mouse_found,text_mouse,mouse_on,mouse_off:boolean;
    double_click:boolean;
    click_delay:byte; (* en 10‚me de seconde : 0 pas de d‚lais *)
  end;

function get_double_click:byte;
function is_double_click:boolean;
procedure set_click_delay(new_delay:byte);
procedure text_mouse_on;
procedure text_mouse_off;
function get_new_pressed:byte;
procedure show_mouse;
procedure hide_mouse;
function get_new_mouse_line:word;
function get_new_mouse_column:word;
procedure put_new_mouse(c,l:word);

Implementation
{$F-}

procedure read_timer(var d:word;var t:longint);
var
  dos_reg:registers;
  tim2reg:record
    case byte of
      0:(wtim:longint);
      1:(lowd,hiwd:word);
  end;
begin
  with dos_reg,tim2reg do
  begin
    ax:=$0000;
    intr($1a,dos_reg);
    d:=al;
    hiwd:=cx;
    lowd:=dx;
    t:=wtim;
  end;
end;

procedure mous_cur_var(var left_but,right_but:boolean;
                       var cur_lin,cur_col:word);
var
  dos_reg:registers;
begin
  dos_reg.ax:=$03;
  intr($33,dos_reg);
  with dos_reg,mouse_man do
  begin
    left_but:=(left_button and bx=left_button);
    right_but:=(right_button and bx=right_button);
    cur_lin:=dx;
    cur_col:=cx;
    if text_mouse then
        begin
          cur_lin:=(cur_lin+8) div 8;
          cur_col:=(cur_col+8) div 8;
        end;
  end;
end;

function get_new_pressed:byte;
var
  fl,fc:boolean;
  l,c,l0,c0,x:word;
  t:longint;
begin
  mous_cur_var(fl,fc,l,c);
  if fl then
      get_new_pressed:=left_button
    else
      if fc then
          get_new_pressed:=right_button
        else
          get_new_pressed:=no_button;
end;

function get_double_click:byte;
var
  b1,b2:byte;
  x:word;
  t1,t2:longint;
begin
  mouse_man.double_click:=false;
  b1:=get_new_pressed;
  if (b1<>no_button) and (mouse_man.click_delay>0) then
      begin
        read_timer(x,t1);
        t2:=t1;
        inc(t2,mouse_man.click_delay);
        while (t1<=t2) and (get_new_pressed=b1) do
          read_timer(x,t1);
        t2:=t1;
        inc(t1,mouse_man.click_delay);
        while (t2<=t1) and not(mouse_man.double_click) do
        begin
          b2:=get_new_pressed;
          if b2<>b1 then
              read_timer(x,t2)
            else
              mouse_man.double_click:=true;
        end;
      end;
  get_double_click:=b1;
end;

procedure show_mouse;
var
  dos_reg:registers;
begin
  if mouse_man.mouse_found then
      begin
        dos_reg.ax:=$01;
        intr($33,dos_reg);
        mouse_man.mouse_on:=true;
        mouse_man.mouse_off:=false;
      end;
end;

procedure hide_mouse;
var
  dos_reg:registers;
begin
  if mouse_man.mouse_found then
      begin
        dos_reg.ax:=$02;
        intr($33,dos_reg);
        mouse_man.mouse_off:=true;
        mouse_man.mouse_on:=false;
      end;
end;

function get_new_mouse_line:word;
var
  fl,fc:boolean;
  l,c:word;
begin
  mous_cur_var(fl,fc,l,c);
  get_new_mouse_line:=l;
end;

function get_new_mouse_column:word;
var
  fl,fc:boolean;
  l,c:word;
begin
  mous_cur_var(fl,fc,l,c);
  get_new_mouse_column:=c;
end;

procedure text_mouse_on;
begin
  mouse_man.text_mouse:=true;
end;

procedure text_mouse_off;
begin
  mouse_man.text_mouse:=false;
end;

procedure put_new_mouse(c,l:word);
var
  dos_reg:registers;
begin
  with mouse_man,dos_reg do
  begin
    ax:=$04;
    if text_mouse then
        begin
          c:=(c-1)*8;
          l:=(l-1)*8;
        end;
    cx:=c;
    dx:=l;
  end;
  intr($33,dos_reg);
end;

procedure test_mouse_driver;
var
(********  Methode normale (Utilis‚e par TP6) ENTRE AUTRES *)
  dos_reg:registers;
  p:pointer;
  x,y:string[8];
begin
  dos_reg.ax:=$3533;
  msdos(dos_reg);
  p:=ptr(dos_reg.es,10);
  y:='MS$MOUSE';
  x:=y;
  move(p^,x[1],8);
  if (*x=y*) pos('MOUSE',x)>0 then  (* Ce test est beaucoup plus general *)
      mouse_man.mouse_found:=true
    else
      mouse_man.mouse_found:=false;
(********  Methode TISHER...!!! (bad)
  dos_reg:registers;
begin
  dos_reg.ax:=$0000;
  intr($33,dos_reg);
  if dos_reg.ax<>$0000 then
      mouse_man.mouse_found:=true
    else
      mouse_man.mouse_found:=false;
*)
end;

procedure test_mouse;
var
  dos_reg:registers;
begin
  test_mouse_driver;
end;

procedure init_mouse;
var
  x:word;
begin
  mouse_man.click_delay:=5;
  mouse_man.double_click:=false;
end;

procedure set_click_delay(new_delay:byte);
begin
  mouse_man.click_delay:=new_delay;
end;

function is_double_click:boolean;
begin
  is_double_click:=mouse_man.double_click;
end;

begin
  test_mouse;
  init_mouse;
  with mouse_man do
  begin
    text_mouse:=false;
  end;
end.
