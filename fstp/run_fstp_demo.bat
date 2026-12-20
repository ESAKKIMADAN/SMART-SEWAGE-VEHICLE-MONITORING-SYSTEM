@echo off
REM ============================================================
REM  SSVMS - FSTP Security app : run the PWA demo on localhost
REM  Double-click this file (or run it from the fstp folder).
REM  Needs Flutter on PATH (flutter --version).
REM ============================================================
cd /d "%~dp0"

echo [1/4] Preparing platform folders (web, android) if missing...
if not exist "android" (
  call flutter create . --platforms=web,android --project-name ssvms_fstp --org gov.tn.ssvms
)
if exist "test\widget_test.dart" del "test\widget_test.dart"

echo [2/4] Getting packages...
call flutter pub get
if errorlevel 1 goto :fail

echo [3/4] Checking the code...
call flutter analyze
call flutter test

echo [4/4] Starting the app at http://localhost:8080 ...
echo (Allow camera access in the browser when asked.)
REM To connect to the real Supabase add:
REM   --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=xxxx
call flutter run -d chrome --web-port 8080
goto :eof

:fail
echo.
echo Something failed above. Send me the red text.
pause
