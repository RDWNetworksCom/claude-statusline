#!/usr/bin/env bash
# statusline.sh — muted two-line status line for Claude Code
# https://github.com/RDWNetworksCom/claude-statusline
# Based on kcchien/claude-code-statusline (MIT).
#
# Output (colour only appears for warnings):
#   Line 1: ◆ model effort / context bar % / time cost / 5h:% reset↻ / 7d:%
#   Line 2: ⎇ branch* / +added -removed / directory
#
# Environment variables:
#   CLAUDE_STATUSLINE_ASCII=1     plain ASCII glyphs
#   CLAUDE_STATUSLINE_NERDFONT=1  Nerd Font icons
#   CLAUDE_STATUSLINE_POWERLINE=1 Powerline glyphs (defaults to NERDFONT)
#   CLAUDE_STATUSLINE_SEP=...     separator (default /)
#   COLORTERM=truecolor|24bit     set by most terminals; exact accent colour
#
# MIT License
# Copyright (c) 2026 KC Chien
# Copyright (c) 2026 RDW Networks (modifications)
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
# The above copyright notice and this permission notice shall be included in
# all copies or substantial portions of the Software.
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

set -euo pipefail

# ═══════════════════════════════════════════════════════════════
# Environment detection
# ═══════════════════════════════════════════════════════════════

USE_ASCII="${CLAUDE_STATUSLINE_ASCII:-0}"
USE_NERDFONT="${CLAUDE_STATUSLINE_NERDFONT:-0}"
USE_POWERLINE="${CLAUDE_STATUSLINE_POWERLINE:-$USE_NERDFONT}"
USE_TRUECOLOR=0
if [[ "${COLORTERM:-}" == "truecolor" || "${COLORTERM:-}" == "24bit" ]]; then
  USE_TRUECOLOR=1
fi

# ═══════════════════════════════════════════════════════════════
# Colours and glyphs
# ═══════════════════════════════════════════════════════════════

RST='\033[0m'
# Theme: everything in one light gray; colour only appears as a warning.
FG='\033[39m'           # base text = terminal's default foreground (adapts to light/dark)
# Accent: Claude terracotta (#D97757); 256-colour fallback 173
if (( USE_TRUECOLOR )); then TERRA='\033[38;2;217;119;87m'; else TERRA='\033[38;5;173m'; fi
BOLD='\033[1m'          # main values
DIMT='\033[38;5;244m'  # secondary text: mid gray (readable on light and dark; SGR 2 faint was ignored)
SEPC='\033[38;5;245m'    # separators, empty bar
YELLOW='\033[38;5;178m'  # worktree / agent tags
ORANGE='\033[38;5;208m'  # context >=90%, usage >=80%
RED='\033[38;5;196m'     # context 100%, usage >=95%
ADD='\033[38;5;71m'      # lines added (muted green)
DEL='\033[38;5;167m'     # lines removed (muted red)
CYAN="$FG"; BLUE="$FG"; GRAY="$FG"; GREEN="$FG"; MAGENTA="$ORANGE"; PURPLE="$FG"; DIM="$SEPC"

# Glyph sets
if [[ "$USE_ASCII" == "1" ]]; then
  S_BRAND="<>"
  S_BRANCH=">"
  S_WARN="!"
  S_TIME=""
  S_COST=""
  SEP=" | "
elif [[ "$USE_NERDFONT" == "1" ]]; then
  S_BRAND="◆"
  S_BRANCH=" "
  S_WARN=" 󰀦"
  S_TIME="󰔟 "
  S_COST=" "
  if [[ "$USE_POWERLINE" == "1" ]]; then
    SEP="  "
  else
    SEP=" ${SEPC}${CLAUDE_STATUSLINE_SEP:-/}${RST} "
  fi
else
  S_BRAND="◆"
  S_BRANCH="⎇ "
  S_WARN=" ⚠"
  S_TIME=""
  S_COST=""
  if [[ "$USE_POWERLINE" == "1" ]]; then
    SEP="  "
  else
    SEP=" ${SEPC}${CLAUDE_STATUSLINE_SEP:-/}${RST} "
  fi
