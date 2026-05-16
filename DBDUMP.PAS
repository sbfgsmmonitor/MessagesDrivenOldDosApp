program dbf_2_graph;
uses dbfil;

procedure test_prog;
var
  bn:string;
  j,k:word;
  i:longint;
  f:p_dbf_info;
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

begin
  test_prog;
end.

