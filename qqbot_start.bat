@echo off
setlocal
cd /d E:\code\python-tools
call .venv\Scripts\activate.bat
python -m qqbot_bridge start
endlocal

