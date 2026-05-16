var
  i:byte;
  l:string;

begin
  while not(eof(input)) do
  begin
    readln(l);
    for i:=1 to length(l) do
      if l[i]=#9 then
          write('        ')
        else
          write(l[i]);
    writeln;
  end;
end.
