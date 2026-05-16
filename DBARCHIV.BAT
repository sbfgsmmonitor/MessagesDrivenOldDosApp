@echo off
echo Introduire disquette de sauvegarde ...
pause
make -n -fdbarchiv.ma1
if errorlevel 1 goto fin
echo ok > dblast.arc
:fin
