{$IFNDEF DEBUG}

{$A+,B-,D-,E-,F-,I-,L-,N-,O-,R-,S-,V-}
{$M 16384,0,655360}

{$ENDIF}

{$N+,E+} (* Imp‚ratif pour simuler r‚el dBase... *)
unit dbexp;

Interface
uses dbfil;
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
  unite_synt=(cident,cnbr,cfonc,cchaine,cvirg,cparouv,cparfer,cplus,cmoins,
              cegal,cdiff,csup,cinf,csupeg,cinfeg,cpuiss,cin,cmul,cdiv,
              cor,cand,cnot,ctrue,cfalse,ceof);
  set_of_us=set of unite_synt;
  all_typ_oper=(binaire,unaire);
  typ_exec=record
    typ:unite_synt;
    case unite_synt of
      cident:(nb_field:word);
      cnbr:(nb_val:extended);
      cfonc:(nb_fonc:word;typ_spe:char);
      cchaine:(ptr_str:^string);
      ctrue,cfalse:(b_val:boolean);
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
   <element>    ::= '.T.' | '.F.' | 'ident' | 'nombre' | 'chaine' |
                    'function' '(' <paramfonc> ')'
   <paramfonc>  ::= & | <expression> <suitfonc>
   <suitfonc>   ::= & | ',' <expression> <suitfonc>
*)

var
  err_msg:string;
  err_pos:byte;

function upcase_str(s:string):string;
function compil_exp(f_dbf:dbf_file;str_exp:string;typ_exp:char):p_tab_exec;
function string_exp(f_dbf:dbf_file;tab_exec:p_tab_exec):string;
function num_exp(f_dbf:dbf_file;tab_exec:p_tab_exec):extended;
function log_exp(f_dbf:dbf_file;tab_exec:p_tab_exec):boolean;
procedure free_exp(tab_exec:p_tab_exec);

Implementation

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
  tab_log:array[cor..cfalse] of string[3]=('OR','AND','NOT','T','F');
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
    case i of
      1:err_msg:='Nombre non valide';
      2:err_msg:='Chaine invalide';
      3:err_msg:='Op‚rateur logique invalide';
      4:err_msg:='Caract‚re inattendu';
      5:err_msg:='Expression attendue apr‚s ","';
      7:err_msg:='"(" apr‚s nom fonction';
      8:err_msg:='")" attendu';
      9:err_msg:='Expression attendue';
      else
        err_msg:='Expression non valide';
    end;
    err_pos:=this_us;
    exp_ptr:=length(str_exp)+1;
    s:=str_exp;
    i:=this_us;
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
      num_us:=num_us*10+ord(cur_ch)-ord('0');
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
      num_us:=num_us+(ord(cur_ch)-ord('0'))/vir10;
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
                    while (i_us<=cfalse) and (tab_log[i_us]<>val_us) do
                      inc(i_us);
                    if i_us<=cfalse then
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
      '(':begin
            lect;
            cur_us:=cparouv;
          end;
      ')':begin
            lect;
            cur_us:=cparfer;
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
       ^z:cur_us:=ceof;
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

(*   <element>    ::= '.T.' | '.F.' | 'ident' | 'nombre' | 'chaine' |
                      'function' '(' <paramfonc> ')'                       *)
  procedure element;
  var
    s_fonc:word;
    sav_typ:string;
    t_fonc:char;
  begin
    check_e:=false;
    if cur_us in [ctrue,cfalse,cident,cnbr,cchaine] then
        begin
          inc(i_exec);
          with tab_exec^[i_exec] do
          begin
            typ:=cur_us;
            case cur_us of
              ctrue,cfalse:stack_typ[i_typ]:='L';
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
                     '\IIF\')=0 then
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
              if (stack_typ[i_typ-2]<>'D') then
                  s_e:= (stack_typ[i_typ-2]<>stack_typ[i_typ-1])
                else
                  if stack_oper[i_oper-1]=cplus then
                      s_e:=stack_typ[i_typ-1]<>'N'
                    else
                      s_e:=(stack_typ[i_typ-1]<>'N') and
                           (stack_typ[i_typ-1]<>'D');
          if s_e then
              synt_err(13,[]);
          if not(stack_typ[i_typ-2]+stack_typ[i_typ-1]='DD') then
              exec_oper(stack_typ[i_typ-2]+stack_typ[i_typ-1]+
                        stack_typ[i_typ-2])
            else
              exec_oper('DDN');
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
    this_us:=1;
    cur_ch:=' ';
    lexico;
    expression;
    if (err_count=0) and (stack_typ[i_typ-1]<>typ_exp) then
        synt_err(10,[]);
    if (err_count=0) and (cur_us<>ceof) then
        synt_err(4,[]);
    inc(i_exec);
    tab_exec^[i_exec].typ:=ceof;
    if err_count>0 then
        begin
          free_exp(tab_exec);
          tab_exec:=nil;
        end;
    compil_exp:=tab_exec;
  end;

