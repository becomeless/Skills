# 关掉由 launch.ps1 拉起的窗口（或后台一次性任务）：找到匹配的 claude.exe，确认它的父进程是跑 runner.ps1 的 pwsh，
# 然后结束这个 pwsh 的整棵进程树（claude 以及它起的 MCP 服务、开发服务器、后台命令等）。绝不结束 WindowsTerminal 进程——它是 pwsh 的父进程，不在树里。
# 优先用 -Title（= 启动时的 --name，精确匹配）；-PromptFileName 按完整文件名匹配（前面必须是路径分隔符），避免 T1_prompt.txt 误中 kuaige-T1_prompt.txt。
param([string]$Title = "", [string]$PromptFileName = "")
if (-not $Title -and -not $PromptFileName) { Write-Host "需要 -Title 或 -PromptFileName"; exit 1 }
$pat = if ($Title) { '--name\s+"?' + [regex]::Escape($Title) + '"?(\s|$)' } else { '[\\/]' + [regex]::Escape($PromptFileName) + '(\s|"|$)' }
$pids = [System.Collections.Generic.HashSet[int]]::new()   # 按父 pwsh 去重
foreach ($x in Get-CimInstance Win32_Process -Filter "Name='claude.exe'" | Where-Object { $_.CommandLine -match $pat }) {
  $par = Get-CimInstance Win32_Process -Filter "ProcessId=$($x.ParentProcessId)"
  if ($par.Name -eq 'pwsh.exe' -and $par.CommandLine -match 'runner\.ps1') { [void]$pids.Add([int]$par.ProcessId) }
}
$n = 0; $fail = @()
foreach ($id in $pids) {
  # 控制台程序没有“礼貌关闭”可用（不带 /F 的 taskkill 对它无效），直接 /T /F 结束整棵树
  $msg = taskkill.exe /T /F /PID $id 2>&1
  if ($LASTEXITCODE -eq 0) { $n++ } else { $fail += "PID $id：$msg" }
}
if ($n) { "已关闭 $n 个窗口（含其子进程）：$Title$PromptFileName" }
if ($fail) { "关闭失败：`n" + ($fail -join "`n"); exit 1 }
if (-not $n) {
  # 别写“可能已经关了”：调用方会据此误报“窗口已退出”。列出当前还开着的窗口，让调用方自己核对
  $open = Get-CimInstance Win32_Process -Filter "Name='claude.exe'" | ForEach-Object {
    $par = Get-CimInstance Win32_Process -Filter "ProcessId=$($_.ParentProcessId)"
    if ($par.Name -eq 'pwsh.exe' -and $par.CommandLine -match 'runner\.ps1' -and $_.CommandLine -match '--name\s+"?([^"\s]+)') { $Matches[1] }
  } | Sort-Object -Unique
  "没匹配到：$Title$PromptFileName。不代表窗口已关——当前由本技能开着的窗口：" + $(if ($open) { $open -join '、' } else { '（无）' })
  exit 2
}
