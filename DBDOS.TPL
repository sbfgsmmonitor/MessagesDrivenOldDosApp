{$IFNDEF DEBUG}

{$A+,B-,D-,E-,F-,I-,L-,N-,O-,R-,S-,V-}
{$M 16384,0,655360}

{$ENDIF}

unit dbdos;

Interface
uses dos;

const
  dos_crea_err    =$0100;
  dos_open_err    =$0200;
  dos_move_err    =$0400;
  dos_size_err    =$0800;
  dos_read_err    =$1000;
  dos_writ_err    =$2000;
  dos_clos_err    =$4000;
  init_index_err  =$0080;
  open_index_err  =$8000;
  clos_index_err  =$0040;

var
  soft_error:boolean;
  index_error:word;

function dos_file_error:word;
function dos_create(file_name:string;create_mode:word):word;
procedure dos_kill(file_name:string);
function dos_open(file_name:string;open_mode:byte):word;
procedure set_dos_date(dos_handler:word;fdate:longint);
function get_dos_date(dos_handler:word):longint;
procedure set_dos_attr(file_name:string;fattr:word);
function get_dos_attr(file_name:string):word;
function dos_move(dos_handler:word;move_mode:byte;move_size:longint):longint;
function dos_file_size(dos_handler:word):longint;
function dos_read(dos_handler:word;var buff_address;buff_size:word):word;
function dos_write(dos_handler:word;var buff_address;buff_size:word):word;
function dos_close(dos_handler:word):word;
procedure dos_lock(dos_handler:word;lock_address:longint;lock_size:longint);
procedure dos_unlock(dos_handler:word;lock_address:longint;lock_size:longint);
procedure dos_move_read(dos_handler:word;move_mode:byte;move_size:longint;
                        var buff_address;buff_size:word);
procedure dos_move_write(dos_handler:word;move_mode:byte;move_size:longint;
                         var buff_address;buff_size:word);

procedure soft_error_on;
procedure soft_error_off;

Implementation

function dos_file_error:word;
begin
  dos_file_error:=index_error;
  index_error:=0;
end;

function dos_create(file_name:string;create_mode:word):word;
var
  dos_reg:registers;
begin
  dos_reg.cx:=create_mode;
  dos_reg.ax:=$3C00;
  file_name[length(file_name)+1]:=#0;
  dos_reg.dx:=ofs(file_name[1]);
  dos_reg.ds:=seg(file_name[1]);
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_crea_err;
        if not(soft_error) then
             halt(1);
      end
    else
      dos_create:=dos_reg.ax;
end;

procedure dos_kill(file_name:string);
var
  dos_reg:registers;
begin
  dos_reg.ax:=$4100;
  file_name[length(file_name)+1]:=#0;
  dos_reg.dx:=ofs(file_name[1]);
  dos_reg.ds:=seg(file_name[1]);
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_crea_err;
        if not(soft_error) then
             halt(1);
      end;
end;

function dos_open(file_name:string;open_mode:byte):word;
var
  dos_reg:registers;
begin
  dos_reg.ax:=$3d00+open_mode;
  file_name[length(file_name)+1]:=#0;
  dos_reg.dx:=ofs(file_name[1]);
  dos_reg.ds:=seg(file_name[1]);
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_open_err;
        if not(soft_error) then
             halt(1);
      end
    else
      dos_open:=dos_reg.ax;
end;

procedure set_dos_date(dos_handler:word;fdate:longint);
var
  dos_reg:registers;
  lng2adr:record
    case byte of
      0:(wlng:longint);
      1:(lowd,hiwd:word);
  end;
begin
  with dos_reg do
  begin
    ah:=$57;
    al:=$01;
    bx:=dos_handler;
    lng2adr.wlng:=fdate;
    cx:=lng2adr.lowd;
    dx:=lng2adr.hiwd;
    msdos(dos_reg);
    if dos_reg.flags and 1=1 then
        begin
          index_error:=ax;
          if not(soft_error) then
              halt(1);
        end;
  end;
end;

function get_dos_date(dos_handler:word):longint;
var
  dos_reg:registers;
  lng2adr:record
    case byte of
      0:(wlng:longint);
      1:(lowd,hiwd:word);
  end;
begin
  with dos_reg do
  begin
    ah:=$57;
    al:=$00;
    bx:=dos_handler;
    msdos(dos_reg);
    if dos_reg.flags and 1=1 then
        begin
          index_error:=ax;
          if not(soft_error) then
              halt(1);
        end
      else
        begin
          lng2adr.lowd:=cx;
          lng2adr.hiwd:=dx;
          get_dos_date:=lng2adr.wlng;
        end;
  end;
end;

procedure set_dos_attr(file_name:string;fattr:word);
var
  dos_reg:registers;
begin
  with dos_reg do
  begin
    ah:=$43;
    al:=$01;
    file_name[length(file_name)+1]:=#0;
    ds:=seg(file_name[1]);
    dx:=ofs(file_name[1]);
    cx:=fattr;
    msdos(dos_reg);
    if dos_reg.flags and 1=1 then
        begin
          index_error:=ax;
          if not(soft_error) then
              halt(1);
        end;
  end;
end;

