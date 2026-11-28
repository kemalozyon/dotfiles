#!/bin/bash
# Claude Code status line — Catppuccin Mocha
#
# Line 1: [PROFILE] [Model] ~/dir  branch ✚N
# Line 2: 5h: 4.0% (27% r:3h38m) │ 7d: 8.0% (96% r:0d6h) │ ctx: 11% (110.0K/1.0M)
#         │ in:105.4K out:9.0K │ ≈$3.85 │ +460/-0
# Line 3: account email
#
# The parenthesised percentage next to each rate limit is how much of the *time
# window* has elapsed, derived from the reset timestamp. Comparing the two tells
# you whether you're burning quota faster than the clock: quota% > time% means
# you'll hit the cap before the window resets.

# JSON numbers always use '.' as the decimal separator; pin numeric locale so
# printf/awk parse them correctly regardless of the user's locale (e.g. tr_TR
# uses ',' and would otherwise silently mis-parse "42.3" as 0).
export LC_NUMERIC=C

input=$(cat)

# Set CLAUDE_STATUSLINE_DEBUG=1 to capture the raw JSON your Claude Code build
# actually emits — several field names below vary between versions.
if [ -n "$CLAUDE_STATUSLINE_DEBUG" ]; then
  printf '%s' "$input" >"${TMPDIR:-/tmp}/claude-statusline-input.json"
fi