fi

# ═══════════════════════════════════════════════════════════════
# Fallback output
# ═══════════════════════════════════════════════════════════════

fallback_prompt() {
  printf '%b' "${GRAY}${1:-─}${RST}"
  exit 0
}

command -v jq &>/dev/null || fallback_prompt "─ │ jq not found"

# ═══════════════════════════════════════════════════════════════
# Read session JSON (single jq call)
# ═══════════════════════════════════════════════════════════════

input=$(cat)

parsed=$(echo "$input" | jq -r '
  (.model.display_name // ""),
  (.context_window.used_percentage // 0 | tostring),
  (.cost.total_cost_usd // 0 | tostring),
  (.workspace.current_dir // "." | split("/") | last),
  (.worktree.branch // ""),
  (.rate_limits.five_hour.used_percentage // -1 | tostring),
  (.rate_limits.seven_day.used_percentage // -1 | tostring),
  (.agent.name // ""),
  (.workspace.current_dir // "."),
  (.cost.total_lines_added // 0 | tostring),
  (.cost.total_lines_removed // 0 | tostring),
  (.cost.total_duration_ms // 0 | tostring),
  (.context_window.context_window_size // 0 | tostring),
  (.worktree.name // ""),
  (.effort.level // ""),
  (.rate_limits.five_hour.resets_at // "" | tostring),
  "END"
' 2>/dev/null) || fallback_prompt "─ │ parse error"

{
  IFS= read -r model_name
  IFS= read -r ctx_pct
  IFS= read -r cost
  IFS= read -r dir
  IFS= read -r branch
  IFS= read -r rate5h
  IFS= read -r rate7d
  IFS= read -r agent_name
  IFS= read -r cwd_full
  IFS= read -r lines_add
  IFS= read -r lines_rm
  IFS= read -r duration_ms
  IFS= read -r ctx_size
  IFS= read -r wt_name
  IFS= read -r effort_level
  IFS= read -r reset5h
  IFS= read -r _sentinel
} <<< "$parsed"

# ═══════════════════════════════════════════════════════════════
# Model and effort
# ═══════════════════════════════════════════════════════════════

model="${model_name:-─}"

# Effort level (absent when the model doesn't support effort).
# Colours follow Claude Code's /effort picker; xhigh and max animate a marquee
# that advances one step per second each time the status line redraws.

# rgb R G B FALLBACK256 -> foreground escape (truecolor when available)
rgb() {
  if (( USE_TRUECOLOR )); then printf '\\033[38;2;%d;%d;%dm' "$1" "$2" "$3"
  else printf '\\033[38;5;%dm' "$4"; fi
}
EFF_LOW=$(rgb 218 165 32 178)     # goldenrod
EFF_MED=$(rgb 78 186 101 71)      # green
EFF_HIGH=$(rgb 147 155 255 105)   # periwinkle (light blue/purple)
EFF_XHIGH=$(rgb 175 95 255 135)   # purple
EFF_SHINE="${BOLD}$(rgb 255 255 255 231)"
RAINBOW=(
  "$(rgb 255 85 85 203)"   "$(rgb 255 170 51 214)" "$(rgb 255 230 77 227)"
  "$(rgb 102 221 102 77)"  "$(rgb 85 187 255 75)"  "$(rgb 136 119 255 99)"
  "$(rgb 204 102 255 171)"
)
frame=${EPOCHSECONDS:-$(date +%s)}

# xhigh: purple text with a white highlight sweeping across it
marquee_shine() {
  local text=$1 out="" i pos=$(( frame % (${#1} + 3) ))
  for (( i = 0; i < ${#text}; i++ )); do
    if (( i == pos )); then out+="${EFF_SHINE}${text:i:1}${RST}"
    else out+="${EFF_XHIGH}${text:i:1}"; fi
  done
  printf '%s' "${out}${RST}"
}

# max: rainbow cycling through the letters
marquee_rainbow() {
  local text=$1 out="${BOLD}" i n=${#RAINBOW[@]}
  for (( i = 0; i < ${#text}; i++ )); do
    out+="${RAINBOW[(i - frame % n + n) % n]}${text:i:1}"
  done
  printf '%s' "${out}${RST}"
}

effort_section=""
case "${effort_level:-}" in
  low)    effort_section=" ${EFF_LOW}low${RST}" ;;
  medium) effort_section=" ${EFF_MED}medium${RST}" ;;
  high)   effort_section=" ${EFF_HIGH}high${RST}" ;;
  xhigh)  effort_section=" $(marquee_shine xhigh)" ;;
  max)    effort_section=" $(marquee_rainbow max)" ;;
  "")     ;;
  *)      effort_section=" ${GRAY}${effort_level}${RST}" ;;
esac

# ═══════════════════════════════════════════════════════════════
# Context bar
# ═══════════════════════════════════════════════════════════════

pct_int=${ctx_pct%.*}
pct_int=${pct_int:-0}
if (( pct_int < 0 )); then pct_int=0; fi
if (( pct_int > 100 )); then pct_int=100; fi

bar_filled=$(( pct_int / 10 ))
if (( bar_filled > 10 )); then bar_filled=10; fi

if (( pct_int >= 100 )); then ctx_color="$RED"
elif (( pct_int >= 90 )); then ctx_color="$ORANGE"
else ctx_color="$FG"; fi
pct_color="$ctx_color"

# Bar label: context window size (200k / 1M), centred inside the bar
ctx_sz=${ctx_size:-0}
if   (( ctx_sz >= 1000000 )); then bar_label="1M"
elif (( ctx_sz >= 1000 ));    then bar_label="$(( ctx_sz / 1000 ))k"
else bar_label=""; fi

BAR_W=10
bar_filled=$(( (pct_int * BAR_W + 50) / 100 ))
if (( pct_int > 0 && bar_filled == 0 )); then bar_filled=1; fi
# Filled part: gray (orange >=90%, red 100%); empty part: dark gray.
# Each part has its own background, so the bar reads the same on light and dark themes.
if   (( pct_int >= 100 )); then FILL='\033[48;5;196;38;5;231m'
elif (( pct_int >= 90 ));  then FILL='\033[48;5;208;38;5;232m'
else                            FILL='\033[48;5;246;38;5;232m'; fi
EMPTY='\033[48;5;238;38;5;252m'

lpad=$(( (BAR_W - ${#bar_label}) / 2 ))
printf -v bar_text '%*s%s%*s' "$lpad" "" "$bar_label" "$(( BAR_W - lpad - ${#bar_label} ))" ""
bar=""
for (( i=0; i<BAR_W; i++ )); do
  ch="${bar_text:i:1}"
  if [[ "$USE_ASCII" == "1" ]]; then
    if [[ "$ch" == " " ]]; then
      if (( i < bar_filled )); then ch="#"; else ch="-"; fi
    fi
    bar+="$ch"
  elif (( i < bar_filled )); then bar+="${FILL}${ch}"
  else bar+="${EMPTY}${ch}"; fi
done
bar+="${RST}"

# Warning glyph
ctx_warn=""
if (( pct_int >= 90 )); then ctx_warn="${ctx_color}${S_WARN}${RST}"; fi

# Auto-compact marker. The session JSON doesn't carry this, so read Claude Code's
# config: on by default, off when autoCompactEnabled is false in ~/.claude.json
# or DISABLE_AUTO_COMPACT / DISABLE_COMPACT is set.
ctx_auto=""
claude_cfg="${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json"
if [[ -z "${DISABLE_AUTO_COMPACT:-}${DISABLE_COMPACT:-}" ]] \
   && ! grep -qE '"autoCompactEnabled"[[:space:]]*:[[:space:]]*false' "$claude_cfg" 2>/dev/null; then
  ctx_auto=" ${DIMT}(auto)${RST}"
fi

# ═══════════════════════════════════════════════════════════════
# Cost
# ═══════════════════════════════════════════════════════════════

cost_val="${cost:-0}"
cost_fmt=$(printf '%.2f' "$cost_val" 2>/dev/null || echo "0.00")
cost_int=${cost_val%.*}
cost_int=${cost_int:-0}

cost_color="$FG"

# ═══════════════════════════════════════════════════════════════
# Elapsed time (hidden when zero)
# ═══════════════════════════════════════════════════════════════

dur_ms=${duration_ms:-0}
dur_section=""
if (( dur_ms > 0 )); then
  dur_sec=$((dur_ms / 1000))
  dur_min=$((dur_sec / 60))
  dur_s=$((dur_sec % 60))
  # Hide 0m0s (early in a session dur_ms may be only a few hundred ms)
  if (( dur_min > 0 || dur_s > 0 )); then
    if (( dur_min >= 60 )); then dur_txt=$(printf '%dh%02dm' $((dur_min / 60)) $((dur_min % 60)))
    else dur_txt="${dur_min}m${dur_s}s"; fi
    dur_section="${DIMT}${S_TIME}${dur_txt}${RST} "
  fi
fi

# ═══════════════════════════════════════════════════════════════
# Git branch and dirty marker (cached)
# ═══════════════════════════════════════════════════════════════

GIT_CACHE="/tmp/claude-statusline-git-cache-$(id -u)-$(printf %s "${cwd_full:-.}" | cksum | cut -d" " -f1)"
GIT_CACHE_MAX_AGE=5

git_branch="${branch:-}"
dirty=""

git_cache_is_stale() {
  [[ ! -f "$GIT_CACHE" ]] && return 0
  local cache_age=$(( $(date +%s) - $(stat -c %Y "$GIT_CACHE" 2>/dev/null || stat -f %m "$GIT_CACHE" 2>/dev/null || echo 0) ))
  (( cache_age > GIT_CACHE_MAX_AGE ))
}

if [[ -n "${cwd_full:-}" && -d "${cwd_full:-}" ]]; then
  if git_cache_is_stale; then
    if git -C "$cwd_full" rev-parse --git-dir &>/dev/null; then
      cached_branch="${git_branch}"
      if [[ -z "$cached_branch" ]]; then
        cached_branch=$(git -C "$cwd_full" -c core.useBuiltinFSMonitor=false branch --show-current 2>/dev/null) || true
        if [[ -z "$cached_branch" ]]; then
          cached_branch=$(git -C "$cwd_full" rev-parse --short HEAD 2>/dev/null) || true
        fi
      fi
      cached_dirty=""
      if ! git -C "$cwd_full" -c core.useBuiltinFSMonitor=false diff --quiet 2>/dev/null || \
         ! git -C "$cwd_full" -c core.useBuiltinFSMonitor=false diff --cached --quiet 2>/dev/null; then
        cached_dirty="*"
      fi
      echo "${cached_branch}|${cached_dirty}" > "$GIT_CACHE"
    else
      echo "|" > "$GIT_CACHE"
    fi
  fi

  if [[ -f "$GIT_CACHE" ]]; then
    IFS='|' read -r cached_br cached_dt < "$GIT_CACHE"
    if [[ -z "$git_branch" ]]; then git_branch="${cached_br}"; fi
    dirty="${cached_dt}"
  fi
fi

# ═══════════════════════════════════════════════════════════════
# Lines added/removed (hidden when zero)
# ═══════════════════════════════════════════════════════════════

lines_add=${lines_add:-0}
lines_rm=${lines_rm:-0}
lines_section=""
if (( lines_add > 0 || lines_rm > 0 )); then
  lines_section="${ADD}+${lines_add}${RST} ${DEL}-${lines_rm}${RST}"
fi

# ═══════════════════════════════════════════════════════════════
# Rate limits (shown when present)
# ═══════════════════════════════════════════════════════════════

rate_section=""
rate5h_int=${rate5h%.*}; rate5h_int=${rate5h_int:-0}
rate7d_int=${rate7d%.*}; rate7d_int=${rate7d_int:-0}

rate_parts=""
# Countdown to the 5-hour window reset (resets_at: epoch s/ms or ISO-8601)
reset_str=""
if [[ -n "${reset5h:-}" && "$reset5h" != "null" ]]; then
  if [[ "$reset5h" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    reset_epoch=${reset5h%.*}
    if (( reset_epoch > 100000000000 )); then reset_epoch=$(( reset_epoch / 1000 )); fi
  else
    reset_epoch=$(date -d "$reset5h" +%s 2>/dev/null || echo 0)
  fi
  reset_left=$(( reset_epoch - $(date +%s) ))
  if (( reset_epoch > 0 && reset_left > 0 )); then
    rh=$(( reset_left / 3600 )); rm_=$(( (reset_left % 3600) / 60 ))
    if (( rh > 0 )); then reset_str=" ${rh}h${rm_}m↻"; else reset_str=" ${rm_}m↻"; fi
  fi
fi

rate_color() { if (( $1 >= 95 )); then echo "$RED"; elif (( $1 >= 80 )); then echo "$ORANGE"; else echo "$FG"; fi; }
if (( rate5h_int >= 0 )); then
  if (( rate5h_int >= 80 )); then
    rate_parts+="$(rate_color $rate5h_int)5h:${rate5h_int}%${reset_str}${RST}"
  else
    rate_parts+="${DIMT}5h:${RST}${BOLD}${FG}${rate5h_int}%${RST}${DIMT}${reset_str}${RST}"
  fi
fi
if (( rate7d_int >= 0 )); then
  if [[ -n "$rate_parts" ]]; then rate_parts+="${SEP}"; fi
  if (( rate7d_int >= 80 )); then
    rate_parts+="$(rate_color $rate7d_int)7d:${rate7d_int}%${RST}"
  else
    rate_parts+="${DIMT}7d:${RST}${BOLD}${FG}${rate7d_int}%${RST}"
  fi
fi
if [[ -n "$rate_parts" ]]; then
  rate_section="${SEP}${rate_parts}"
fi

# ═══════════════════════════════════════════════════════════════
# Assemble line 1
# ═══════════════════════════════════════════════════════════════

line1="${TERRA}${S_BRAND}${RST} ${BOLD}${CYAN}${model}${RST}${effort_section}"
line1+="${SEP}${bar} ${BOLD}${pct_color}${pct_int}%${RST}${ctx_auto}${ctx_warn}"
line1+="${SEP}${dur_section}${cost_color}${S_COST}\$${cost_fmt}${RST}"
line1+="${rate_section}"

# ═══════════════════════════════════════════════════════════════
# Assemble line 2
# ═══════════════════════════════════════════════════════════════

parts=()
if [[ -n "$git_branch" ]]; then
  parts+=("${GRAY}${S_BRANCH}${git_branch}${dirty}${RST}")
fi
if [[ -n "$lines_section" ]]; then
  parts+=("${lines_section}")
fi
parts+=("${BLUE}${dir}${RST}")

# Agent / worktree indicator (only outside the main session)
if [[ -n "${wt_name:-}" ]]; then
  parts+=("${YELLOW}⚙ worktree:${wt_name}${RST}")
elif [[ -n "${agent_name:-}" ]]; then
  parts+=("${YELLOW}⚙ ${agent_name}${RST}")
fi

line2=""
for i in "${!parts[@]}"; do
  if (( i > 0 )); then
    line2+="${SEP}"
  fi
  line2+="${parts[$i]}"
done

# ═══════════════════════════════════════════════════════════════
# Output
# ═══════════════════════════════════════════════════════════════

# Two lines only (Claude Code draws its own input prompt)
printf '%b\n%b' "$line1" "$line2"
