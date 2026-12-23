@echo off
setlocal
pushd "%~dp0" || exit /b 1
where xelatex >nul 2>&1
if errorlevel 1 goto missing
for %%i in (1 2) do (
  xelatex -interaction=nonstopmode -file-line-error -halt-on-error main.tex > build.log
  if errorlevel 1 goto failed
)
echo Created main.pdf
popd
exit /b 0
:missing
echo XeLaTeX was not found. Install MiKTeX or TeX Live.
goto stop
:failed
echo Build failed. See build.log and main.log.
:stop
pause
popd
exit /b 1
