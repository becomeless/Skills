# 拉起一个独立的 Claude 终端窗口（执行窗口），或用 -Headless 在后台跑一次性任务（不开窗口）。
# -WorkDir 项目目录；-PromptFile 任务说明文件；-Profile cc-x 配置名（不填 = 用户在 cc-x 设的默认）
# -Title 窗口标题，同时作为会话名（ListAgents / SendMessage / close.ps1 用它）；-Effort low|medium|high|xhigh|max|ultracode（不填 = 按配置/默认）
# -Permission bypass（默认）| plan（只出方案）
# -Headless：claude -p 跑完即退，结果写到 -ResultFile（默认 = 任务文件同目录的 <Title>.result.json）；不能接后续消息
# -NoPrompt：开一个不带首条任务的空窗口，停在输入框等 SendMessage；不能和 -Headless 一起用
param([Parameter(Mandatory)][string]$Title, [string]$PromptFile = "",
      [Parameter(Mandatory)][string]$WorkDir, [string]$Profile = "",
      [ValidateSet("","low","medium","high","xhigh","max","ultracode")][string]$Effort = "",
      [ValidateSet("bypass","plan")][string]$Permission = "bypass",
      [switch]$NoPrompt, [switch]$Headless, [string]$ResultFile = "")
if ($NoPrompt -and $Headless) { Write-Host "-NoPrompt 不能和 -Headless 一起用：一次性模式必须有任务文字"; exit 1 }
if ($NoPrompt -and $PromptFile) { Write-Host "-NoPrompt 时不要再传 -PromptFile"; exit 1 }
if (-not $NoPrompt -and -not $PromptFile) { Write-Host "需要 -PromptFile（确实要开空窗就明确写 -NoPrompt）"; exit 1 }
if ($Profile) {  # 先核对配置名：错了就不开窗口，免得开出一个不会回报的空窗口
  $names = (Get-Content "$HOME\.cc-mini\providers.json" -Raw | ConvertFrom-Json).providers.name
  if ($Profile -notin $names) { Write-Host "找不到 cc-x 配置：$Profile。可用：$($names -join '、')"; exit 1 }
}
if (-not (Test-Path -LiteralPath $WorkDir)) { Write-Host "工作目录不存在：$WorkDir"; exit 1 }
$runner = Join-Path $PSScriptRoot 'runner.ps1'
$r = @('-File',$runner,'-WorkDir',$WorkDir,'-Name',$Title,'-Permission',$Permission)
if ($NoPrompt) { $r += '-NoPrompt' }
else {
  if (-not (Test-Path -LiteralPath $PromptFile)) { Write-Host "任务文件不存在：$PromptFile"; exit 1 }
  $PromptFile = (Resolve-Path -LiteralPath $PromptFile).Path
  $r += @('-PromptFile',$PromptFile)
}
if ($Profile) { $r += @('-Profile', $Profile) }
if ($Effort)  { $r += @('-Effort', $Effort) }
if ($Headless) {
  if (-not $ResultFile) { $ResultFile = Join-Path (Split-Path $PromptFile) "$Title.result.json" }
  Remove-Item -LiteralPath $ResultFile, "$ResultFile.tmp" -ErrorAction SilentlyContinue
  $r += @('-Headless', '-ResultFile', $ResultFile)
  # Start-Process 不会替参数加引号，含空格的路径要自己包
  $argStr = ($r | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"','\"') + '"' } else { $_ } }) -join ' '
  Start-Process pwsh -WindowStyle Hidden -WorkingDirectory $WorkDir -ArgumentList ('-NoProfile ' + $argStr) | Out-Null
  "已在后台启动一次性任务 $Title，结果文件：$ResultFile"
} else {
  & wt.exe @('-w','new','--title',$Title,'-d',$WorkDir,'pwsh','-NoExit') @r
}
