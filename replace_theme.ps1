Get-ChildItem -Path lib -Recurse -Filter *.dart | Where-Object { $_.Name -ne 'app_theme.dart' -and $_.Name -ne 'theme_provider.dart' } | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    $newContent = $content -replace 'AppTheme\.([a-z_A-Z0-9]+)', 'context.theme.$1'
    if ($content -ne $newContent) {
        Set-Content -Path $_.FullName -Value $newContent -NoNewline
    }
}
