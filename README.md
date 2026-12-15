# Ortlinde Tools

A collection of Claude Code plugins.

## Plugins

### [crlf-tab-formatter](plugin/crlf-tab-formatter)

Verify-only hook: after every edit of a Unity C# or shader file, blocks when the file has LF line endings or space indentation (CRLF and tabs are required). Never modifies files.

### [cowork-journal](plugin/cowork-journal)

Cross-agent collaboration journal for multi-AI workflows. Provides continuity when multiple agents (Claude Code, Codex) work on the same codebase.

### [unity-dev-rules](plugin/unity-dev-rules)

Unity coding skills (coding-standards, design-lessons, self-review, deliberate-development, sharelogger-usage) plus entry skills `/init-machine`, `/init-project`, `/pull-rules`, `/push-rules` for syncing the my-cursor-rules repo. No longer copies files into `~/.claude` on session start.

The four entry skills run only in Claude Code. Cursor imports the knowledge skills directly; Codex is not supported for these skills. Upgrading: run `/init-machine` once; legacy copies (including skills previously mirrored to `~/.agents/skills`) are moved to `~/.claude/.legacy-backup`.

## Install

```bash
# 加入 marketplace
/plugin marketplace add Ortlinde/eztools

# 安裝個別 plugin
/plugin install crlf-tab-formatter@ortlinde-tools
/plugin install cowork-journal@ortlinde-tools
/plugin install unity-dev-rules@ortlinde-tools
```

## License

MIT
