{$N+,E+}
program dbf_2_graph;
(* uses graph; *)

const
  nb_fonc=40;
  tab_fonc:array[1..nb_fonc] of string[20]=(
           'ABS\N:N','ASC\C:N','AT\CC:N','CDOW\D:C','CHR\N:C','CMONTH\D:C',
           'CTOD\C:D','DAY\D:N','DBF\:C','DELETED\:L','DOW\D:N','DTOC\D:C',
           'EXP\N:N','FIELD\N:C','IIF\L??:?','INT\N:N','LEFT\CN:C','LEN\C:N',
           'LOG\N:N','LOWER\C:C','LTRIM\C:C','MAX\NN:N','MIN\NN:N','MOD\NN:N',
           'MONTH\D:N','RECCOUNT\:N','RECNO\:N','REPLICATE\CN:C','RIGHT\CN:C',
           'ROUND\NN:N','SPACE\N:C','SQRT\N:N','STR\NNN:C','SUBSTR\CNN:C',
           'TRANSFORM\?C:C','TRIM\C:C','TYPE\C:C','UPPER\C:C','VAL\C:N',
           'YEAR\D:N');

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
    db_file:file of char;
    db_nbrec:longint;
    db_pos,db_siz:word;
    db_nbdat:word;
    db_first_desc:p_dbf_dat;
    db_cur_rec:longint;
    db_buf_rec:^t_mem_field;
  end;
  unite_synt=(cident,cnbr,cfonc,cchaine,cvirg,cparouv,cparfer,cplus,cmoins,
              cegal,cdiff,csup,cinf,csupeg,cinfeg,cpuiss,cin,cmul,cdiv,
              cor,cand,cnot,ceof);
  set_of_us=set of unite_synt;
  all_typ_oper=(binaire,unaire);
  typ_exec=record
    typ:unite_synt;
    case unite_synt of
      cident:(nb_field:word);
      cnbr:(nb_val:extended);
      cfonc:(nb_fonc:word;typ_spe:char);
      cchaine:(ptr_str:^string);
      cplus:(typ_oper:all_typ_oper;   (* 'cplus' ET "TOUT" les autres oper. *)
             res,op1,op2:char);
  end;
  t_tab_exec=array[1..512] of typ_exec;
  p_tab_exec=^t_tab_exec;
  t_val_exp=record
    case unite_synt of
      cchaine:(str_val:string);
      cnbr:(num_val:extended);
      ceof:(log_val:boolean);
  end;

function file_is_dbf(fnam:string):boolean;
var
  f1:file of char;
  f2:file of t_dbf_rec;
  r0,r1:t_dbf_rec;
  is_dbf:boolean;
  fsiz,fcomp,fpos:longint;
  lrec,i:word;
begin
  is_dbf:=false;
  {$i-}
  assign(f1,fnam);
  reset(f1);
  if ioresult=0 then
      begin
        fsiz:=filesize(f1);
        close(f1);
        if fsiz>0 then
            begin
              assign(f2,fnam);
              reset(f2);
              read(f2,r0);
              fpos:=32;
              if r0.d_head.h_nbrec*r0.d_head.h_len+r0.d_head.h_pos+1<=fsiz then
                  begin
                    is_dbf:=true;
                    lrec:=1;
                    while not(eof(f2)) and is_dbf and
                          (fpos+31<r0.d_head.h_pos) do
                    begin
                      read(f2,r1);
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
                            if eof(f2) and (r0.d_head.h_nbrec>0) then
                                is_dbf:=false;
                  end;
              close(f2);
            end;
      end;
  {$i+}
  file_is_dbf:=is_dbf;
end;

function open_dbf(var dbf_info:p_dbf_info;fnam:string):boolean;
var
  is_open:boolean;
  wfil:file of t_dbf_rec;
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
          assign(wfil,fnam);
          reset(wfil);
          read(wfil,r0);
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
            read(wfil,r0);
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
          close(wfil);
          assign(db_file,fnam);
          reset(db_file);
        end;
      end;
  open_dbf:=is_open;
end;

procedure close_dbf(dbf_info:p_dbf_info);
var
  w_dbf_dat,w_next:p_dbf_dat;
begin
  with dbf_info^ do
  begin
    close(db_file);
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
  i,wofs:word;
