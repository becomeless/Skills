# 在新窗口（或无窗口的一次性模式）里运行：清掉从父会话继承的变量 → 像新开终端一样重载系统/用户环境变量 → 可选套用 cc-x 配置 → 启动 claude
# -Permission bypass（默认，跳过权限确认）| plan（只出方案，不改文件；禁用 ExitPlanMode，方案靠 SendMessage 或一次性结果交回）
# -Headless：claude -p 跑完即退，结果 JSON 写到 -ResultFile（先写 .tmp 再改名，文件出现即代表已结束）
param([string]$PromptFile, [string]$WorkDir, [string]$Profile = "", [string]$Name = "", [string]$Effort = "",
      [string]$Permission = "bypass", [switch]$NoPrompt, [switch]$Headless, [string]$ResultFile = "")
Get-ChildItem Env: | Where-Object { $_.Name -like 'CLAUDE*' -or $_.Name -like 'ANTHROPIC*' -or $_.Name -in 'NO_COLOR','GIT_TERMINAL_PROMPT' } | ForEach-Object { Remove-Item ('Env:' + $_.Name) }
foreach ($scope in 'Machine','User') {
  $vars = [Environment]::GetEnvironmentVariables($scope)
  foreach ($k in $vars.Keys) { if ($k -ne 'Path') { Set-Item -Path ("Env:" + $k) -Value $vars[$k] } }
}
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
$extra = @()
if ($Profile) {
  $managed = 'ANTHROPIC_BASE_URL','ANTHROPIC_AUTH_TOKEN','ANTHROPIC_API_KEY','ANTHROPIC_DEFAULT_OPUS_MODEL','ANTHROPIC_DEFAULT_SONNET_MODEL','ANTHROPIC_DEFAULT_HAIKU_MODEL','ANTHROPIC_DEFAULT_FABLE_MODEL','CLAUDE_CODE_SUBAGENT_MODEL','CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC'
  foreach ($m in $managed) { Remove-Item ("Env:" + $m) -ErrorAction SilentlyContinue }
  $cfg = Get-Content "$HOME\.cc-mini\providers.json" -Raw | ConvertFrom-Json
  $p = $cfg.providers | Where-Object name -eq $Profile | Select-Object -First 1
  if (-not $p) { Write-Host "找不到 cc-x 配置：$Profile"; return }
  foreach ($prop in $p.env.PSObject.Properties) {
    if ($prop.Name -eq 'CLAUDE_CODE_EFFORT_LEVEL') { if ($prop.Value -and $prop.Value -ne 'auto' -and -not $Effort) { $Effort = $prop.Value } }
    elseif ($prop.Value) { Set-Item -Path ("Env:" + $prop.Name) -Value $prop.Value }
  }
}
# -Effort 显式指定时优先；没指定才用配置里的 effort（auto 不传）
if ($Effort) { $extra += @('--effort', $Effort) }
if ($Name) { $extra += @('--name', $Name) }
# plan 模式下 SendMessage 默认要人工确认，无人值守会卡住，所以显式放行；ExitPlanMode 会弹“批准方案”对话框，禁掉
if ($Permission -eq 'plan') { $extra += @('--permission-mode', 'plan', '--allowedTools', 'SendMessage', '--disallowedTools', 'ExitPlanMode') }
else { $extra += '--dangerously-skip-permissions' }
Set-Location $WorkDir
if ($Headless) {
  $task = "请读取 $PromptFile 并严格照做"
  [Console]::OutputEncoding = [Text.Encoding]::UTF8
  $tmp = "$ResultFile.tmp"
  $errFile = "$ResultFile.stderr.txt"   # 警告/报错单独存，不混进结果 JSON
  $out = & claude -p $task --output-format json @extra 2> $errFile
  $code = $LASTEXITCODE
  $text = ($out | ForEach-Object { "$_" }) -join "`n"
  # claude 正常时 stdout 是一段 JSON；崩溃时没有 JSON，就把 stderr 包一层，保证结果文件一定是合法 JSON
  try { $obj = $text | ConvertFrom-Json -ErrorAction Stop }
  catch { $obj = [pscustomobject]@{ type = 'result'; subtype = 'runner_error'; is_error = $true; result = ($text + "`n" + (Get-Content -LiteralPath $errFile -Raw -ErrorAction SilentlyContinue)) } }
  $obj | Add-Member -NotePropertyName exit_code -NotePropertyValue $code -Force
  $obj | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $tmp -Encoding utf8
  Move-Item -LiteralPath $tmp -Destination $ResultFile -Force
} elseif ($NoPrompt) {
  # 空窗口：不带任务文字，停在输入框等 SendMessage
  claude @extra
} else {
  # 任务文字必须放在选项前面：--disallowedTools 这类选项会吞掉后面所有非选项参数
  $task = "请读取 $PromptFile 并严格照做"
  claude $task @extra
}
