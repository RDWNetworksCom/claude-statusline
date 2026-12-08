# claude-statusline

A muted, two-line status line for [Claude Code](https://code.claude.com). Colour appears only when something needs attention.

```
◆ Opus 5.5 medium /    200k    34% (auto) / 12m34s $0.50 / 5h:35% 2h14m↻ / 7d:12%
⎇ main* / +10 -2 / myproject
```

**Line 1:** model and effort level / context bar (window size inside, % used after) / session time and cost / 5-hour limit with reset countdown / 7-day limit

**Line 2:** git branch (`*` = uncommitted changes) / lines added and removed / directory

## Colours
Base text uses your terminal's default foreground, so it works on light and dark themes.

| Item | Colour |
|---|---|
| Effort | matches `/effort`: low = goldenrod, medium = green, high = periwinkle, xhigh = purple with a white highlight sweeping across, max = rainbow marquee (animations advance each time the line redraws) |
| Context | plain until 90% (orange), red at 100%; `(auto)` after the % when auto-compact is on |
| 5h / 7d limits | plain until 80% (orange), red at 95% |

## Install
Requires `bash`, `jq`, `curl` and `git`. Linux and macOS.

```bash
curl -fsSL https://raw.githubusercontent.com/RDWNetworksCom/claude-statusline/main/install.sh | bash
```

This puts `statusline.sh` in `~/.claude/` and sets `statusLine` in `~/.claude/settings.json`, leaving other settings alone. Re-run it to update; a changed previous script is kept as `statusline.sh.prev`.

## Options
| Variable | Effect |
|---|---|
| `CLAUDE_STATUSLINE_ASCII=1` | plain ASCII glyphs |
| `CLAUDE_STATUSLINE_NERDFONT=1` | Nerd Font icons |
| `CLAUDE_STATUSLINE_SEP=…` | separator (default `/`) |

## Credits
Based on [kcchien/claude-code-statusline](https://github.com/kcchien/claude-code-statusline). MIT licensed; the full notice is in the header of `statusline.sh`.
