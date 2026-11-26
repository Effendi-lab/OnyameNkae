$path = "D:\DATA\Project\onyame_nkae\assets\data\krobo_persian_hidden_words.json"
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
$old = "Kɔkɔmi Munyuhi - Kɛ Je Persian Gbi Mi"
$new = "Kɔkɔmi Munyuhi - Ɛnyɔne Kɛ Je Persian Gbi Mi"
$count = [System.Text.RegularExpressions.Regex]::Matches($content, [System.Text.RegularExpressions.Regex]::Escape($old)).Count
Write-Host "Found $count occurrences"
$content = $content.Replace($old, $new)
[System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
Write-Host "Done"
