#!/usr/bin/env bash
set -euo pipefail

# ---------- CONFIG ----------
REPO="ScrambledFox/pack-and-whack"
ASSIGNEE=""     # e.g. "youruser" or leave empty
PROJECT_NAME="Pack and Whack" # leave empty to skip project creation
# ---------------------------

gh repo view "$REPO" >/dev/null || { echo "Repo $REPO not accessible via gh."; exit 1; }

echo "==> Creating labels (idempotent)…"
for l in \
 "type:feature" "type:bug" "type:task" "type:docs" "type:balance" \
 "P0-now" "P1-soon" "P2-later" \
 "area:combat" "area:inventory" "area:map" "area:ui" "area:content" "area:audio" "area:build" \
 "S" "M" "L"
do
  gh label create "$l" -R "$REPO" -c "#777777" -d "" 2>/dev/null || true
done

echo "==> Creating milestones W01..W12 (idempotent)…"
for i in $(seq -w 1 12); do
gh api repos/$REPO/milestones --method GET --jq '.[]|.title' | grep -qx "W$i" \
  || { gh api repos/$REPO/milestones --method POST -f title="W$i" -f description="Week $((10#$i))" -f due_on="$(date -u -d "+$((10#$i*7)) days" +%Y-%m-%dT%H:%M:%SZ)"; }
done

Optional: create a basic project
if [[ -n "$PROJECT_NAME" ]]; then
  echo "==> Creating GitHub Project: $PROJECT_NAME (if not exists)…"
  gh project list --owner "$(cut -d/ -f1 <<<"$REPO")" --format json --jq '.[].title' | grep -qx "$PROJECT_NAME" \
    || gh project create --title "$PROJECT_NAME" --owner "$(cut -d/ -f1 <<<"$REPO")"
fi

# Helper to safely lookup milestone number by title
milestone_id () {
  local title="$1"
  gh api repos/$REPO/milestones --method GET --jq ".[] | select(.title==\"$title\") | .number"
}

# DRY issue creator
ci () {
  local title="$1"
  local body="$2"
  local labels="$3"
  local milestone="$4"
  local assignee_flag=()
  [[ -n "$ASSIGNEE" ]] && assignee_flag=(--assignee "$ASSIGNEE")

  # Build repeated --label flags so labels with spaces or multiple labels are handled correctly.
  local label_flags=()
  if [[ -n "$labels" ]]; then
    # iterate words in $labels (labels are expected to be separated by spaces)
    for lbl in $labels; do
      label_flags+=(--label "$lbl")
    done
  fi

  gh issue create -R "$REPO" \
    --title "$title" \
    --body "$body" \
    "${label_flags[@]}" \
    --milestone "$milestone" \
    "${assignee_flag[@]}"
}

echo "==> Creating issues…"

# ---------------------------
# W01 – Pitch → Loop Skeleton
# ---------------------------
ci "Game boot → Title → Run seed" \
"**AC:** Press Start seeds run and loads map.\n**Notes:** One save slot only for MVP." \
"type:feature P0-now area:build S" "W01"

ci "Scene flow: Title ↔ Map ↔ Combat ↔ Results" \
"**AC:** Persist run state across scenes; return to map after results.\n**Test:** Complete 1 combat -> results -> back to map without losing state." \
"type:feature P0-now area:build M" "W01"

ci "Inventory grid UI: drag/rotate basics" \
"**AC:** Drag, rotate (R/bumper), snap & ghosting; no overlap or out-of-bounds.\n**Input:** KB/M + controller D-pad." \
"type:feature P0-now area:inventory M" "W01"

ci "Turn order & basic enemy AI" \
"**AC:** Player then enemies; enemies choose legal target.\n**Preview:** Simple forecast (damage number only)." \
"type:feature P0-now area:combat M" "W01"

ci "Win/Lose detection & return flow" \
"**AC:** Wipe -> Game Over screen; Victory -> rewards stub then back to map." \
"type:feature P0-now area:combat S" "W01"


# ---------------------------
# W02 – Inventory & Items v1
# ---------------------------
ci "Item shapes & collisions" \
"**AC:** Support 1×1, 1×2, 2×2, L-shape; collisions blocked; valid placement only." \
"type:feature P0-now area:inventory M" "W02"

ci "Equip effects pipeline" \
"**AC:** Items can modify damage range, armor, block, status chance via data-driven config." \
"type:feature P0-now area:inventory M" "W02"

ci "Loot drop generator v1" \
"**AC:** Weighted tables by node type; rarity colors; stash vs equip choice." \
"type:feature P0-now area:content M" "W02"

ci "Context actions: inspect / drop / compare" \
"**AC:** Right-click/hold opens contextual menu; compare shows delta." \
"type:feature P1-soon area:ui S" "W02"


# ---------------------------
# W03 – Squad System v1
# ---------------------------
ci "Squad container (max 4) add/remove" \
"**AC:** Add/remove characters at runtime; order preserved." \
"type:feature P0-now area:combat S" "W03"

ci "Roles & base stats (Striker/Guardian/Arcanist/Medic)" \
"**AC:** Distinct presets; visible in tooltip; affects target priority." \
"type:feature P0-now area:combat S" "W03"

ci "Permadeath & item return to stash" \
"**AC:** At 0 HP, unit removed at end of turn; their items move to stash inventory." \
"type:feature P0-now area:combat S" "W03"

ci "Recruit node UI (choose 1 of 2)" \
"**AC:** Two random classes; gold cost; adds to squad if slot available." \
"type:feature P1-soon area:map M" "W03"


# ---------------------------
# W04 – Combat v2 (Statuses & Forecast)
# ---------------------------
ci "Statuses: Bleed, Block, Stun, Vulnerable" \
"**AC:** Each status has icon, stack rules, and turn timing documented in tooltips." \
"type:feature P1-soon area:combat M" "W04"

ci "Intent/forecast icons & damage preview" \
"**AC:** Enemy shows next action; preview reflects current block/armor/status." \
"type:feature P1-soon area:ui M" "W04"


# ---------------------------
# W05 – Procedural Maps v1
# ---------------------------
ci "Node graph gen (3 lanes)" \
"**AC:** Generates combat/shop/camp/recruit/treasure/elite/boss nodes; lane merging allowed." \
"type:feature P1-soon area:map M" "W05"

ci "Travel UI with previews" \
"**AC:** Click/select next node; shows upcoming-type hints." \
"type:feature P1-soon area:map S" "W05"


# ---------------------------
# W06 – Boss 1 & Biome 1 Polish
# ---------------------------
ci "Boss 1: The Hoarder – core mechanics" \
"**AC:** Every 3 turns steals 2 inventory slots; summons adds carrying junk; killing add unlocks 1 slot." \
"type:feature P1-soon area:combat M" "W06"

ci "Boss 1: moveset & telegraphs" \
"**AC:** Clear intent icons, wind-up; recovery of slots on add kill." \
"type:feature P1-soon area:ui S" "W06"

ci "Biome 1 tileset & ambient SFX" \
"**AC:** Cohesive tileset, looped ambience; volume sliders respected." \
"type:task P2-later area:audio S" "W06"


# ---------------------------
# W07 – UX & Onboarding
# ---------------------------
ci "HUD & tooltips (math breakdown)" \
"**AC:** Hover/hold shows breakdown of damage, block, status chances." \
"type:feature P0-now area:ui S" "W07"

ci "Interactive tutorial (3 cards + 1 guided fight)" \
"**AC:** New player can complete a basic fight and equip an item." \
"type:feature P1-soon area:ui M" "W07"

ci "Settings: audio, text scale, keybinds" \
"**AC:** Sliders for SFX/BGM; text 0.8–1.5×; rebind core actions." \
"type:feature P1-soon area:ui S" "W07"


# ---------------------------
# W08 – Content Pass I
# ---------------------------
ci "Items set A (+6 interesting shapes)" \
"**AC:** Add 6 items with L/2×2 quirks that create tradeoffs." \
"type:feature P0-now area:content M" "W08"

ci "Enemies set A (+3) and 1 elite" \
"**AC:** Add 3 enemies with distinct intents; 1 elite variant." \
"type:feature P1-soon area:content M" "W08"

ci "Event nodes (2) with inventory choices" \
"**AC:** Two narrative events that trade slots vs power or stash risk." \
"type:feature P2-later area:content S" "W08"


# ---------------------------
# W09 – Balance & Telemetry
# ---------------------------
ci "Seeded runs & difficulty curve tuning" \
"**AC:** Run length ~30m median; Normal difficulty fair but punishing." \
"type:balance P0-now area:combat M" "W09"

ci "Local run logs (CSV)" \
"**AC:** Write per-run CSV (seed, time, items, deaths) to disk." \
"type:task P1-soon area:build S" "W09"


# ---------------------------
# W10 – Polish & Juice
# ---------------------------
ci "Screen-shake, hit stop, slot snap-FX" \
"**AC:** Impact feedback on hit/crit; subtle shake; satisfying slot snap." \
"type:feature P1-soon area:audio S" "W10"

ci "Audio cues: intents & low HP" \
"**AC:** Short cues for enemy wind-ups; heartbeat/bleep on low HP." \
"type:task P1-soon area:audio S" "W10"


# ---------------------------
# W11 – Build/QA/Marketing
# ---------------------------
ci "CI build (Windows) on main push" \
"**AC:** GitHub Actions produces downloadable artifact; versioned." \
"type:task P0-now area:build M" "W11"

ci "Smoke test checklist" \
"**AC:** Markdown checklist covering boot, map navigate, combat, loot, boss." \
"type:docs P1-soon area:build S" "W11"

ci "Itch page + capsule art + screenshots" \
"**AC:** Short description, 3 screenshots, 1 GIF, control scheme." \
"type:task P1-soon area:build M" "W11"


# ---------------------------
# W12 – Final Content & Release
# ---------------------------
ci "Final balance pass & lock content" \
"**AC:** Numbers frozen; only P0 bug fixes allowed after lock." \
"type:balance P0-now area:combat S" "W12"

ci "Add 2 final items & endings/credits" \
"**AC:** Two flavorful items; simple ending screen; credits roll." \
"type:feature P1-soon area:content S" "W12"

ci "Release build + hotfix checklist" \
"**AC:** Tag + release notes; hotfix branch template ready." \
"type:task P0-now area:build S" "W12"

echo "==> Done! 🎉"
