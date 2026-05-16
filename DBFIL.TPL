{$IFNDEF DEBUG}

{$A+,B-,D-,E-,F-,I-,L-,N-,O-,R-,S-,V-}
{$M 16384,0,655360}

{$ENDIF}

unit dbfil;

Interface
uses dbdos;

type
  t_dbf_head=record
    h_id:array[1..4] of byte;
    h_nbrec:longint;
    h_pos:word;
    h_len:word;
  end;
  t_dbf_dd=record
    f_name:array[1..10] of char;
    fill1:byte;
    f_type:char;
    fill2:array[1..4] of byte;
    f_len:byte;
    f_dec:byte;
  end;
  t_dbf_buf=array[1..32] of byte;
  t_dbf_rec=record
    case byte of
      1:(d_head:t_dbf_head);
      2:(d_dat_desc:t_dbf_dd);
      3:(d_rec_buf:t_dbf_buf);
  end;
  t_dat_info=record
    d_name:string[10];
    d_type:char;
    d_len,d_dec:byte;
  end;
  p_dbf_dat=^t_dbf_dat;
  t_dbf_dat=record
    next_dat:p_dbf_dat;
    dat_info:array[1..16] of t_dat_info;
  end;
  t_mem_field=array[1..maxint] of char;
  p_dbf_info=^t_dbf_info;
  dbf_file=p_dbf_info;
  t_dbf_info=record
    db_file:word;
    db_nbrec:longint;
    db_pos,db_siz:word;
    db_nbdat:word;
    db_first_desc:p_dbf_dat;
    db_cur_rec:longint;
    db_buf_rec:^t_mem_field;
  end;

function file_is_dbf(fnam:string):boolean;
function open_dbf(var dbf_info:p_dbf_info;fnam:string):boolean;
procedure close_dbf(dbf_info:p_dbf_info);
function read_dbf(dbf_info:p_dbf_info;rec_num:longint):boolean;
function get_field_info(dbf_info:p_dbf_info;field_name:string;
                        var fld_typ:char;var fld_len,fld_dec:byte;
                        var fld_val:string):boolean;
function get_field_val(dbf_info:p_dbf_info;field_name:string):string;
function get_field_type(dbf_info:p_dbf_info;field_name:string):char;
function get_field_name(dbf_info:p_dbf_info;field_no:word):string;
function rec_is_deleted(dbf_info:p_dbf_info):boolean;
function dbf_fields(dbf_info:p_dbf_info):word;
function dbf_records(dbf_info:p_dbf_info):longint;

Implementation

function file_is_dbf(fnam:string):boolean;
var
  f1,x:word;
  r0,r1:t_dbf_rec;
  is_dbf:boolean;
  fsiz,fcomp,fpos:longint;
  lrec,i:word;
