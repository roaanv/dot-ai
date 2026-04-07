#!/bin/bash
input=$(cat)

MODEL=$(echo "$input" | jq -r '.model.display_name // "unknown"')
DIR=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // "unknown"')
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
IN_TOKENS=$(echo "$input" | jq -r '.context_window.current_usage.input_tokens // empty')
OUT_TOKENS=$(echo "$input" | jq -r '.context_window.current_usage.output_tokens // empty')
FIVE_H=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
WEEK=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')

CYAN='\033[36m'
GREEN='\033[32m'
YELLOW='\033[33m'
RED='\033[31m'
RESET='\033[0m'

# Color-coded context bar
if [ "$PCT" -ge 90 ]; then BAR_COLOR="$RED"
elif [ "$PCT" -ge 70 ]; then BAR_COLOR="$YELLOW"
else BAR_COLOR="$GREEN"; fi

FILLED=$((PCT / 10))
EMPTY=$((10 - FILLED))
BAR=""
[ "$FILLED" -gt 0 ] && printf -v FILL "%${FILLED}s" && BAR="${FILL// /█}"
[ "$EMPTY" -gt 0 ] && printf -v PAD "%${EMPTY}s" && BAR="${BAR}${PAD// /░}"

# Git branch
BRANCH=""
if git -C "$DIR" rev-parse --git-dir > /dev/null 2>&1; then
    B=$(git -C "$DIR" branch --show-current 2>/dev/null)
    [ -n "$B" ] && BRANCH=" | 🌿 $B"
fi

# Rate limits
RATES=""
[ -n "$FIVE_H" ] && RATES=$(printf "5h: %.0f%%" "$FIVE_H")
[ -n "$WEEK" ] && RATES="${RATES:+$RATES | }$(printf "7d: %.0f%%" "$WEEK")"

# Token counts
TOKENS=""
if [ -n "$IN_TOKENS" ] && [ -n "$OUT_TOKENS" ]; then
    TOKENS=$(printf " | to:%s from:%s" "$IN_TOKENS" "$OUT_TOKENS")
fi

# Line 1: dir, model, cost
COST_FMT=$(printf '$%.2f' "$COST")
printf "📁 %s%s | ${CYAN}[%s]${RESET} | ${YELLOW}%s${RESET}\n" "${DIR##*/}" "$BRANCH" "$MODEL" "$COST_FMT"

# Rate limit progress bars
rate_bar() {
    local pct_raw="$1"
    local pct=$(printf "%.0f" "$pct_raw")
    local filled=$((pct / 10))
    local empty=$((10 - filled))
    local color
    if [ "$pct" -ge 90 ]; then color="$RED"
    elif [ "$pct" -ge 70 ]; then color="$YELLOW"
    else color="$GREEN"; fi
    local bar=""
    [ "$filled" -gt 0 ] && printf -v f "%${filled}s" && bar="${f// /█}"
    [ "$empty" -gt 0 ] && printf -v e "%${empty}s" && bar="${bar}${e// /░}"
    printf "%b" "${color}${bar}${RESET}"
}

# Line 2: context bar, rate limits, tokens
LINE2="${BAR_COLOR}${BAR}${RESET} ${PCT}%"
if [ -n "$FIVE_H" ]; then
    FIVE_BAR=$(rate_bar "$FIVE_H")
    LINE2="$LINE2 | 5h: ${FIVE_BAR} $(printf '%.0f%%' "$FIVE_H")"
fi
if [ -n "$WEEK" ]; then
    WEEK_BAR=$(rate_bar "$WEEK")
    LINE2="$LINE2 | 7d: ${WEEK_BAR} $(printf '%.0f%%' "$WEEK")"
fi
if [ -n "$IN_TOKENS" ] && [ -n "$OUT_TOKENS" ]; then
    LINE2="$LINE2 | ${IN_TOKENS}/${OUT_TOKENS}"
fi
printf "%b\n" "$LINE2"
