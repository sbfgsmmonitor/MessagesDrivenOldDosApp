{$E+,N+}
var
  x,x1:extended;
begin
  x:=1.1;
  x1:=0;
  while true do
  begin
    write(x,'     ',x1);
    readln;
    x:=x*10.01;
    x1:=x1+1;
  end;
end.