begin
  is_dbf:=false;
  f1:=dos_open(fnam,2);
  if dos_file_error=0 then
      begin
        fsiz:=dos_file_size(f1);
        if fsiz>32 then
            begin
              x:=dos_read(f1,r0,sizeof(r0));
              fpos:=32;
              if r0.d_head.h_nbrec*r0.d_head.h_len+r0.d_head.h_pos+1<=fsiz then
                  begin
                    is_dbf:=true;
                    lrec:=1;
                    while (fpos<fsiz) and is_dbf and
                          (fpos+31<r0.d_head.h_pos) do
                    begin
                      x:=dos_read(f1,r1,sizeof(r1));
                      inc(fpos,32);
                      with r1.d_dat_desc do
                        if f_len=$FF then
                            inc(lrec,$FF)
                          else
                            if f_name[1] in ['A'..'Z','_'] then
                                begin
                                  is_dbf:=false;
                                  i:=2;
                                  while (i<=10) and
                                        (f_name[i] in
                                         ['A'..'Z','0'..'9','_']) do
                                    inc(i);
                                  if (i<=10) and (f_name[i]=#0) then
                                    i:=11;
                                  if i>10 then
                                      begin
                                        inc(lrec,f_len);
                                        case f_type of
                                          'C':is_dbf:=(f_len>0) and (f_dec=0);
                                          'N':is_dbf:=(f_len>0) and
                                                      (f_len<=19) and
                                                      (f_dec<=15) and
                                                      ((f_dec=0) or
                                                       ((f_len>2) and
                                                        (f_dec<=f_len-2)));
                                          'D':is_dbf:=(f_len=8) and (f_dec=0);
                                          'L':is_dbf:=(f_len=1) and (f_dec=0);
                                          'M':is_dbf:=(f_len=10) and (f_dec=0);
                                        end;
                                      end;
                                end;
                    end;
                    if is_dbf then
                        if lrec<>r0.d_head.h_len then
                            is_dbf:=false
                          else
                            if (fpos>=fsiz) and (r0.d_head.h_nbrec>0) then
                                is_dbf:=false;
                  end;
              x:=dos_close(f1);
            end;
      end;
  {$i+}
  file_is_dbf:=is_dbf;
end;

function open_dbf(var dbf_info:p_dbf_info;fnam:string):boolean;
var
  is_open:boolean;
  wfil,x:word;
  r0:t_dbf_rec;
  w_dbf_dat:p_dbf_dat;
  i:word;
  l:byte;
  fpos:longint;
begin
  is_open:=false;
  if file_is_dbf(fnam) then
      begin
        is_open:=true;
        new(dbf_info);
        with dbf_info^ do
        begin
          wfil:=dos_open(fnam,2);
          x:=dos_read(wfil,r0,sizeof(r0));
          with r0.d_head do
          begin
            db_nbrec:=h_nbrec;
            db_pos:=h_pos;
            db_siz:=h_len;
          end;
          db_nbdat:=0;
          new(db_first_desc);
          w_dbf_dat:=db_first_desc;
          w_dbf_dat^.next_dat:=nil;
          i:=0;
          fpos:=32;
          while fpos+31<db_pos do
          begin
            x:=dos_read(wfil,r0,sizeof(r0));
            inc(fpos,32);
            if r0.d_dat_desc.f_len<>255 then
                begin
                  inc(i);
                  if i>16 then
                      begin
                        inc(db_nbdat,16);
                        new(w_dbf_dat^.next_dat);
                        w_dbf_dat:=w_dbf_dat^.next_dat;
                        w_dbf_dat^.next_dat:=nil;
                        i:=1;
                      end;
                  with w_dbf_dat^ do
                  begin
                    with dat_info[i],r0.d_dat_desc do
                    begin
                      l:=1;
                      d_name[0]:=#10;
                      while (l<=10) and (f_name[l]<>#0) do
                      begin
                        d_name[l]:=f_name[l];
                        inc(l);
                      end;
                      d_name[0]:=char(l-1);
                      d_type:=f_type;
                      d_len:=f_len;
                      d_dec:=f_dec;
                    end;
                  end;
                end;
          end;
          inc(db_nbdat,i);
          db_cur_rec:=-1;     (* 0=1er record *)
          getmem(db_buf_rec,db_siz);
          db_file:=wfil;
        end;
      end;
  open_dbf:=is_open;
end;

procedure close_dbf(dbf_info:p_dbf_info);
var
  w_dbf_dat,w_next:p_dbf_dat;
  x:word;
begin
  with dbf_info^ do
  begin
    x:=dos_close(db_file);
    w_dbf_dat:=db_first_desc;
    while w_dbf_dat<>nil do
    begin
      w_next:=w_dbf_dat^.next_dat;
      dispose(w_dbf_dat);
      w_dbf_dat:=w_next;
    end;
    freemem(db_buf_rec,db_siz);
  end;
  dispose(dbf_info);
end;

function read_dbf(dbf_info:p_dbf_info;rec_num:longint):boolean;
var
  wpos:longint;
  is_read:boolean;
begin
  is_read:=true;
  with dbf_info^ do
    if rec_num<>db_cur_rec then
        if (rec_num<0) or (rec_num>=db_nbrec) then
            is_read:=false
          else
            begin
              wpos:=db_pos+rec_num*db_siz;
              dos_move_read(db_file,0,wpos,db_buf_rec^,db_siz);
            end;
  read_dbf:=is_read;
end;

function get_field_info(dbf_info:p_dbf_info;field_name:string;
                        var fld_typ:char;var fld_len,fld_dec:byte;
                        var fld_val:string):boolean;
var
  w_dbf_dat:p_dbf_dat;
  i,wofs:word;
  wpos:word;
  is_field:boolean;
begin
  is_field:=false;
  with dbf_info^ do
  begin
    w_dbf_dat:=db_first_desc;
    wpos:=2;  (*  <==============  Car 1er Chp DELETED cach‚ *)
    i:=1;
    wofs:=1;
    while (i<=db_nbdat) and (field_name<>w_dbf_dat^.dat_info[wofs].d_name) do
    begin
      wpos:=wpos+w_dbf_dat^.dat_info[wofs].d_len;
      inc(i);
      inc(wofs);
      if wofs>16 then
          begin
            w_dbf_dat:=w_dbf_dat^.next_dat;
            wofs:=1;
          end;
    end;
    if i<=db_nbdat then
        begin
          is_field:=true;
          with w_dbf_dat^.dat_info[wofs] do
          begin
            fld_typ:=d_type;
            fld_len:=d_len;
            fld_dec:=d_dec;
          end;
          if fld_typ='M' then
              fld_val:='MEMO'
            else
              begin
                fld_val[0]:=char(fld_len);
                i:=wpos;
                wofs:=1;
                inc(wpos,fld_len);
                while i<wpos do
                begin
                  fld_val[wofs]:=db_buf_rec^[i];
                  inc(i);
                  inc(wofs);
                end;
              end;
        end;
  end;
  get_field_info:=is_field;
end;

function get_field_val(dbf_info:p_dbf_info;field_name:string):string;
var
  fld_typ:char;
  fld_len,fld_dec:byte;
  fld_val:string;
begin
  if get_field_info(dbf_info,field_name,fld_typ,fld_len,fld_dec,fld_val) then
      get_field_val:=fld_val
    else
      get_field_val:='';
end;

function get_field_type(dbf_info:p_dbf_info;field_name:string):char;
var
  fld_typ:char;
  fld_len,fld_dec:byte;
  fld_val:string;
begin
  if get_field_info(dbf_info,field_name,fld_typ,fld_len,fld_dec,fld_val) then
      get_field_type:=fld_typ
    else
      get_field_type:='?';
end;

function get_field_name(dbf_info:p_dbf_info;field_no:word):string;
var
  w_dbf_dat:p_dbf_dat;
  i,wofs,wdat:word;
begin
  with dbf_info^ do
  begin
    if (field_no=0) or (field_no>db_nbdat) then
        get_field_name:=''
      else
        begin
          wdat:=(field_no-1) div 16;
          wofs:=(field_no-1) mod 16+1;
          w_dbf_dat:=db_first_desc;
          for i:=1 to wdat do
            w_dbf_dat:=w_dbf_dat^.next_dat;
          get_field_name:=w_dbf_dat^.dat_info[wofs].d_name;
        end;
  end;
end;

function rec_is_deleted(dbf_info:p_dbf_info):boolean;
begin
  rec_is_deleted:=dbf_info^.db_buf_rec^[1]='*';
end;

function dbf_fields(dbf_info:p_dbf_info):word;
begin
  dbf_fields:=dbf_info^.db_nbdat;
end;

function dbf_records(dbf_info:p_dbf_info):longint;
begin
  dbf_records:=dbf_info^.db_nbrec;
end;

end.

