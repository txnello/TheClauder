@echo off
rem Launch TheClauder as administrator (triggers the UAC prompt)
powershell.exe -NoProfile -Command "Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList '-NoProfile','-STA','-ExecutionPolicy','Bypass','-File','\"%~dp0TheClauder.ps1\"'"