begin
  if pos(typ_exp,'CNL')=0 then
      compil_exp:=nil
    else
      init_compil;
end;

function eval_exp(f_dbf:dbf_file;tab_exec:p_tab_exec;
                  var val_exp:t_val_exp;v_typ:char):boolean;
const
  tab_month:array[1..12] of byte=(31,28,31,30,31,30,31,31,30,31,30,31);
type
  string8=string[8];
  t_stack=record
    case unite_synt of
      cnbr:(nb_val:extended);
      cchaine:(st_ptr:^string);
    (* Cas IDENT (ou calcul intermediaire) :::  *)
      ceof:(id_log:boolean);
      cand:(id_dat:string8);
  end;
var
  exec_err:word;
  stack_exp:array[0..511] of t_stack;
  i_exec,i_stack:word;
  v_exec:typ_exec;

  function pop_nbr:extended;
  begin
    dec(i_stack);
    pop_nbr:=stack_exp[i_stack].nb_val;
  end;

  function pop_dat:string8;
  begin
    dec(i_stack);
    pop_dat:=stack_exp[i_stack].id_dat;
  end;

  function pop_log:boolean;
  begin
    dec(i_stack);
    pop_log:=stack_exp[i_stack].id_log;
  end;

  function pop_str:string;
  begin
    dec(i_stack);
    pop_str:=stack_exp[i_stack].st_ptr^;
    dispose(stack_exp[i_stack].st_ptr);
  end;

  procedure push_nbr(x:extended);
  begin
    stack_exp[i_stack].nb_val:=x;
    inc(i_stack);
  end;

  procedure push_str(x:string);
  begin
    new(stack_exp[i_stack].st_ptr);
    stack_exp[i_stack].st_ptr^:=x;
    inc(i_stack);
  end;

  procedure push_dat(x:string8);
  begin
    stack_exp[i_stack].id_dat:=x;
    inc(i_stack);
  end;

  procedure push_log(x:boolean);
  begin
    stack_exp[i_stack].id_log:=x;
    inc(i_stack);
  end;

  procedure push_ident(n:word);
  var
    x:extended;
    i:integer;
  begin
    case get_field_type(f_dbf,get_field_name(f_dbf,n)) of
      'C':push_str(get_field_val(f_dbf,get_field_name(f_dbf,n)));
      'D':push_dat(get_field_val(f_dbf,get_field_name(f_dbf,n)));
      'L':push_log(pos(get_field_val(f_dbf,get_field_name(f_dbf,n)),'OYTV')>0);
      'N':begin
            val(get_field_val(f_dbf,get_field_name(f_dbf,n)),x,i);
            push_nbr(x);
          end;
    end;
  end;

  function febr_of_year(aaaa:word):byte;
  var
    f:boolean;
  begin
    f:=aaaa mod 4=0;
    if aaaa mod 100=0 then
        f:=(aaaa div 100) mod 4=0;
    if f then
        febr_of_year:=29
      else
        febr_of_year:=28;
  end;

  procedure op_moins_db;forward;
  procedure op_plus_db;
  var
    s1,s2:string;
    a1,a2:extended;
    d:string8;
    n:longint;
    i:integer;
    aaaa:word;
    mm,jj:byte;
  begin
    with v_exec do
      if typ_oper=binaire then
          case op1 of
            'C':begin
                  s2:=pop_str;
                  s1:=pop_str;
                  push_str(s1+s2);
                end;
            'N':begin
                  a2:=pop_nbr;
                  a1:=pop_nbr;
                  push_nbr(a1+a2);
                end;
            'D':begin
                  n:=round(pop_nbr);
                  if n<0 then
                      begin
                        push_nbr(-n);
                        op_moins_db;
                      end
                    else
                      begin
                        d:=pop_dat;
                        val(copy(d,1,4),aaaa,i);
                        val(copy(d,5,2),mm,i);
                        val(copy(d,7,2),jj,i);
                        tab_month[2]:=febr_of_year(aaaa);
                        while n>0 do
                        begin
                          if jj+n>tab_month[mm] then
                              begin
                                n:=n-(tab_month[mm]-jj+1);
                                jj:=1;
                                if mm=12 then
                                    begin
                                      inc(aaaa);
                                      tab_month[2]:=febr_of_year(aaaa);
                                      mm:=1;
                                    end
                                  else
                                    inc(mm);
                              end
                            else
                              begin
                                inc(jj,n);
                                n:=0;
                              end;
                        end;
                        str(jj,s1);
                        while length(s1)<2 do
                          s1:='0'+s1;
                        str(mm,s2);
                        while length(s2)<2 do
                          s2:='0'+s2;
                        str(aaaa,d);
                        while length(d)<4 do
                          d:='0'+d;
                        push_dat(d+s2+s1);
                      end;
                end;
          end;
  end;

  procedure op_moins_db;
  var
    s1,s2:string;
    a1,a2:extended;
    d1,d2:string8;
    df:boolean;
    n:longint;
    i:integer;
    aaaa,aaaa1:word;
    mm,jj,mm1,jj1:byte;
  begin
    with v_exec do
      if typ_oper=binaire then
          case op1 of
            'C':begin
                  s2:=pop_str;
                  s1:=pop_str;
                  while (s1<>'') and (s1[length(s1)]=' ') do
                    s1:=copy(s1,1,length(s1)-1);
                  push_str(s1+s2);
                end;
            'N':begin
                  a2:=pop_nbr;
                  a1:=pop_nbr;
                  push_nbr(a1-a2);
                end;
            'D':case op2 of
                  'N':begin
                        n:=round(pop_nbr);
                        if n<0 then
                            begin
                              push_nbr(-n);
                              op_plus_db;
                            end
                          else
                            begin
                              d1:=pop_dat;
                              val(copy(d1,1,4),aaaa,i);
                              val(copy(d1,5,2),mm,i);
                              val(copy(d1,7,2),jj,i);
                              tab_month[2]:=febr_of_year(aaaa);
                              while n>0 do
                              begin
                                if jj<=n then
                                    begin
                                      n:=n-jj;
                                      if mm=1 then
                                          begin
                                            dec(aaaa);
                                            tab_month[2]:=febr_of_year(aaaa);
                                            mm:=12;
                                          end
                                        else
                                          dec(mm);
                                      jj:=tab_month[mm];
                                    end
                                  else
                                    begin
                                      dec(jj,n);
                                      n:=0;
                                    end;
                              end;
                            end;
                        str(jj,s1);
                        while length(s1)<2 do
                          s1:='0'+s1;
                        str(mm,s2);
                        while length(s2)<2 do
                          s2:='0'+s2;
                        str(aaaa,d1);
                        while length(d1)<4 do
                          d1:='0'+d1;
                        push_dat(d1+s2+s1);
                      end;
                  'D':begin
                        d2:=pop_dat;
                        d1:=pop_dat;
                        if d2>d1 then
                            begin
                              df:=true;
                              s1:=d1;
                              d1:=d2;
                              d2:=s1;
                            end
                          else
                            df:=false;
                        val(copy(d1,1,4),aaaa1,i);
                        val(copy(d1,5,2),mm1,i);
                        val(copy(d1,7,2),jj1,i);
                        val(copy(d2,1,4),aaaa,i);
                        val(copy(d2,5,2),mm,i);
                        val(copy(d2,7,2),jj,i);
                        n:=0;
                        if jj>28 then
                            begin
                              i:=jj-28;
                              jj:=28;
                            end
                          else
                            i:=0; (* pour ‚viter reliquat ‚ventuel *)
                        while aaaa1>aaaa+1 do
                        begin
                          if febr_of_year(aaaa)=29 then
                              inc(n,366)
                            else
                              inc(n,365);
                          inc(aaaa);
                        end;
                        tab_month[2]:=febr_of_year(aaaa);
                        if aaaa1>aaaa then
                            begin
                              while mm<12 do
                              begin
                                inc(n,tab_month[mm]);
                                inc(mm);
                              end;
                              if jj<31 then
                                  begin
                                    inc(n,31-jj);
                                    jj:=31;
                                  end;
                              inc(n);
                              inc(aaaa);
                              mm:=1;
                              jj:=1;
                            end;
                        tab_month[2]:=febr_of_year(aaaa);
                        while mm1>mm+1 do
                        begin
                          inc(n,tab_month[mm]);
                          inc(mm);
                        end;
                        if mm1>mm then
                            begin
                              if jj<tab_month[mm] then
                                  inc(n,tab_month[mm]-jj);
                              inc(n);
                              jj:=1;
                              inc(mm);
                            end;
                        inc(n,jj1-jj);
                        dec(n,i);
                        if df then
                            n:=-n;
                        push_nbr(n);
                      end;
                end;
          end
        else
          push_nbr(-pop_nbr);
  end;

  procedure op_mul_db;
  var
    a1,a2:extended;
    f:boolean;
  begin
    a2:=pop_nbr;
    a1:=pop_nbr;
    if (a1<>0) and (a2<>0) then
        f:=ln(abs(a1))+ln(abs(a2))>ln(1.1E99)
      else
        f:=false;
    if f then
        begin
          inc(exec_err);
          push_nbr(0);
        end
      else
        push_nbr(a1*a2);
  end;

  procedure op_div_db;
  var
    a1,a2:extended;
    f:boolean;
  begin
    a2:=pop_nbr;
    a1:=pop_nbr;
    if a2=0 then
        f:=true
      else
        if a1<>0 then
            f:=ln(abs(a1))-ln(abs(a2))>ln(1.1E99)
          else
            f:=false;
    if f then
        begin
          inc(exec_err);
          push_nbr(0);
        end
      else
        push_nbr(a1/a2);
  end;

  procedure op_puiss_db;
  var
    a1,a2:extended;
    f:boolean;
  begin
    a2:=pop_nbr;
    a1:=pop_nbr;
    if a1=0 then
        push_nbr(0)
      else
        begin
          if a1<0 then
              f:=true
            else
              f:=a2*ln(a1)>ln(1.1E99);
          if f then
              begin
                inc(exec_err);
                push_nbr(0);
              end
            else
              push_nbr(exp(a2*ln(a1)));
        end;
  end;

  procedure op_egal_db;
  begin
    case v_exec.op1 of
      'D':push_log(pop_dat=pop_dat);
      'N':push_log(pop_nbr=pop_nbr);
      'C':push_log(pop_str=pop_str);
    end;
  end;

  procedure op_diff_db;
  begin
    case v_exec.op1 of
      'D':push_log(pop_dat<>pop_dat);
      'N':push_log(pop_nbr<>pop_nbr);
      'C':push_log(pop_str<>pop_str);
    end;
  end;

  procedure op_sup_db;
  begin
    case v_exec.op1 of
      'D':push_log(pop_dat<pop_dat);
      'N':push_log(pop_nbr<pop_nbr);
      'C':push_log(pop_str<pop_str);
    end;
  end;

  procedure op_inf_db;
  begin
    case v_exec.op1 of
      'D':push_log(pop_dat>pop_dat);
      'N':push_log(pop_nbr>pop_nbr);
      'C':push_log(pop_str>pop_str);
    end;
  end;

  procedure op_supeg_db;
  begin
    case v_exec.op1 of
      'D':push_log(pop_dat<=pop_dat);
      'N':push_log(pop_nbr<=pop_nbr);
      'C':push_log(pop_str<=pop_str);
    end;
  end;

  procedure op_infeg_db;
  begin
    case v_exec.op1 of
      'D':push_log(pop_dat>=pop_dat);
      'N':push_log(pop_nbr>=pop_nbr);
      'C':push_log(pop_str>=pop_str);
    end;
  end;

  procedure op_not_db;
  begin
    push_log(not(pop_log));
  end;

  procedure op_or_db;
  begin
    push_log(pop_log or pop_log);
  end;

  procedure op_and_db;
  begin
    push_log(pop_log and pop_log);
  end;

  procedure ABS_db;
  begin
    push_nbr(abs(pop_nbr));
  end;

  procedure ASC_db;
  var
    s:string;
  begin
    s:=pop_str;
    if s='' then
        push_nbr(0)
      else
        push_nbr(ord(s[1]));
  end;

  procedure AT_db;
  var
    s:string;
  begin
    s:=pop_str;
    push_nbr(pos(pop_str,s));
  end;

  function get_day_of_week(d:string8):byte;
  var
    s_exec:typ_exec;
    n:longint;
  begin
    (* Le 31/08/1993 etait bien un Mardi... *)
    if d='19930831' then
        get_day_of_week:=3
      else
        begin
          push_dat(d);
          push_dat('19930831');
          s_exec:=v_exec;
          v_exec.typ:=cmoins;
          v_exec.typ_oper:=binaire;
          v_exec.op1:='D';
          v_exec.op2:='D';
          v_exec.res:='N';
          op_moins_db;
          n:=round(pop_nbr);
          v_exec:=s_exec;
          get_day_of_week:=(3+(n mod 7)) mod 7 +1;
        end;
  end;

  procedure CDOW_db;
  const
    tab_day:array[1..7] of string[10]=(
            'Dimanche','Lundi','Mardi','Mercredi','Jeudi','Vendredi','Samedi');
  begin
    push_str(tab_day[get_day_of_week(pop_dat)]);
  end;

  procedure CHR_db;
  var
    a:extended;
  begin
    a:=pop_nbr;
    if (a<0) or (round(a)>255) then
        begin
          inc(exec_err);
          push_str(chr(0));
        end
      else
        push_str(chr(round(a)));
  end;

  procedure CMONTH_db;
  const
    lib_month:array[1..12] of string[15]=(
              'Janvier','Fevrier','Mars','Avril','Mai','Juin','Juillet',
              'Aout','Septembre','Octobre','Novembre','Decembre');
  var
    x:byte;
    i:integer;
  begin
    val(copy(pop_dat,5,2),x,i);
    push_str(lib_month[x]);
  end;

  procedure CTOD_db;
  var
    i,lj,lm:byte;
    s:string;
    a1:string[4];
    m1,j1:string[2];
    f:boolean;
  begin
    f:=false;
    s:=pop_str;
    i:=1;
    j1:='';
    while (i<=2) and (i<=length(s)) and (s[i] in ['0'..'9']) do
    begin
      j1:=j1+s[i];
      inc(i);
    end;
    if (i>length(s)) or (s[i]<>'/') then
        f:=true
      else
        begin
          lj:=i;
          inc(i);
          m1:='';
          while (i<=lj+2) and (i<=length(s)) and (s[i] in ['0'..'9']) do
          begin
            m1:=m1+s[i];
            inc(i);
          end;
          if (i>length(s)) or (s[i]<>'/') then
              f:=true
            else
              begin
                lm:=i;
                inc(i);
                a1:='';
                while (i<=lm+4) and (i<=length(s)) and (s[i] in ['0'..'9']) do
                begin
                  a1:=a1+s[i];
                  inc(i);
                end;
              end;
        end;
    if f then
        begin
          inc(exec_err);
          push_dat('        ');
        end
      else
        begin
          while length(a1)<2 do
            a1:='0'+a1;
          if length(a1)<>4 then
              a1:='19'+a1;
          while length(m1)<2 do
            m1:='0'+m1;
          while length(j1)<2 do
            j1:='0'+j1;
          push_dat(a1+m1+j1);
        end;
  end;

  procedure DAY_db;
  var
    x:byte;
    i:integer;
  begin
    val(copy(pop_dat,7,2),x,i);
    push_nbr(x);
  end;

  procedure DBF_db;
  begin
    push_str('XXXXXXXX.DBF');
  end;

  procedure DELETED_db;
  begin
    push_log(rec_is_deleted(f_dbf));
  end;

  procedure DOW_db;
  begin
    push_nbr(get_day_of_week(pop_dat));
  end;

  procedure DTOC_db;
  var
    d:string8;
  begin
    d:=pop_dat;
    push_str(copy(d,7,2)+'/'+copy(d,5,2)+'/'+copy(d,1,4));
  end;

  procedure EXP_db;
  var
    a:extended;
  begin
    a:=pop_nbr;
    if a>ln(1.1E99) then
        begin
          inc(exec_err);
          push_nbr(0);
        end
      else
        push_nbr(exp(a));
  end;

  procedure FIELD_db;
  begin
    push_str(get_field_name(f_dbf,round(pop_nbr)));
  end;

  procedure IIF_db;
  var
    d1,d2:string8;
    s1,s2:string;
    a1,a2:extended;
  begin
    case v_exec.typ_spe of
      'D':begin
            d2:=pop_dat;
            d1:=pop_dat;
            if pop_log then
                push_dat(d1)
              else
                push_dat(d2);
          end;
      'C':begin
            s2:=pop_str;
            s1:=pop_str;
            if pop_log then
                push_str(s1)
              else
                push_str(s2);
          end;
      'N':begin
            a2:=pop_nbr;
            a1:=pop_nbr;
            if pop_log then
                push_nbr(a1)
              else
                push_nbr(a2);
          end;
    end;
  end;

  procedure INT_db;
  begin
    push_nbr(int(pop_nbr));
  end;

  procedure LEFT_db;
  var
    s:string;
    l:byte;
  begin
    l:=round(pop_nbr);
    s:=pop_str;
    if l<=length(s) then
        s:=copy(s,1,l);
    push_str(s);
  end;

  procedure LEN_db;
  begin
    push_nbr(length(pop_str));
  end;

  procedure LOG_db;
  var
    a:extended;
  begin
    a:=pop_nbr;
    if a<=0 then
        begin
          inc(exec_err);
          push_nbr(0);
        end
      else
        push_nbr(ln(a));
  end;

  procedure LOWER_db;
  var
    s:string;
    i:byte;
  begin
    s:=pop_str;
    for i:=1 to length(s) do
      if s[i] in ['A'..'Z'] then
          s[i]:=chr(ord('a')+ord(s[i])-ord('A'));
    push_str(s);
  end;

  procedure LTRIM_db;
  var
    s:string;
  begin
    s:=pop_str;
    while (s<>'') and (s[1]=' ') do
      s:=copy(s,2,length(s)-1);
    push_str(s);
  end;

  procedure MAX_db;
  var
    a1,a2:extended;
  begin
    a2:=pop_nbr;
    a1:=pop_nbr;
    if a1>=a2 then
        push_nbr(a1)
      else
        push_nbr(a2);
  end;

  procedure MIN_db;
  var
    a1,a2:extended;
  begin
    a2:=pop_nbr;
    a1:=pop_nbr;
    if a1<=a2 then
        push_nbr(a1)
      else
        push_nbr(a2);
  end;

  procedure MOD_db;
  var
    a1,a2:extended;
  begin
    a2:=pop_nbr;
    a1:=pop_nbr;
    if round(a2)=0 then
        begin
          inc(exec_err);
          push_nbr(0);
        end
      else
        push_nbr(round(a1) mod round(a2));
  end;

  procedure MONTH_db;
  var
    x:byte;
    i:integer;
  begin
    val(copy(pop_dat,5,2),x,i);
    push_nbr(x);
  end;

  procedure RECCOUNT_db;
  begin
    push_nbr(dbf_records(f_dbf));
  end;

  procedure RECNO_db;
  begin
    push_nbr(f_dbf^.db_cur_rec);
  end;

  procedure REPLICATE_db;
  var
    x,i:word;
    s,s1:string;
  begin
    x:=round(pop_nbr);
    s:=pop_str;
    s1:='';
    for i:=1 to x do
      s1:=s1+s;
    push_str(s1);
  end;

  procedure RIGHT_db;
  var
    s:string;
    l:byte;
  begin
    l:=round(pop_nbr);
    s:=pop_str;
    if l<=length(s) then
        s:=copy(s,l,length(s)-l+1);
    push_str(s);
  end;

  procedure ROUND_db;
  var
    x:byte;
    y:extended;
  begin
    x:=round(pop_nbr);
    if x<=15 then
        begin
          y:=exp(x*ln(10));
          push_nbr(int(pop_nbr*y+0.5)/y);
        end;
  end;

  procedure SPACE_db;
  var
    x,i:byte;
    s:string;
  begin
    x:=round(pop_nbr);
    s:='';
    for i:=1 to x do
      s:=s+' ';
    push_str(s);
  end;

  procedure SQRT_db;
  var
    a:extended;
  begin
    a:=pop_nbr;
    if a<0 then
        begin
          inc(exec_err);
          push_nbr(0);
        end
      else
        push_nbr(sqrt(a));
  end;

  procedure STR_db;
  var
    n1,n2:byte;
    a:extended;
    s:string;
  begin
    n2:=round(pop_nbr);
    n1:=round(pop_nbr);
    a:=pop_nbr;
    if (n1>18) or (n1<2) or (n2>n1-2) then
        begin
          inc(exec_err);
          push_str('');
        end
      else
        begin
          str(a:n1:n2,s);
          push_str(s);
        end;
  end;

  procedure SUBSTR_db;
  var
    n1,n2:byte;
    s:string;
  begin
    n2:=round(pop_nbr);
    n1:=round(pop_nbr);
    s:=pop_str;
    if n1+n2-1>length(s) then
        push_str('')
      else
        push_str(copy(s,n1,n2));
  end;

  procedure TRANSFORM_db;
  var
    s1,s2:string;
    a:extended;
    d:string8;
    l:boolean;
  begin
    s2:=pop_str;
    case v_exec.typ_spe of
      'C':push_str(pop_str);
      'D':begin
            d:=pop_dat;
            push_str(copy(d,7,2)+'/'+copy(d,5,2)+'/'+copy(d,1,4));
          end;
      'N':begin
            a:=pop_nbr;
            str(a,s1);
            push_str(s1);
          end;
      'L':if pop_log then
              push_str('VRAI')
            else
              push_str('FAUX');
    end;
  end;

  procedure TRIM_db;
  var
    s:string;
  begin
    s:=pop_str;
    while (s<>'') and (s[length(s)]=' ') do
      s:=copy(s,1,length(s)-1);
    push_str(s);
  end;

  procedure TYPE_db;
  var
    s:string;
    i,j:byte;
    f:boolean;
  begin
    s:=pop_str;
    if s='' then
        push_str('C')
      else
        if (length(s)=1) and (pos(s,'TFVON')>0) then
            push_str('L')
          else
            begin
              i:=1;
              while (i<2) and (i<=length(s)) and (s[i] in ['0'..'9']) do
                inc(i);
              if i>length(s) then
                  push_str('N')
                else
                  if s[i]='/' then
                      begin
                        inc(i);
                        while (i<2) and (i<=length(s)) and
                              (s[i] in ['0'..'9']) do
                        inc(i);
                        if (i>length(s)) or (s[i]<>'/') then
                            push_str('C')
                          else
                            begin
                              inc(i);
                              while (i<4) and (i<=length(s)) and
                                    (s[i] in ['0'..'9']) do
                              inc(i);
                              if (i<=length(s)) then
                                  push_str('C')
                                else
                                  push_str('D');
                            end;
                      end
                    else
                      begin
                        f:=true;
                        if pos(s[i],'+-')>0 then
                            if i=1 then
                                inc(i)
                              else
                                f:=false;
                        if f then
                            begin
                              while (i<19) and (i<=length(s)) and
                                    (s[i] in ['0'..'9']) do
                                inc(i);
                              if i<=length(s) then
                                  begin
                                    f:=(i<19);
                                    if f then
                                        begin
                                          if s[i]='.' then
                                              begin
                                                inc(i);
                                                while (i<19) and
                                                      (i<=length(s)) and
                                                      (s[i] in ['0'..'9']) do
                                                  inc(i);
                                                f:=(i>2) and (i<19);
                                              end;
                                          if f and (i<=length(s)) then
                                              if pos(s[i],'eE')>0 then
                                                  begin
                                                    inc(i);
                                                    if pos(s[i],'+-')>0 then
                                                        inc(i);
                                                    j:=0;
                                                    while (i<19) and
                                                          (i<=length(s)) and
                                                        (s[i] in ['0'..'9']) do
                                                    begin
                                                      inc(i);
                                                      inc(j);
                                                    end;
                                                    f:=(j>0) and
                                                       (j<=2) and (i<19);
                                                  end;
                                        end;
                                  end;
                            end;
                        if not(f) or (i<=length(s)) then
                            push_str('C')
                          else
                            push_str('N');
                      end;
            end;
  end;

  procedure UPPER_db;
  var
    s:string;
    i:byte;
  begin
    s:=pop_str;
    for i:=1 to length(s) do
      if s[i] in ['a'..'z'] then
          s[i]:=chr(ord('A')+ord(s[i])-ord('a'));
    push_str(s);
  end;

  procedure VAL_db;
  var
    a:extended;
    i:integer;
  begin
    val(pop_str,a,i);
    if i>0 then
        push_nbr(0)
      else
        push_nbr(a);
  end;

  procedure YEAR_db;
  var
    x:word;
    i:integer;
  begin
    val(copy(pop_dat,1,4),x,i);
    push_nbr(x);
  end;

  procedure call_fnc;
  begin
    case tab_exec^[i_exec].nb_fonc of
      1:ABS_db;
      2:ASC_db;
      3:AT_db;
      4:CDOW_db;
      5:CHR_db;
      6:CMONTH_db;
      7:CTOD_db;
      8:DAY_db;
      9:DBF_db;
     10:DELETED_db;
     11:DOW_db;
     12:DTOC_db;
     13:EXP_db;
     14:FIELD_db;
     15:IIF_db;
     16:INT_db;
     17:LEFT_db;
     18:LEN_db;
     19:LOG_db;
     20:LOWER_db;
     21:LTRIM_db;
     22:MAX_db;
     23:MIN_db;
     24:MOD_db;
     25:MONTH_db;
     26:RECCOUNT_db;
     27:RECNO_db;
     28:REPLICATE_db;
     29:RIGHT_db;
     30:ROUND_db;
     31:SPACE_db;
     32:SQRT_db;
     33:STR_db;
     34:SUBSTR_db;
     35:TRANSFORM_db;
     36:TRIM_db;
     37:TYPE_db;
     38:UPPER_db;
     39:VAL_db;
     40:YEAR_db;
    end;
  end;

