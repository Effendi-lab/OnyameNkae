$path = "D:\DATA\Project\onyame_nkae\assets\data\krobo_hidden_words_arabic.json"
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
$old = "Kɔkɔmi Munyuhi - Ngɛ Alabiki Gbi Mi"
$new = "Kɔkɔmi Munyuhi - Blɔhe Kake: Ngɛ Ngɛ Alabiki Gbi Mi"
$count = [System.Text.RegularExpressions.Regex]::Matches($content, [System.Text.RegularExpressions.Regex]::Escape($old)).Count
Write-Host "Found $count occurrences"
$content = $content.Replace($old, $new)
[System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
Write-Host "Done"
