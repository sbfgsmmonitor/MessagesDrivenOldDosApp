{$M 32768,0,655360}

{$N+,E+}
program test_exp_db;
uses dbfil,dbexp;
var
  f_dbf:dbf_file;
  n_dbf:string;
  tab_exec:p_tab_exec;
  db_exp,s_c:string;
  typ_exp:char;
  i,c_rec:integer;

begin
  write('Nom de la base : ');
  readln(n_dbf);
  while open_dbf(f_dbf,n_dbf) do
  begin
    writeln('Liste des chps : ');
    for i:=1 to dbf_fields(f_dbf) do
      writeln('  ',get_field_name(f_dbf,i),'[',
              get_field_type(f_dbf,get_field_name(f_dbf,i)),']');
    write('Donner un type d''expression dbase : (CR=Fin) ');
    readln(db_exp);
    while (db_exp<>'') and (upcase(db_exp[1]) in ['C','N','L']) do
    begin
      typ_exp:=upcase(db_exp[1]);
      writeln('Entrer une expression du mˆme type : ');
      write('> ');
      readln(db_exp);
      tab_exec:=compil_exp(f_dbf,db_exp,typ_exp);
      if tab_exec<>nil then
          begin
            c_rec:=0;
            while c_rec<dbf_records(f_dbf) do
            begin
              if read_dbf(f_dbf,c_rec) then;  (* <== cette astuce est l‚gale *)
              writeln('Record numero ',c_rec,' :');
              for i:=1 to dbf_fields(f_dbf) do
                writeln('  ',get_field_name(f_dbf,i),'[',
                        get_field_type(f_dbf,get_field_name(f_dbf,i)),']="',
                        get_field_val(f_dbf,get_field_name(f_dbf,i)),'"');
              writeln('L''expression de type [',typ_exp,']:');
              writeln('> ',db_exp);
              writeln('Est ‚valu‚e pour cet enreg. … :');
              case typ_exp of
                'C':writeln(string_exp(f_dbf,tab_exec));
                'N':writeln(num_exp(f_dbf,tab_exec));
                'L':case log_exp(f_dbf,tab_exec) of
                      false:writeln('[FALSE]');
                      true :writeln('[TRUE]');
                    end;
              end;
              inc(c_rec);
              writeln('<CR>=Rec suivant, Autre quitter...');
              readln(s_c);
              if s_c<>'' then
                  c_rec:=dbf_records(f_dbf)+1;
            end;
          end;
      write('Donner un nouveau type d''expression dbase : (CR=Fin) ');
      readln(db_exp);
    end;
    write('Nom de la nouvelle base : ');
    readln(n_dbf);
  end;
end.
