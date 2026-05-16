{$E+,N+}

function fstr(x:longint):string;
var
  s:string;
begin
  str(x,s);
  fstr:=s;
end;

function etoa(x:extended;l:byte):string;
var
  s:string;
  x10,x_sv10,xsgn:integer;
  ln10:extended;

  function x_adj(x:extended):extended;
  begin
    x:=x+5*exp(-18*ln10);
    if abs(x)<exp(-16*ln10) then
        x_adj:=0
      else
        x_adj:=x;
  end;

  procedure make_str;
  begin
    s:=s+chr(trunc(x_adj(x*10))+ord('0'));
    x:=x_adj(x_adj(x*10)-trunc(x_adj(x*10)));
    dec(x10);
  end;

begin
  if x=0 then
      s:='0'
    else
      begin
        ln10:=ln(10);
        xsgn:=0;
        if x>0 then
            s:=''
          else
            begin
              x:=-x;
              s:='-';
              xsgn:=1;
            end;
        x10:=round(ln(x)/ln10);
        while x_adj(x/exp(x10*ln10))<0.1 do
          dec(x10);
        while x_adj(x/exp(x10*ln10))>=1 do
          inc(x10);
        x:=x_adj(x/exp(x10*ln10));
        if x10>0 then
            begin
              if x10+xsgn<=l then
                  while (x10>0) do
                    make_str
                else
                  while length(s)+4<l do
                    make_str;
            end;
        if x<>0 then
            begin
              if s='' then
                  begin
                    if -x10+1+2+xsgn<=l then
                        begin
                          s:='0.';
                          x10:=-x10;
                          while length(s)+2<l do
                            make_str;
                          x10:=-x10;
                        end
                      else
                        begin
                          make_str;
                          s:=s+'.';
                          x10:=-x10;
                          while length(s)+4<l do
                            make_str;
                          x10:=-x10;
                        end;
                  end
                else
                  if length(s)+1+4<l then
                      begin
                        s:=s+'.';
                        x_sv10:=x10;
                        while length(s)+4<l do
                          make_str;
                        x10:=x_sv10;
                      end;
            end;
        if x10<>0 then
            begin
              if x10>0 then
                  s:=s+'E+'
                else
                  s:=s+'E';
              s:=s+fstr(x10);
            end;
      end;
  while length(s)<l do
    s:=' '+s;
  etoa:=s;
end;


var
  x:extended;
begin
  x:=0;
  while x<=1000 do
  begin
    write(x,' -> ',etoa(x,10));readln;
    x:=x+1;
  end;
  while true do
  begin
    x:=random(1000);
    x:=x*(x*10+97)/(x/10+17);
    write(x,' -> ',etoa(x,10));readln;
  end;
end.

