uses dbrun;
{$F+}
procedure kiki(var mdata;n:word);
begin
  writeln;
  write('j''arrive ici...');
  readln;
  pop_msg(1);
end;
{$F-}
begin
  init_main;
  push_msg(1,kiki,no_data);
  post_message(1);
  run_main;
end.
