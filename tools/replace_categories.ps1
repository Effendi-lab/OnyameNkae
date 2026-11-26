# Replace Arabic Hidden Words category
$arabic = Get-Content -Path "assets/data/krobo_hidden_words_arabic.json" -Raw -Encoding UTF8
$arabic = $arabic.Replace('Kɔkɔmi Munyuhi - Ngɛ Alabiki Gbi Mi', 'Kɔkɔmi Munyuhi - Blɔhe Kake: Ngɛ Ngɛ Alabiki Gbi Mi')
Set-Content -Path "assets/data/krobo_hidden_words_arabic.json" -Value $arabic -Encoding UTF8

# Replace Persian Hidden Words category
$persian = Get-Content -Path "assets/data/krobo_persian_hidden_words.json" -Raw -Encoding UTF8
$persian = $persian.Replace('Kɔkɔmi Munyuhi - Kɛ Je Persian Gbi Mi', 'Kɔkɔmi Munyuhi - Ɛnyɔne Kɛ Je Persian Gbi Mi')
Set-Content -Path "assets/data/krobo_persian_hidden_words.json" -Value $persian -Encoding UTF8

Write-Host "Done. Both files updated."
