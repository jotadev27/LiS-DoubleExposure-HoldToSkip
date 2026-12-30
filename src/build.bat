@echo off
rem Compila el puente nativo (requiere Visual Studio con C++).
for /f "delims=" %%i in ('dir /b /s "%ProgramFiles%\Microsoft Visual Studio\vcvars64.bat"') do call "%%i" >nul 2>nul
cd /d "%~dp0"
cl /nologo /O2 /MT /LD /EHa- /W4 /std:c++17 holdskip.cpp /Fo"%TEMP%\holdskip.obj" /link /OUT:"..\mod\HoldToSkip\Scripts\holdskip.dll" /IMPLIB:"%TEMP%\holdskip.lib"
