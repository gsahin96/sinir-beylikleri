@echo off
rem Sorular bilgisayarın kendi kod sayfasında sorulur (UTF-8 kod sayfasında "set /p" girdiyi okuyamıyor);
rem Türkçe yazılar ve sunucunun çıktısı UTF-8 (65001) ile gösterilir.
for /f "tokens=2 delims=:." %%a in ('chcp') do set "KODSAYFASI=%%a"
set "KODSAYFASI=%KODSAYFASI: =%"
chcp 65001 >nul
cd /d "%~dp0"
title Sınır Beylikleri - ŞİFRE SIFIRLA
echo ==============================================================
echo   SINIR BEYLİKLERİ - UNUTULAN ŞİFREYİ DEĞİŞTİR
echo ==============================================================
echo   Önce açık olan sunucu penceresini kapat (Ctrl+C).
echo   Şifre değişince sunucu bu pencerede yeniden açılır;
echo   pencere açık kalsın.
echo.
if not exist "%~dp0SinirBeylikleri.console.exe" (
  echo HATA: SinirBeylikleri.console.exe bu klasörde yok. Zip'i tamamen çıkardın mı?
  pause
  exit /b 1
)
echo Hesabın adı (oyuncunun oyunda girdiği ad):
chcp %KODSAYFASI% >nul
set "HESAP="
set /p "HESAP=> "
chcp 65001 >nul
echo Yeni şifre (en az 4 karakter):
chcp %KODSAYFASI% >nul
set "YENI="
set /p "YENI=> "
chcp 65001 >nul
echo.
"%~dp0SinirBeylikleri.console.exe" --headless -- --server --port 7777 --players --reset-password "%HESAP%" --new-password "%YENI%"
echo.
echo Sunucu kapandı.
pause
