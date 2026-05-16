{$M 1024,0,0}
var
  f:text;
begin
  assign(f,paramstr(1));
  rewrite(f);
  writeln(f,'OK');
  close(f);
end.