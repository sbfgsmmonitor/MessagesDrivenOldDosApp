{$M 16384,0,0}
uses crt,dbdos,dos;
var
  f:text;
  file_name,path_org,path_dest,path_sav:string;
  do_copy,fatal_exit:boolean;

function verif_path(var path_name:string):boolean;
var
  f:boolean;
begin
  {$I-}
  chdir(path_name);
  f:=ioresult=0;
  {$I+}
  if f then
      getdir(0,path_name);
  verif_path:=f;
end;

procedure ask_path(lib_msg:string;var path_name:string);
begin
  write(lib_msg);
  readln(path_name);
end;

procedure verif_org;forward;

procedure ask_org;
begin
  ask_path('Lecteur/Chemin Origine : ',path_org);
  verif_org;
end;

procedure verif_org;
begin
  while not(verif_path(path_org)) do
    ask_org;
end;

procedure verif_dest;forward;

procedure ask_dest;
begin
  ask_path('Lecteur/Chemin Destination : ',path_dest);
  verif_dest;
end;

procedure verif_dest;
begin
  while not(verif_path(path_dest)) and (path_dest=path_org) do
    ask_dest;
end;

procedure anim_percent(var n,s10,n10:longint;x,y:byte);
begin
  while n>=s10 do
  begin
    inc(n10);
    gotoxy(x,y);
    write(n10,'%');
    if n<=s10 then
        n:=0
      else
        dec(n,s10);
  end;
end;

function copy_file(file_org,file_dest:string):boolean;
var
  f_org,f_dest:word;
  f_buf:array[1..2048] of char;
  n,n10,s,s10,r:longint;
  x,y:byte;
  xx,r1:word;
begin
  {$I-}
  f_org:=dos_open(file_org,2);
  if dos_file_error<>0 then
      begin
        writeln;
        writeln('Impossible d''ouvrir "'+file_org+'"...');
        copy_file:=false;
      end
    else
      begin
        f_dest:=dos_create(file_dest,0);
        if dos_file_error<>0 then
            begin
              writeln;
              writeln('Impossible de cr‚er "'+file_dest+'"...');
              xx:=dos_close(f_org);
              copy_file:=false;
            end
          else
            begin
              s:=dos_file_size(f_org);
              s10:=s div 100;
              if s10=0 then
                  s10:=1;
              n:=0;
              n10:=0;
              r:=0;
              x:=wherex;
              y:=wherey;
              while r<s do
              begin
                r1:=dos_read(f_org,f_buf,2048);
                inc(r,r1);
                xx:=dos_write(f_dest,f_buf,r1);
                if xx<>r1 then
                    begin
                      r:=s+1;
                      writeln;
                      writeln('Plus de place sur disque : COPY ABORTED...');
                    end
                  else
                    begin
                      inc(n,r1);
                      if n>=s10 then
                          anim_percent(n,s10,n10,x,y);
                    end;
              end;
              if r=s then
                  begin
                    gotoxy(x,y);
                    writeln('OK...(',r,'Oct.)');
                  end;
              set_dos_date(f_dest,get_dos_date(f_org));
              set_dos_attr(file_dest,get_dos_attr(file_org));
              xx:=dos_close(f_org);
              xx:=dos_close(f_dest);
              copy_file:=r=s;
            end;
      end;
end;

function exist_file(file_name:string):boolean;
var
  f:file;
  do_exist:boolean;
  fattr:word;
begin
  {$I-}
  do_exist:=false;
  assign(f,file_name);
  reset(f);
  if ioresult=0 then
      begin
        getfattr(f,fattr);
        if fattr and (sysfile or volumeid or directory)=0 then
            do_exist:=true;
        close(f);
      end;
  exist_file:=do_exist;
  {$I+}
end;

function mem_cmp(var vz1,vz2;s:word):word;
type
  t_mem=array[0..65520] of byte;
var
  i:word;
  z1:t_mem absolute vz1;
  z2:t_mem absolute vz2;
begin
  i:=0;
  while (i<s) and (z1[i]=z2[i]) do inc(i);
  if i>s then
      mem_cmp:=0
    else
      mem_cmp:=i;
end;

function comp_file(file_org,file_dest:string):boolean;
var
  h_org,h_dest:word;
  t_org,t_dest:longint;
  rt_org,rt_dest:datetime;
  x,y:byte;
  r1:word;
  r,n,n10,s10:longint;
  is_same:boolean;
  b_org,b_dest:array[1..2048] of byte;
begin
  h_org:=dos_open(file_org,2);
  h_dest:=dos_open(file_dest,2);
  if get_dos_date(h_dest)<>get_dos_date(h_org) then
      comp_file:=false
    else
      begin
        t_org:=dos_file_size(h_org);
        if t_org<>dos_file_size(h_dest) then
            comp_file:=false
          else
            begin
              write('Comp "',file_org,'" To "',file_dest,'" ');
              x:=wherex;
              y:=wherey;
              is_same:=true;
              s10:=t_org div 100;
              if s10=0 then
                  s10:=1;
              n10:=0;
              n:=0;
              r1:=0;
              while is_same and (r<t_org) do
              begin
                r1:=dos_read(h_org,b_org,2048);
                r1:=dos_read(h_dest,b_dest,2048);
                inc(r,r1);
                inc(n,r1);
                if n>=s10 then
                    anim_percent(n,s10,n10,x,y);
                is_same:=mem_cmp(b_org,b_dest,r1)=0;
              end;
              if is_same then
                  writeln('Ok...')
                else
                  writeln('Diff.');
              comp_file:=is_same;
            end;
      end;
  h_org:=dos_close(h_org);
  h_dest:=dos_close(h_dest);
end;

begin
  getdir(0,path_sav);
  if paramcount=0 then
      begin
        ask_org;
        ask_dest;
      end
    else
      begin
        path_org:=paramstr(1);
        verif_org;
        if paramcount=1 then
            ask_dest
          else
            begin
              path_dest:=paramstr(2);
              verif_dest;
            end;
      end;
  {$I-}
  if path_dest[byte(path_dest[0])]='\' then
      dec(path_dest[0]);
  chdir(path_org);
  assign(f,'dblist.fil');
  reset(f);
  if ioresult<>0 then
      writeln('Impossible d''ouvrir "'+path_org+'\DBLIST.FIL"...')
    else
      begin
        fatal_exit:=false;
        while not(eof(f)) and not(fatal_exit) do
        begin
          readln(f,file_name);
          if file_name<>'' then
              begin
                do_copy:=true;
                if exist_file(path_dest+'\'+file_name) then
                    do_copy:=not(comp_file(path_org+'\'+file_name,
                                           path_dest+'\'+file_name));
                if do_copy then
                    begin
                      write('Cr‚e..."'+path_dest+'\'+file_name+'" ');
                      fatal_exit:=not(copy_file(path_org+'\'+file_name,
                                                path_dest+'\'+file_name));
                      if fatal_exit then
                          begin
                            fatal_exit:=false;
                            writeln('Fichier "'+path_dest+'\'+file_name+'" ',
                                    'non cr‚e...');
                          end;
                    end;
              end;
        end;
        close(f);
      end;
  chdir(path_sav);
end.