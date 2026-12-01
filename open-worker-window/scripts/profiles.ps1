# 列出 cc-x 里的配置：只显示名字、网址主机、模型名，绝不输出 key
$j = Get-Content "$HOME\.cc-mini\providers.json" -Raw | ConvertFrom-Json
foreach ($p in $j.providers) { $e = $p.env
  $h = if ($e.ANTHROPIC_BASE_URL) { ([uri]$e.ANTHROPIC_BASE_URL).Host } else { '(官方账号)' }
  "{0} | {1} | 主={2} 快={3} | 有key={4}" -f $p.name, $h, $e.ANTHROPIC_DEFAULT_OPUS_MODEL, $e.ANTHROPIC_DEFAULT_SONNET_MODEL, [bool]($e.ANTHROPIC_AUTH_TOKEN -or $e.ANTHROPIC_API_KEY) }
