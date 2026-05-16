uses dos;

function bits(x:word;p,t:byte):word;
var
  i:word;
  j:byte;
begin
  if p>0 then
      x:=x shr p;
  i:=0;
  j:=0;
  while j<t do
  begin
    i:=i*2+1;
    inc(j);
  end;
  bits:=x and i;
end;

var
  wreg:registers;
begin
  intr($11,wreg);
  with wreg do
  begin
    write('Lecteur de disquette : ');
    if bits(ax,0,1)=1 then
        writeln('OUI')
      else
        writeln('NON');
    write('Coprocesseur arithm. : ');
    if bits(ax,1,1)=1 then
        writeln('OUI')
      else
        writeln('NON');
    write('Taille ROM           : ');
    case bits(ax,2,2) of
      3:write('64');
      2:write('48');
      1:write('32');
      0:write('16');
    end;
    writeln('Ko');
    write('Mode video initial   : ');
    case bits(ax,4,2) of
      0:writeln('?');
      1:writeln('co40');
      2:writeln('co80');
      3:writeln('Mono');
    end;
    writeln('Nombre de lecteurs   : ',bits(ax,6,2)+1);
    write('DMA present          : ');
    if bits(ax,8,1)=1 then
        writeln('OUI')
      else
        writeln('NON');
    writeln('Ports RS-232         : ',bits(ax,9,3));
    write('Adaptateur joystick  : ');
    if bits(ax,12,1)=1 then
        writeln('OUI')
      else
        writeln('NON');
    write('Modem interne        : ');
    if bits(ax,13,1)=1 then
        writeln('OUI')
      else
        writeln('NON');
    writeln('Imprimantes          : ',bits(ax,14,2));
  end;
end.