begin
  is_read:=true;
  with dbf_info^ do
    if rec_num<>db_cur_rec then
        if (rec_num<0) or (rec_num>=db_nbrec) then
            is_read:=false
          else
            begin
              wpos:=db_pos+rec_num*db_siz;
              seek(db_file,wpos);
              i:=0;
              while i<db_siz do
              begin
                inc(i);
                read(db_file,db_buf_rec^[i]);
              end;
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

procedure test_prog;
var
  bn:string;
  j,k:word;
  i:longint;
  f:dbf_file;
  xx:boolean;

  procedure write_head;
  var
    k:word;
  begin
    write('| ? |');
    for k:=1 to dbf_fields(f) do
      write(' ',get_field_name(f,k),'<',get_field_type(f,get_field_name(f,k)),
            '> |');
    writeln;
  end;

begin  (* test *)
  write('Fichier [.DBF] : ');
  readln(bn);
  if bn>'' then
      begin
        if pos('.',bn)=0 then
            bn:=bn+'.dbf';
        if open_dbf(f,bn) then
            begin
              writeln('Taille : ',dbf_records(f),' enr.');
              write_head;
              i:=0;
              j:=0;
              while i<dbf_records(f) do
              begin
                xx:=read_dbf(f,i);
                inc(i);
                inc(j);
                if j>15 then
                    begin
                      readln;
                      write_head;
                      j:=1;
                    end;
                if rec_is_deleted(f) then
                    write('|*|')
                  else
                    write('| |');
                for k:=1 to dbf_fields(f) do
                  write(get_field_val(f,get_field_name(f,k)),'|');
                writeln;
              end;
              close_dbf(f);
            end;
      end;
end;

(* Langage :

   <expression> ::= <explog>
   <expbase>    ::= <element> | '(' <expression> ')' | '.NOT.' <expbase>
   <explog>     ::= <exprel> <nextlog>
   <nextlog>    ::= & | <oplog> <exprel> <nextlog>
   <exprel>     ::= <expadd> <nextrel>
   <nextrel>    ::= & | <oprel> <expadd> <nextrel>
   <expadd>     ::= <signe> <expmul> <nextadd>
   <nextadd>    ::= & | <opadd> <expmul> <nextadd>
   <expmul>     ::= <exppuiss> <nextmul>
   <nextmul>    ::= & | <opmul> <exppuiss> <nextmul>
   <exppuiss>   ::= <expbase> <nextpuiss>
   <nextpuiss>  ::= & | <oppuiss> <exppuiss>
   <oplog>      ::= '.AND.' | '.OR.'
   <oprel>      ::= '<' | '>' | '=' | '<=' | '>=' | '<>' | '#' | '$'
   <opadd>      ::= '+' | '-'
   <signe>      ::= & | <opadd>
   <opmul>      ::= '*' | '/'
   <oppuiss>    ::= '**' | '^'
   <element>    ::= 'ident' | 'nombre' | 'chaine' |
                    'function' '(' <paramfonc> ')'
   <paramfonc>  ::= & | <expression> <suitfonc>
   <suitfonc>   ::= & | ',' <expression> <suitfonc>
*)

function upcase_str(s:string):string;
var
  i:byte;
begin
  for i:=1 to length(s) do
    if s[i] in ['a'..'z'] then
        s[i]:=chr(ord('A')+ord(s[i])-ord('a'));
  upcase_str:=s;
end;

function compil_exp(f_dbf:dbf_file;str_exp:string;typ_exp:char):p_tab_exec;
type
  string3=string[3];

const
  tab_log:array[cor..cnot] of string[3]=('OR','AND','NOT');