function get_dos_attr(file_name:string):word;
var
  dos_reg:registers;
begin
  with dos_reg do
  begin
    ah:=$43;
    al:=$00;
    file_name[length(file_name)+1]:=#0;
    ds:=seg(file_name[1]);
    dx:=ofs(file_name[1]);
    msdos(dos_reg);
    if dos_reg.flags and 1=1 then
        begin
          index_error:=ax;
          if not(soft_error) then
              halt(1);
        end
      else
        get_dos_attr:=cx;
  end;
end;

function dos_move(dos_handler:word;move_mode:byte;move_size:longint):longint;
var
  dos_reg:registers;
  lng2adr:record
    case byte of
      0:(wlng:longint);
      1:(lowd,hiwd:word);
  end;
begin
  dos_reg.ax:=$4200+move_mode;
  dos_reg.bx:=dos_handler;
  lng2adr.wlng:=move_size;
  dos_reg.cx:=lng2adr.hiwd;
  dos_reg.dx:=lng2adr.lowd;
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_move_err;
        if not(soft_error) then
             halt(1);
      end
    else
      begin
        lng2adr.lowd:=dos_reg.ax;
        lng2adr.hiwd:=dos_reg.dx;
        dos_move:=lng2adr.wlng;
      end;
end;

function dos_file_size(dos_handler:word):longint;
var
  f1,f2:longint;
begin
  f1:=dos_move(dos_handler,1,0);
  f2:=dos_move(dos_handler,2,0);
  f1:=dos_move(dos_handler,0,f1);
  dos_file_size:=f2;
end;

function dos_read(dos_handler:word;var buff_address;buff_size:word)
                 :word;
var
  dos_reg:registers;
begin
  dos_reg.ax:=$3f00;
  dos_reg.bx:=dos_handler;
  dos_reg.cx:=buff_size;
  dos_reg.dx:=ofs(buff_address);
  dos_reg.ds:=seg(buff_address);
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_read_err;
        if not(soft_error) then
             halt(1);
      end
    else
      dos_read:=dos_reg.ax;
end;

function dos_write(dos_handler:word;var buff_address;buff_size:word)
                  :word;
var
  dos_reg:registers;
begin
  dos_reg.ax:=$4000;
  dos_reg.bx:=dos_handler;
  dos_reg.cx:=buff_size;
  dos_reg.dx:=ofs(buff_address);
  dos_reg.ds:=seg(buff_address);
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_writ_err;
        if not(soft_error) then
             halt(1);
      end
    else
      dos_write:=dos_reg.ax;
end;

function dos_close(dos_handler:word):word;
var
  dos_reg:registers;
begin
  dos_reg.ax:=$3e00;
  dos_reg.bx:=dos_handler;
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_clos_err;
        if not(soft_error) then
             halt(1);
      end
    else
      dos_close:=dos_handler;
end;

procedure dos_lock(dos_handler:word;lock_address:longint;lock_size:longint);
var
  dos_reg:registers;
  ptr2lng:record
    case byte of
      0:(wlng:longint);
      1:(lowd,hiwd:word);
  end;
begin
  dos_reg.ax:=$5c00;
  dos_reg.bx:=dos_handler;
  ptr2lng.wlng:=lock_address;
  dos_reg.dx:=ptr2lng.lowd;
  dos_reg.cx:=ptr2lng.hiwd;
  ptr2lng.wlng:=lock_size;
  dos_reg.di:=ptr2lng.lowd;
  dos_reg.si:=ptr2lng.hiwd;
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_writ_err;
        if not(soft_error) then
             halt(1);
      end;
end;

procedure dos_unlock(dos_handler:word;lock_address:longint;lock_size:longint);
var
  dos_reg:registers;
  ptr2lng:record
    case byte of
      0:(wlng:longint);
      1:(lowd,hiwd:word);
  end;
begin
  dos_reg.ax:=$5c01;
  dos_reg.bx:=dos_handler;
  ptr2lng.wlng:=lock_address;
  dos_reg.dx:=ptr2lng.lowd;
  dos_reg.cx:=ptr2lng.hiwd;
  ptr2lng.wlng:=lock_size;
  dos_reg.di:=ptr2lng.lowd;
  dos_reg.si:=ptr2lng.hiwd;
  msdos(dos_reg);
  if dos_reg.flags and 1=1 then
      begin
        index_error:=dos_writ_err;
        if not(soft_error) then
             halt(1);
      end;
end;

procedure dos_move_read(dos_handler:word;move_mode:byte;move_size:longint;
                        var buff_address;buff_size:word);
var
  x:longint;
begin
  x:=dos_move(dos_handler,move_mode,move_size);
  x:=dos_read(dos_handler,buff_address,buff_size);
end;

procedure dos_move_write(dos_handler:word;move_mode:byte;move_size:longint;
                         var buff_address;buff_size:word);
var
  x:longint;
begin
  x:=dos_move(dos_handler,move_mode,move_size);
  x:=dos_write(dos_handler,buff_address,buff_size);
end;

procedure soft_error_on;
begin
  soft_error:=true;
end;

procedure soft_error_off;
begin
  soft_error:=false;
end;

begin
  index_error:=0;
  soft_error_on;
end.