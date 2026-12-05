@echo off
rem Sorular bilgisayarın kendi kod sayfasında sorulur (UTF-8 kod sayfasında "set /p" girdiyi okuyamıyor);
rem Türkçe yazılar ve sunucunun çıktısı UTF-8 (65001) ile gösterilir.
for /f "tokens=2 delims=:." %%a in ('chcp') do set "KODSAYFASI=%%a"
set "KODSAYFASI=%KODSAYFASI: =%"
chcp 65001 >nul
cd /d "%~dp0"
title Sınır Beylikleri - SUNUCU
echo ==============================================================
echo   SINIR BEYLİKLERİ - SUNUCU
echo ==============================================================
echo   Bu pencere açık kaldığı sürece arkadaşların bağlanabilir.
echo   Kapatmak için: Ctrl+C (dünya 10 saniyede bir kaydedilir).
echo   Ayrıntılar: OKUBENI.txt, bölüm 4.
echo.
if not exist "%~dp0SinirBeylikleri.console.exe" (
  echo HATA: SinirBeylikleri.console.exe bu klasörde yok. Zip'i tamamen çıkardın mı?
  pause
  exit /b 1
)
echo Kaç yeni davet kodu üretilsin? Sayıyı yazıp Enter'a bas (gerekmiyorsa sadece Enter):
chcp %KODSAYFASI% >nul
set "DAVET=0"
set /p "DAVET=> "
chcp 65001 >nul
echo.
if "%DAVET%"=="0" (
  "%~dp0SinirBeylikleri.console.exe" --headless -- --server --port 7777 --speed 2 --players
) else (
  "%~dp0SinirBeylikleri.console.exe" --headless -- --server --port 7777 --speed 2 --players --invite %DAVET%
)
echo.
echo Sunucu kapandı.
pause
