# Skills

我自己在用的 Claude Code 技能合集。一个技能一个目录，目录名就是技能名。

## 安装

把想用的技能目录复制到 `~/.claude/skills/` 下即可（Windows 为 `C:\Users\<用户名>\.claude\skills\`）：

```powershell
git clone https://github.com/becomeless/Skills.git
Copy-Item -Recurse .\Skills\<技能名> "$HOME\.claude\skills\"
```

装好后在 Claude Code 里用 `/技能名` 调用，或由 Claude 根据描述自动触发。

## 技能列表

| 技能 | 说明 | 平台 |
|---|---|---|
| [open-worker-window](./open-worker-window/) | 由 Claude 自己拉起独立的 Claude Code 终端窗口干活：按 cc-x 配置选模型（DeepSeek / 智谱 GLM / 小米 MiMo / StepFun / 官方），按任务难度设思考档位（含 ultracode），支持只出方案的 plan 窗口、后台一次性任务，以及「项目管理窗口 → 单项目管理窗口 → 执行/测试窗口」多级分工 | Windows |
