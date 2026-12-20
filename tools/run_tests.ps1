# Tüm otomatik testleri çalıştırır (her test için zaman sınırı var, takılırsa durdurulur).
# Kullanım: powershell -ExecutionPolicy Bypass -File tools\run_tests.ps1
$godot = "D:\Godot\Godot_v4.8-stable_win64_console.exe"
$proj = Split-Path $PSScriptRoot -Parent
$tmp = Join-Path $env:TEMP "oyun_testleri"
New-Item -ItemType Directory -Force $tmp | Out-Null

function Invoke-Godot([string[]]$GodotArgs, [int]$TimeoutSec, [string]$Name) {
    $out = Join-Path $tmp "$Name.out.txt"
    $err = Join-Path $tmp "$Name.err.txt"
    $p = Start-Process -FilePath $godot -ArgumentList $GodotArgs -RedirectStandardOutput $out `
        -RedirectStandardError $err -PassThru -NoNewWindow
    if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); return "ZAMAN ASIMI`n" + (Get-Content $err -Raw) }
    return (Get-Content $out -Raw) + "`n" + (Get-Content $err -Raw)
}

Invoke-Godot @('--headless', '--path', "`"$proj`"", '--import') 180 "import" | Out-Null
$ok = $true
# "playthrough:..." = oyunu sadece tuşlarla oynayan bot (reach: her yere ulaşılıyor mu, direct: kısa yol, full: tam tur)
foreach ($t in "rooms_test", "draw_test", "smoke_test", "tutorial_test", "game_test", "boss_test", "final_test", "menu_test", "pad_test", "save_test",
        "playthrough:reach", "playthrough:direct", "playthrough:full") {
    $file, $mode = $t -split ":"
    $godotArgs = @('--headless', '--path', "`"$proj`"", '-s', "res://tests/$file.gd")
    if ($mode) { $godotArgs = @('--fixed-fps', '60') + $godotArgs + @('--', $mode) }
    $res = Invoke-Godot $godotArgs 1500 ($t -replace ":", "_")
    $lines = $res -split "`n"
    $line = ($lines | Where-Object { $_ -match "SONUC|ZAMAN ASIMI" }) -join " "
    $engineErrors = @($lines | Where-Object { $_ -match "^\s*(ERROR|SCRIPT ERROR):" })
    if ($engineErrors.Count -gt 0) { $line += "  (motor hatası: $($engineErrors.Count))" }
    Write-Host ("{0,-12} {1}" -f $t, $line.Trim())
    $lines | Where-Object { $_ -match "\[HATA\]|SCRIPT ERROR|Parse Error|^\s*ERROR:" } |
        Group-Object | Select-Object -First 6 | ForEach-Object { Write-Host "   x$($_.Count) $($_.Name.Trim())" }
    if ($line -notmatch "TUM TESTLER GECTI" -or $engineErrors.Count -gt 0) { $ok = $false }
}
if ($ok) { Write-Host "`nHepsi gecti." } else { Write-Host "`nBazi testler basarisiz!"; exit 1 }