begin
  exec_err:=0;
  i_stack:=0;
  i_exec:=1;
  while tab_exec^[i_exec].typ<>ceof do
  begin
    v_exec:=tab_exec^[i_exec];
    case v_exec.typ of
      cplus:op_plus_db;
      cmoins:op_moins_db;
      cmul:op_mul_db;
      cdiv:op_div_db;
      cpuiss:op_puiss_db;
      cegal:op_egal_db;
      csup:op_sup_db;
      csupeg:op_supeg_db;
      cinfeg:op_infeg_db;
      cdiff:op_diff_db;
      cand:op_and_db;
      cor:op_or_db;
      cnot:op_not_db;
      cident:push_ident(v_exec.nb_field);
      cnbr:push_nbr(v_exec.nb_val);
      cchaine:push_str(v_exec.ptr_str^);
      cfonc:call_fnc;
      ctrue:push_log(true);
      cfalse:push_log(false);
    end;
    inc(i_exec);
  end;
  case v_typ of
    'C':val_exp.str_val:=pop_str;
    'N':val_exp.num_val:=pop_nbr;
    'L':val_exp.log_val:=pop_log;
  end;
end;

function string_exp(f_dbf:dbf_file;tab_exec:p_tab_exec):string;
var
  val_exp:t_val_exp;
begin
  if eval_exp(f_dbf,tab_exec,val_exp,'C') then
      string_exp:=val_exp.str_val
    else
      string_exp:='';
end;

function num_exp(f_dbf:dbf_file;tab_exec:p_tab_exec):extended;
var
  val_exp:t_val_exp;
begin
  if eval_exp(f_dbf,tab_exec,val_exp,'N') then
      num_exp:=val_exp.num_val
    else
      num_exp:=0;
end;

function log_exp(f_dbf:dbf_file;tab_exec:p_tab_exec):boolean;
var
  val_exp:t_val_exp;
begin
  if eval_exp(f_dbf,tab_exec,val_exp,'L') then
      log_exp:=val_exp.log_val
    else
      log_exp:=false;
end;

procedure free_exp(tab_exec:p_tab_exec);
var
  i_exec:integer;
begin
  i_exec:=1;
  while tab_exec^[i_exec].typ<>ceof do
  begin
    if tab_exec^[i_exec].typ=cchaine then
        dispose(tab_exec^[i_exec].ptr_str);
    inc(i_exec);
  end;
  dispose(tab_exec);
end;

end.

