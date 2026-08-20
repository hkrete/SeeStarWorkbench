@echo off
..\..\DirtyLPL.exe SeeStarWorkbench.dbas SeeStarWorkbench.exe
if errorlevel 1 exit /b %errorlevel%
copy /y ..\..\DirtyLittleD2D.dll DirtyLittleD2D.dll >nul
echo Built SeeStarWorkbench.exe
