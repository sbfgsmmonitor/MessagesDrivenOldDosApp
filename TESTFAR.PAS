uses crt;
var
  freadkey:function:char;
  ffreemem:procedure(var x:pointer;s:word);
  fwherex:function:byte;
  fwherey:function:byte;
  fgotoxy:procedure(x,y:byte);
  p:pointer;
begin
  freadkey:=readkey;
{  ffreemem:=freemem;}
{  p:=@freemem;} (* freemem : Not a procedure (like write,read,...) *)
  fwherex:=wherex;
  fwherey:=wherey;
  fgotoxy:=gotoxy;
end.