# Use \x1f (unit separator) rather than a tab: IFS whitespace characters (tab
# included) collapse consecutive delimiters in `read`, which silently drops
# empty fields and shifts every value after them by one column.
IFS=$'\x1f' read -r \
  model cwd cost_usd \
  ctx_pct ctx_used ctx_total \
  rl_5h rl_5h_reset rl_7d rl_7d_reset \
  lines_added lines_removed \
  tok_in tok_out transcript \
  <<<"$(printf '%s' "$input" | jq -r '
  # Field names differ across Claude Code versions; try each known spelling.
  def pick(paths): (first(paths | select(. != null and . != "")) // "");
  [
    (.model.display_name // "Claude"),
    (.workspace.current_dir // .cwd // ""),
    (.cost.total_cost_usd // ""),

    (.context_window.used_percentage // ""),
    pick(.context_window.used_tokens, .context_window.input_tokens, .context_window.tokens_used),
    pick(.context_window.total_tokens, .context_window.max_tokens, .context_window.size, .context_window.context_window_size),

    (.rate_limits.five_hour.used_percentage // ""),
    pick(.rate_limits.five_hour.resets_at, .rate_limits.five_hour.reset_at, .rate_limits.five_hour.resets_in_seconds),
    (.rate_limits.seven_day.used_percentage // ""),
    pick(.rate_limits.seven_day.resets_at, .rate_limits.seven_day.reset_at, .rate_limits.seven_day.resets_in_seconds),

    (.cost.total_lines_added // ""),
    (.cost.total_lines_removed // ""),

    pick(.cost.total_input_tokens, .usage.input_tokens),
    pick(.cost.total_output_tokens, .usage.output_tokens),
    (.transcript_path // "")
  ] | join("\u001f")
')"

if [ -z "$cwd" ]; then
  cwd="$PWD"
fi

dir="${cwd/#$HOME/~}"

# ── Catppuccin Mocha palette (24-bit truecolor) ─────────────────────────────
# Truecolor rather than 256-color or plain ANSI: the basic ANSI codes get
# remapped by the terminal theme, and 256-color approximations of Mocha's
# muted tones land noticeably off. Ghostty and iTerm2 both handle 24-bit fine.
# Bold is used sparingly — Mocha's pastels lose their character when everything
# is emphasised, and font-thicken already adds weight.
RESET='\033[0m'
BOLD='\033[1m'

C_MAUVE='\033[38;2;203;166;247m'      # model
C_BLUE='\033[38;2;137;180;250m'       # directory
C_GREEN='\033[38;2;166;227;161m'      # ok / additions
C_PEACH='\033[38;2;250;179;135m'      # warning / dirty git
C_RED='\033[38;2;243;139;168m'        # critical / deletions
C_YELLOW='\033[38;2;249;226;175m'     # mid warning
C_TEAL='\033[38;2;148;226;213m'       # cost
C_SUBTEXT0='\033[38;2;166;173;200m'   # labels, values
C_OVERLAY1='\033[38;2;127;132;156m'   # secondary detail, email
C_OVERLAY0='\033[38;2;108;112;134m'   # separators

# Badge: coloured background with near-black text. White-on-saturated reads as
# glare against Mocha's low-contrast base; crust-on-pastel stays legible.
BG_RED='\033[48;2;243;139;168m'
BG_BLUE='\033[48;2;137;180;250m'
BG_SURFACE='\033[48;2;69;71;90m'
FG_CRUST='\033[38;2;17;17;27m'
FG_SUBTEXT='\033[38;2;166;173;200m'

COLOR_DIM="$C_OVERLAY0"
COLOR_GOOD="$C_GREEN"
COLOR_WARN="$C_YELLOW"
COLOR_BAD="$C_RED"

# ── Helpers ─────────────────────────────────────────────────────────────────

fmt_tokens() {
  # 105432 -> 105.4K ; 1000000 -> 1.0M
  awk -v n="$1" 'BEGIN {
    if (n == "") { printf ""; exit }
    n = n + 0
    if (n >= 1000000)   printf "%.1fM", n / 1000000
    else if (n >= 1000) printf "%.1fK", n / 1000
    else                printf "%d", n
  }'
}

to_epoch() {
  # Accepts epoch seconds, epoch millis, or an ISO-8601 timestamp.
  local v="$1"
  [ -z "$v" ] && return

  if [[ "$v" =~ ^[0-9]+$ ]]; then
    # 13+ digits is milliseconds, not seconds.
    if [ "${#v}" -ge 13 ]; then
      printf '%s' "$((v / 1000))"
    else
      printf '%s' "$v"
    fi
    return
  fi

  local clean="${v%%.*}"
  clean="${clean%Z}"
  clean="${clean%+00:00}"
  date -u -d "$clean" +%s 2>/dev/null && return               # GNU date
  date -j -u -f "%Y-%m-%dT%H:%M:%S" "$clean" +%s 2>/dev/null  # BSD date (macOS)
}

fmt_remaining() {
  # seconds -> "3h38m" under a day, "2d6h" over
  awk -v s="$1" 'BEGIN {
    s = s + 0
    if (s < 0) s = 0
    d = int(s / 86400); s -= d * 86400
    h = int(s / 3600);  s -= h * 3600
    m = int(s / 60)
    if (d > 0) printf "%dd%dh", d, h
    else       printf "%dh%02dm", h, m
  }'
}

pct_color() {
  local p="${1%%.*}"
  if [ -z "$p" ]; then
    printf '%s' "$COLOR_DIM"
  elif [ "$p" -ge 90 ] 2>/dev/null; then
    printf '%s' "$COLOR_BAD"
  elif [ "$p" -ge 70 ] 2>/dev/null; then
    printf '%s' "$COLOR_WARN"
  else
    printf '%s' "$COLOR_GOOD"
  fi
}

rate_segment() {
  # $1 label, $2 used %, $3 reset value, $4 window length in seconds
  local label="$1" used="$2" reset_raw="$3" window="$4"
  local used_fmt color detail=""

  if [ -z "$used" ]; then
    printf "${COLOR_DIM}%s: n/a${RESET}" "$label"
    return
  fi

  used_fmt=$(printf '%.1f' "$used" 2>/dev/null)
  color=$(pct_color "$used_fmt")

  local reset_epoch remaining elapsed_pct
  reset_epoch=$(to_epoch "$reset_raw")
  if [ -n "$reset_epoch" ]; then
    remaining=$((reset_epoch - $(date +%s)))
    [ "$remaining" -lt 0 ] && remaining=0

    elapsed_pct=$(awk -v r="$remaining" -v w="$window" 'BEGIN {
      if (w <= 0) { printf ""; exit }
      p = (w - r) / w * 100
      if (p < 0) p = 0
      if (p > 100) p = 100
      printf "%.0f", p
    }')
    detail=$(printf " ${C_OVERLAY1}%s%% r:%s${RESET}" "$elapsed_pct" "$(fmt_remaining "$remaining")")
  fi

  printf "${C_OVERLAY1}%s${RESET} ${color}%s%%${RESET}%b" "$label" "$used_fmt" "$detail"
}

# ── Profile badge: derived from CLAUDE_CONFIG_DIR, not from any account file ──
case "$CLAUDE_CONFIG_DIR" in
  *work*)     profile_label=" WORK ";     profile_color="${BG_RED}${FG_CRUST}${BOLD}" ;;
  *personal*) profile_label=" PERSONAL "; profile_color="${BG_BLUE}${FG_CRUST}${BOLD}" ;;
  "")         profile_label=" default ";  profile_color="${BG_SURFACE}${FG_SUBTEXT}" ;;
  *)          profile_label=" $(basename "$CLAUDE_CONFIG_DIR") "
              profile_color="${BG_SURFACE}${FG_SUBTEXT}" ;;
esac
profile_badge=$(printf "${profile_color}%s${RESET}" "$profile_label")

# ── Line 1: profile + model + dir + git ─────────────────────────────────────

git_segment=""
if git -C "$cwd" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  fi

  dirty_count=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null | wc -l | tr -d ' ')

  if [ -n "$dirty_count" ] && [ "$dirty_count" -gt 0 ] 2>/dev/null; then
    git_color="$C_PEACH"
    dirty_indicator=" \xE2\x9C\x9A${dirty_count}"
  else
    git_color="$C_GREEN"
    dirty_indicator=""
  fi

  if [ -n "$branch" ]; then
    git_segment=$(printf "  ${git_color}%s%b${RESET}" "$branch" "$dirty_indicator")
  fi
fi

printf "%b ${C_OVERLAY0}[${RESET}${C_MAUVE}%s${RESET}${C_OVERLAY0}]${RESET} ${C_BLUE}${BOLD}%s${RESET}%s\n" \
  "$profile_badge" "$model" "$dir" "$git_segment"

# ── Token counts: fall back to the transcript if the JSON doesn't carry them ─
# Bounded to the last 200 lines so this stays cheap on long sessions. Output is
# summed across those turns; input is taken from the most recent assistant
# message only (summing it would multiply-count the context resent every turn).
if { [ -z "$tok_in" ] || [ -z "$tok_out" ]; } && [ -n "$transcript" ] && [ -f "$transcript" ]; then
  read -r t_in t_out <<<"$(tail -n 200 "$transcript" 2>/dev/null | jq -rs '
    [ .[] | select(type == "object") | .message.usage | select(. != null) ] as $u
    | if ($u | length) == 0 then "" else
        [
          ( $u | last
               | (.input_tokens // 0)
               + (.cache_read_input_tokens // 0)
               + (.cache_creation_input_tokens // 0) ),
          ( $u | map(.output_tokens // 0) | add )
        ] | join(" ")
      end
  ' 2>/dev/null)"
  [ -z "$tok_in" ] && tok_in="$t_in"
  [ -z "$tok_out" ] && tok_out="$t_out"
fi

# ── Account lookup (email + billing type) ───────────────────────────────────
# Claude Code reads config from $CLAUDE_CONFIG_DIR/.claude.json when that
# variable is set, so $HOME/.claude.json may be missing or belong to a different
# profile. Resolve it the same way the CLI does.
if [ -n "$CLAUDE_CONFIG_DIR" ] && [ -f "$CLAUDE_CONFIG_DIR/.claude.json" ]; then
  config_file="$CLAUDE_CONFIG_DIR/.claude.json"
else
  config_file="$HOME/.claude.json"
fi

# Cache key derived from the config path, so profiles never read each other's
# account (otherwise the work email leaks into a personal session for an hour).
cache_slug="${config_file//\//_}"
account_cache="${TMPDIR:-/tmp}/claude-statusline-account${cache_slug}.cache"
cache_ttl=3600
email=""
billing_type=""

if [ -f "$config_file" ]; then
  cache_age=999999
  if [ -f "$account_cache" ]; then
    cache_mtime=$(stat -f %m "$account_cache" 2>/dev/null || stat -c %Y "$account_cache" 2>/dev/null)
    [[ "$cache_mtime" =~ ^[0-9]+$ ]] || cache_mtime=0
    cache_age=$(($(date +%s) - cache_mtime))
  fi

  if [ "$cache_age" -ge "$cache_ttl" ]; then
    account_line=$(jq -r '
      [(.oauthAccount.emailAddress // ""), (.oauthAccount.billingType // "")]
      | join("\u001f")
    ' "$config_file" 2>/dev/null)

    # Only cache a successful lookup — writing an empty result would pin the
    # email to blank for an hour after one transient failure.
    case "$account_line" in
      "" | $'\x1f'*) : ;;
      *) printf '%s\n' "$account_line" >"$account_cache" 2>/dev/null ;;
    esac
  fi

  if [ -f "$account_cache" ]; then
    IFS=$'\x1f' read -r email billing_type <"$account_cache" 2>/dev/null
  fi
fi

# ── Line 2: rate limits, context, tokens, cost, diff ────────────────────────

segments=()

segments+=("$(rate_segment "5h" "$rl_5h" "$rl_5h_reset" 18000)")
segments+=("$(rate_segment "7d" "$rl_7d" "$rl_7d_reset" 604800)")

# Context window
if [ -n "$ctx_pct" ]; then
  ctx_rounded=$(printf '%.0f' "$ctx_pct" 2>/dev/null)
  ctx_color=$(pct_color "$ctx_rounded")
  ctx_detail=""
  if [ -n "$ctx_used" ] && [ -n "$ctx_total" ]; then
    ctx_detail=$(printf " ${C_OVERLAY1}%s/%s${RESET}" \
      "$(fmt_tokens "$ctx_used")" "$(fmt_tokens "$ctx_total")")
  fi
  segments+=("$(printf "${C_OVERLAY1}ctx${RESET} ${ctx_color}%s%%${RESET}%b" "$ctx_rounded" "$ctx_detail")")
else
  segments+=("$(printf "${COLOR_DIM}ctx --${RESET}")")
fi

# Token in/out
if [ -n "$tok_in" ] || [ -n "$tok_out" ]; then
  segments+=("$(printf "${C_OVERLAY1}in${RESET} ${C_SUBTEXT0}%s${RESET} ${C_OVERLAY1}out${RESET} ${C_SUBTEXT0}%s${RESET}" \
    "$(fmt_tokens "${tok_in:-0}")" "$(fmt_tokens "${tok_out:-0}")")")
fi

# Cost (client-side token-based estimate; already an "API-equivalent" figure
# regardless of billing method, so it's used as-is for subscription users too)
cost_val="${cost_usd:-0}"
cost_label=""
lower_billing=$(printf '%s' "$billing_type" | tr '[:upper:]' '[:lower:]')
case "$lower_billing" in
  *subscription*) cost_label=$(printf " ${C_OVERLAY0}api-eq${RESET}") ;;
esac

cost_fmt=$(awk -v c="$cost_val" 'BEGIN {
  if (c < 1) printf "%.4f", c
  else printf "%.2f", c
}' 2>/dev/null)
[ -z "$cost_fmt" ] && cost_fmt="0.0000"

segments+=("$(printf "${C_TEAL}\xE2\x89\x88\$%s${RESET}%b" "$cost_fmt" "$cost_label")")

# Lines added/removed this session
if [ -n "$lines_added" ] || [ -n "$lines_removed" ]; then
  segments+=("$(printf "${C_GREEN}+%s${RESET}${C_OVERLAY0}/${RESET}${C_RED}-%s${RESET}" \
    "${lines_added:-0}" "${lines_removed:-0}")")
fi

if [ "${#segments[@]}" -gt 0 ]; then
  line2=""
  for i in "${!segments[@]}"; do
    if [ "$i" -eq 0 ]; then
      line2="${segments[$i]}"
    else
      line2="${line2} ${C_OVERLAY0}\xE2\x94\x82${RESET} ${segments[$i]}"
    fi
  done
  printf "%b\n" "$line2"
fi

# ── Line 3: account email ───────────────────────────────────────────────────
# Own line, deliberately understated — it's an at-a-glance "which account am I
# on" check, not a metric worth competing with line 2 for attention.
if [ -n "$email" ]; then
  printf "${C_OVERLAY0}\xE2\x86\xB3 %s${RESET}\n" "$email"
fi