var
  check_ok,check_e:boolean;
  exp_ptr,this_us:byte;
  cur_us:unite_synt;
  val_us:string;
  num_us:extended;
  num_len:byte;
  i_ident,i_fonc:word;
  cur_ch:char;
  stack_typ:array[byte] of char;
  i_typ:byte;
  stack_oper:array[byte] of unite_synt;
  i_oper:byte;
  tab_exec:p_tab_exec;
  i_exec:word;
  cur_typ:string;
  err_count:word;

  procedure lect;
  begin
    inc(exp_ptr);
    if exp_ptr<=length(str_exp) then
        cur_ch:=str_exp[exp_ptr]
      else
        cur_ch:=^z;
  end;

  procedure exp_err(i:word);
  var
    j:word;
    s:string;
  begin
    inc(err_count);
    write('Erreur ',i,': ');
    case i of
      1:writeln('Nombre non valide');
      2:writeln('Chaine invalide');
      3:writeln('Op‚rateur logique invalide');
      4:writeln('Caract‚re inattendu');
      5:writeln('Expression attendue apr‚s ","');
      7:writeln('"(" apr‚s nom fonction');
      8:writeln('")" attendu');
      9:writeln('Expression attendue');
    end;
    s:=str_exp;
    i:=this_us;
    while (i>79) and (length(s)>79) do
    begin
      writeln(copy(s,1,79));
      s:=copy(s,80,length(s)-79);
      i:=i-79;
    end;
    for j:=1 to i-1 do write(' ');
    writeln('^');
    while (length(s)>79) do
    begin
      writeln(copy(s,1,79));
      s:=copy(s,80,length(s)-79);
    end;
    write('Taper <RETURN> pour continuer...');
    readln;
  end;

  procedure verif_mc;
  begin
    i_fonc:=1;
    while (i_fonc<=nb_fonc) and (val_us<>copy(tab_fonc[i_fonc],1,
                                              pos('\',tab_fonc[i_fonc])-1)) do
      inc(i_fonc);
    if i_fonc<=nb_fonc then
        cur_us:=cfonc
      else
        begin
          cur_us:=cident;
          i_ident:=1;
          while (i_ident<=dbf_fields(f_dbf)) and
                (val_us<>get_field_name(f_dbf,i_ident)) do
            inc(i_ident);
          if i_ident>dbf_fields(f_dbf) then
              i_ident:=0;
        end;
  end;

  procedure get_int;
  begin
    while (num_len<18) and (cur_ch in ['0'..'9']) do
    begin
      inc(num_len);
      num_us:=num_us*10+ord(cur_ch)-ord(0);
      lect;
    end;
    if cur_ch in ['0'..'9'] then
        exp_err(1);
  end;

  procedure get_man;
  var
    vir10:extended;
  begin
    vir10:=10;
    while (num_len<18) and (cur_ch in ['0'..'9']) do
    begin
      inc(num_len);
      num_us:=num_us+(ord(cur_ch)-ord(0))/vir10;
      vir10:=vir10*10;
      lect;
    end;
    if cur_ch in ['0'..'9'] then
        exp_err(1);
  end;

  procedure get_exp;
  var
    s:boolean;
    x:shortint;
  begin
    s:=false;
    if cur_ch in ['+','-'] then
        begin
          s:=cur_ch='-';
          inc(num_len);
          lect;
        end;
    if not(cur_ch in ['0'..'9']) then
        exp_err(1)
      else
        begin
          x:=0;
          while (num_len<18) and (x*10+ord(cur_ch)-ord('0')<=99) and
                (cur_ch in ['0'..'9']) do
          begin
            x:=x*10+ord(cur_ch)-ord('0');
            inc(num_len);
            lect;
          end;
          if s then
              x:=-x;
          if cur_ch in ['0'..'9'] then
              exp_err(1)
            else
              if (ln(num_us)+x*ln(10)>ln(1e99)) or
                 (ln(num_us)+x*ln(10)<ln(1e-99)) then
                  exp_err(1)
                else
                  if x<>0 then
                      num_us:=num_us*exp(x*ln(10));
        end;
  end;

  procedure  get_exp1;
  begin
    if cur_ch in ['E','e'] then
        begin
          inc(num_len);
          lect;
          get_exp;
        end;
    cur_us:=cnbr;
  end;

  procedure automat;
  var
    i_us:unite_synt;
  begin
    val_us:='';
    num_us:=0;
    num_len:=0;
    while cur_ch=' ' do lect;
    this_us:=exp_ptr;
    case upcase(cur_ch) of
      'A'..'Z':
      begin
        val_us:=val_us+upcase(cur_ch);
        lect;
        while (length(val_us)<10) and
              (upcase(cur_ch) in ['0'..'9','A'..'Z','_']) do
        begin
          val_us:=val_us+upcase(cur_ch);
          lect;
        end;
        while (upcase(cur_ch) in ['0'..'9','A'..'Z','_']) do
          lect;
        verif_mc;
      end;
      '.':
      begin
        lect;
        if cur_ch in ['0'..'9'] then
            begin
              inc(num_len);
              get_man;
              get_exp1;
            end
          else
            begin
              while (length(val_us)<3) and (cur_ch<>'.') and (cur_ch<>^z) do
              begin
                val_us:=val_us+upcase(cur_ch);
                lect;
              end;
              if cur_ch<>'.' then
                  exp_err(3)
                else
                  begin
                    lect;
                    i_us:=cor;
                    while (i_us<=cnot) and (tab_log[i_us]<>val_us) do
                      inc(i_us);
                    if i_us<=cnot then
                        cur_us:=i_us;
                  end;
            end;
      end;
      '0'..'9':
      begin
        get_int;
        if cur_ch='.' then
            begin
              inc(num_len);
              lect;
              if cur_ch in ['0'..'9'] then
                  get_man;
            end;
        get_exp1;
      end;
      '"':
      begin
        cur_us:=cchaine;
        lect;
        while (cur_ch<>'"') and (cur_ch<>^z) do
        begin
          val_us:=val_us+cur_ch;
          lect;
        end;
        if cur_ch<>'"' then
            exp_err(2)
          else
            lect;
      end;
      '<':
      begin
        lect;
        if cur_ch='>' then
            begin
              lect;
              cur_us:=cdiff;
            end
          else
            if cur_ch='=' then
                begin
                  lect;
                  cur_us:=cinfeg;
                end
              else
                cur_us:=cinf;
      end;
      '>':
      begin
        lect;
        if cur_ch='=' then
            begin
              lect;
              cur_us:=csupeg;
            end
          else
            cur_us:=csup;
      end;
      '=':begin
            lect;
            cur_us:=cegal;
          end;
      '$':begin
            lect;
            cur_us:=cin;
          end;
      '#':begin
            lect;
            cur_us:=cdiff;
          end;
      ',':begin
            lect;
            cur_us:=cvirg;
          end;
      '^':begin
            lect;
            cur_us:=cpuiss;
          end;
      '/':begin
            lect;
            cur_us:=cdiv;
          end;
      '+':begin
            lect;
            cur_us:=cplus;
          end;
      '-':begin
            lect;
            cur_us:=cmoins;
          end;
      '*':begin
            lect;
            if cur_ch='*' then
                begin
                  lect;
                  cur_us:=cpuiss;
                end
              else
                cur_us:=cmul;
          end;
      else
        begin
          exp_err(4);
          lect;
          automat;
        end;
    end;
  end;

  procedure lexico;
  begin
    automat;
  end;

  procedure op_lexico;
  begin
    stack_oper[i_oper]:=cur_us;
    inc(i_oper);
    lexico;
  end;

  procedure exec_oper(x:string3);
  begin
    dec(i_oper);
    inc(i_exec);
    with tab_exec^[i_exec] do
    begin
      res:=x[3];
      op1:=x[1];
      op2:=x[2];
      typ:=stack_oper[i_oper];
      typ_oper:=binaire;
    end;
    dec(i_typ);
    stack_typ[i_typ-1]:=x[3];
  end;

  procedure avance(s:set_of_us);
  begin
    while not(cur_us in s+[ceof]) do
      lexico;
  end;

  procedure synt_err(i:word;s:set_of_us);
  begin
    check_ok:=true;
    exp_err(i);
    if s<>[] then
        avance(s);
  end;

  procedure check_yes;
  begin
    check_e:=true;
    check_ok:=true;
  end;

  procedure fonc_check_param;
  begin
    if cur_typ<>'' then
        begin
          dec(i_typ);
          if stack_typ[i_typ]<>cur_typ[1] then
              synt_err(15,[]);
          cur_typ:=copy(cur_typ,2,length(cur_typ)-1);
        end
      else
        synt_err(16,[]);
  end;

(*   <suitfonc>   ::= & | ',' <expression> <suitfonc>                      *)
  procedure expression;forward;
  procedure suitfonc(s_fonc:word;var t_fonc:char);
  begin
    if cur_us=cvirg then
        begin
          if cur_typ='' then
              synt_err(18,[]);
          lexico;
          expression;
          if (pos('IIF\',tab_fonc[s_fonc])=1) and (length(cur_typ)=2) then
              if stack_typ[i_typ-1]<>'L' then
                  begin
                    t_fonc:=stack_typ[i_typ-1];
                    cur_typ:=t_fonc+t_fonc;
                  end;
          if not(check_ok) then
              synt_err(5,[cparfer])
            else
              fonc_check_param;
          suitfonc(s_fonc,t_fonc);
          check_e:=false;
        end
      else
        check_e:=true;
  end;

(*   <paramfonc>  ::= & | <expression> <suitfonc>                          *)
  procedure paramfonc(s_fonc:word;var t_fonc:char);
  begin
    expression;
    if check_ok then
        begin
          if pos('TRANSFORM\',tab_fonc[s_fonc])=1 then
              if stack_typ[i_typ-1]<>'L' then
                  begin
                    t_fonc:=stack_typ[i_typ-1];
                    cur_typ:=t_fonc+'C';
                  end;
          fonc_check_param;
          suitfonc(s_fonc,t_fonc);
          check_e:=false;
        end
      else
        check_yes;
    if cur_typ<>'' then
        synt_err(17,[]);
  end;

(*   <element>    ::= 'ident' | 'nombre' | 'chaine' |
                      'function' '(' <paramfonc> ')'                       *)
  procedure element;
  var
    s_fonc:word;
    sav_typ:string;
    t_fonc:char;
  begin
    check_e:=false;
    if cur_us in [cident,cnbr,cchaine] then
        begin
          inc(i_exec);
          with tab_exec^[i_exec] do
          begin
            typ:=cur_us;
            case cur_us of
              cident:begin
                       if i_ident=0 then
                           synt_err(14,[])
                         else
                           begin
                             nb_field:=i_ident;
                             stack_typ[i_typ]:=get_field_type(f_dbf,
                                               get_field_name(f_dbf,i_ident));
                           end;
                     end;
              cnbr:begin
                     nb_val:=num_us;
                     stack_typ[i_typ]:='N';
                   end;
              cchaine:begin
                        new(ptr_str);
                        ptr_str^:=val_us;
                        stack_typ[i_typ]:='C';
                      end;
            end;
            inc(i_typ);
          end;
          lexico;
        end
      else
        if cur_us=cfonc then
            begin
              s_fonc:=i_fonc;
              sav_typ:=cur_typ;
              cur_typ:=copy(tab_fonc[s_fonc],pos('\',tab_fonc[s_fonc])+1,
                            length(tab_fonc[s_fonc])-
                            pos('\',tab_fonc[s_fonc]));
              cur_typ:=copy(cur_typ,1,pos(':',cur_typ)-1);
              lexico;
              if cur_us=cparouv then
                  lexico
                else
                  synt_err(7,[cparfer]);
              paramfonc(s_fonc,t_fonc);
              if cur_us=cparfer then
                  lexico
                else
                  synt_err(8,[cparfer]);
              inc(i_exec);
              with tab_exec^[i_exec] do
              begin
                typ:=cfonc;
                nb_fonc:=s_fonc;
                typ_spe:=t_fonc;
              end;
              if pos('\'+copy(tab_fonc[s_fonc],1,pos('\',tab_fonc[s_fonc])),
                     '\IIF\TRANSFORM\')=0 then
                  t_fonc:=tab_fonc[s_fonc][pos(':',tab_fonc[s_fonc])+1];
              stack_typ[i_typ]:=t_fonc;
              inc(i_typ);
              check_e:=false;
              cur_typ:=sav_typ;
            end
          else
            check_ok:=false;
  end;

(*   <oppuiss>    ::= '**' | '^'                                           *)
  procedure oppuiss;
  begin
    check_e:=false;
    if cur_us=cpuiss then
        op_lexico
      else
        check_ok:=false;
  end;

(*   <opmul>      ::= '*' | '/'                                            *)
  procedure opmul;
  begin
    check_e:=false;
    if cur_us in [cmul,cdiv] then
        op_lexico
      else
        check_ok:=false;
  end;

(*   <signe>      ::= & | <opadd>                                          *)
  procedure opadd;forward;
  procedure signe;
  begin
    opadd;
    if not(check_ok) then
        check_yes;
  end;

(*   <opadd>      ::= '+' | '-'                                            *)
  procedure opadd;
  begin
    check_e:=false;
    if cur_us in [cplus,cmoins] then
        op_lexico
      else
        check_ok:=false;
  end;

(*   <oprel>      ::= '<' | '>' | '=' | '<=' | '>=' | '<>' | '#' | '$'     *)
  procedure oprel;
  begin
    check_e:=false;
    if cur_us in [cinf,csup,cegal,cinfeg,csupeg,cdiff,cin] then
        op_lexico
      else
        check_ok:=false;
  end;

(*   <oplog>      ::= '.AND.' | '.OR.'                                     *)
  procedure oplog;
  begin
    check_e:=false;
    if cur_us in [cand,cor] then
        op_lexico
      else
        check_ok:=false;
  end;

(*   <nextpuiss>  ::= & | <oppuiss> <exppuiss>                             *)
  procedure exppuiss;forward;
  procedure nextpuiss;
  begin
    oppuiss;
    if check_ok then
        begin
          exppuiss;
          if not(check_ok) then
              synt_err(9,[]);
          if (stack_typ[i_typ-1]<>'N') or
             (stack_typ[i_typ-2]<>stack_typ[i_typ-1]) then
              synt_err(13,[]);
          exec_oper('NNN');
          check_e:=false;
        end
      else
        check_yes;
  end;

(*   <exppuiss>   ::= <expbase> <nextpuiss>                                *)
  procedure expbase;forward;
  procedure exppuiss;
  begin
    expbase;
    if check_ok then
        nextpuiss;
    check_e:=false;
  end;

(*   <nextmul>    ::= & | <opmul> <exppuiss> <nextmul>                     *)
  procedure nextmul;
  begin
    opmul;
    if check_ok then
        begin
          exppuiss;
          if not(check_ok) then
              synt_err(9,[]);
          if (stack_typ[i_typ-1]<>'N') or
             (stack_typ[i_typ-2]<>stack_typ[i_typ-1]) then
              synt_err(13,[]);
          exec_oper('NNN');
          nextmul;
          check_e:=false;
        end
      else
        check_yes;
  end;

(*   <expmul>     ::= <exppuiss> <nextmul>                                 *)
  procedure expmul;
  begin
    exppuiss;
    if check_ok then
        nextmul;
    check_e:=false;
  end;

(*   <nextadd>    ::= & | <opadd> <expmul> <nextadd>                       *)
  procedure nextadd;
  var
    s_e:boolean;
  begin
    opadd;
    if check_ok then
        begin
          expmul;
          if not(check_ok) then
              synt_err(9,[cplus,cmoins]);
          s_e:=false;
          s_e:=(stack_typ[i_typ-1]='L');
          if not(s_e) then
              if (stack_typ[i_typ-2]<>'D') or
                 (stack_oper[i_oper-1]=cmoins) then
                  s_e:= (stack_typ[i_typ-2]<>stack_typ[i_typ-1])
                else
                  s_e:=stack_typ[i_typ-1]<>'N';
          if s_e then
              synt_err(13,[]);
          exec_oper(stack_typ[i_typ-2]+stack_typ[i_typ-1]+
                    stack_typ[i_typ-2]);
          nextadd;
          check_e:=false;
        end
      else
        check_yes;
  end;

(*   <expadd>     ::= <signe> <expmul> <nextadd>                           *)
  procedure expadd;
  var
    u_sgn:unite_synt;
  begin
    signe;
    if not(check_e) then
        begin
          dec(i_oper);
          u_sgn:=stack_oper[i_oper];
        end
      else
        u_sgn:=ceof;
    expmul;
    if u_sgn<>ceof then
        begin
          if (stack_typ[i_typ-1]<>'N') or not(check_ok) then
              synt_err(12,[]);
          inc(i_exec);
          with tab_exec^[i_exec] do
          begin
            typ:=u_sgn;
            typ_oper:=unaire;
            res:='N';
            op1:='N';
          end;
        end;
    if check_ok then
        nextadd;
    check_e:=false;
  end;

(*   <nextrel>    ::= & | <oprel> <expadd> <nextrel>                       *)
  procedure nextrel;
  begin
    oprel;
    if check_ok then
        begin
          expadd;
          if not(check_ok) then
              synt_err(9,[]);
          if (stack_typ[i_typ-1]='L') or
             (stack_typ[i_typ-2]<>stack_typ[i_typ-1]) then
              synt_err(13,[]);
          exec_oper(stack_typ[i_typ-2]+stack_typ[i_typ-1]+'L');
          nextrel;
          check_e:=false;
        end
      else
        check_yes;
  end;

(*   <exprel>     ::= <expadd> <nextrel>                                   *)
  procedure exprel;
  begin
    expadd;
    if check_ok then
        nextrel;
    check_e:=false;
  end;

(*   <nextlog>    ::= & | <oplog> <exprel> <nextlog>                       *)
  procedure nextlog;
  begin
    oplog;
    if check_ok then
        begin
          exprel;
          if not(check_ok) then
              synt_err(9,[]);
          if (stack_typ[i_typ-2]+stack_typ[i_typ-1]<>'LL') then
              synt_err(13,[]);
          exec_oper('LLL');
          nextlog;
          check_e:=false;
        end
      else
        check_yes;
  end;

(*   <explog>     ::= <exprel> <nextlog>                                   *)
  procedure explog;
  begin
    exprel;
    if check_ok then
        nextlog;
    check_e:=false;
  end;

(*   <expbase>    ::= <element> | '(' <expression> ')' | '.NOT.' <expbase> *)
  procedure expbase;
  begin
    element;
    if not(check_ok) then
        if cur_us=cparouv then
            begin
              lexico;
              expression;
              if not(check_ok) then
                  synt_err(9,[cparfer]);
              if cur_us=cparfer then
                  lexico
                else
                  synt_err(8,[cparfer]);
            end
          else
            if cur_us=cnot then
                begin
                  lexico;
                  expbase;
                  if not(check_ok) then
                      synt_err(9,[]);
                  if stack_typ[i_typ-1]<>'L' then
                      synt_err(11,[]);
                  inc(i_exec);
                  with tab_exec^[i_exec] do
                  begin
                    typ:=cnot;
                    typ_oper:=unaire;
                    res:='L';
                    op1:='L';
                  end;
                end;
    check_e:=false;
  end;

(*   <expression> ::= <explog>                                             *)
  procedure expression;
  begin
    explog;
    if not(check_ok) then
        synt_err(9,[]);
  end;

  procedure init_compil;
  var
    i_str:word;
  begin
    new(tab_exec);
    check_e:=false;
    check_ok:=true;
    err_count:=0;
    i_typ:=0;
    i_oper:=0;
    i_exec:=0;
    exp_ptr:=0;
    lexico;
    expression;
    if (err_count=0) and (stack_typ[i_typ-1]<>typ_exp) then
        synt_err(10,[]);
    if err_count>0 then
        begin
          i_str:=1;
          while i_str<=i_exec do
          begin
            with tab_exec^[i_str] do
              if typ=cchaine then
                  dispose(ptr_str);
            inc(i_str);
          end;
          dispose(tab_exec);
          tab_exec:=nil;
        end
      else
        begin
          inc(i_exec);
          tab_exec^[i_exec].typ:=ceof;
        end;
    compil_exp:=tab_exec;
  end;

begin
  if pos(typ_exp,'CNL')=0 then
      compil_exp:=nil
    else
      init_compil;
end;

funtion eval_exp(tab_exec:p_tab_exec;var val_exp:p_val_exp):boolean;
begin
end;

function string_exp(tab_exec:p_tab_exec):string;
var
  val_exp:t_val_exp;
begin
  if eval_exp(tab_exec,val_exp) then
      string_exp:=val_exp.str_val
    else
      string_exp:='';
end;

function num_exp(tab_exec:p_tab_exec):extended;
var
  val_exp:t_val_exp;
begin
  if eval_exp(tab_exec,val_exp) then
      num_exp:=val_exp.str_num
    else
      num_exp:=0;
end;

function log_exp(tab_exec:p_tab_exec):boolean;
var
  val_exp:t_val_exp;
begin
  if eval_exp(tab_exec,val_exp) then
      log_exp:=val_exp.log_val
    else
      log_exp:=false;
end;

begin
(*  test_prog; *)
end.

