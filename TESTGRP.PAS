uses graph;

const
  color_lib:array[0..15] of string[16]=(
            'Noir','Bleu','Vert','Cyan','Rouge','Magenta','Brun','Gris Clair',
            'Gris Fonc‚','Bleu Clair','Vert Clair','Cyan Clair','Rouge Clair',
            'Magenta Clair','Jaune','Blanc');

function fstr(x:longint):string;
var
  s:string;
begin
  str(x,s);
  fstr:=s;
end;

var
  x,y,xr:word;
  graph_drv,graph_mod:integer;
  wgresult:integer;
  pal:palettetype;

begin
  graph_drv:=0;
  initgraph(graph_drv,graph_mod,'');
(*  x:=0;
  setbkcolor(random(getmaxcolor+1));
  while x<getmaxx do
  begin
    setcolor(random(getmaxcolor+1));
    xr:=random(20)+20;
    if x+xr>getmaxx then
        xr:=getmaxx+1-x;
    y:=random(getmaxy)+1;
    bar3d(x,getmaxy,x+xr-1,y,10,true);
    inc(x,xr+10);
  end; *)
  getpalette(pal);
          for wgresult:=0 to 15 do
            with pal do
            begin
              setcolor(wgresult);
              for x:=wgresult*12 to wgresult*12+9 do
              begin
                moveto(50,x);
                lineto(100,x);
              end;
              if wgresult<size then
                  begin
                    setcolor(white);
                    outtextxy(100,wgresult*12,fstr(colors[wgresult])+
                                              ' ('+color_lib[colors[wgresult]]+
                                              ' ? '+color_lib[wgresult]+')');
                  end;
            end;

end.