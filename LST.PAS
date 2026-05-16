uses printer;
begin
  writeln(lst,#$1B#18);
  writeln(lst,'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA');
  close(lst);
end.
