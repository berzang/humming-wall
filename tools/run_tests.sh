#!/bin/bash
# Runs the automatic tests side by side (Linux). Usage: tools/run_tests.sh [test ...]
# Each test gets its own save folder, so they cannot disturb each other or the player's save.
GODOT=${GODOT:-~/Godot/Godot_v4.8-stable_linux_x86_64/Godot_v4.8-stable_linux.x86_64}
PROJ=$(cd "$(dirname "$0")/.." && pwd)
OUT=$(mktemp -d)
TESTS=("$@")
[ ${#TESTS[@]} -eq 0 ] && TESTS=(rooms_test draw_test smoke_test tutorial_test game_test boss_test final_test menu_test story_test ride_test pad_test save_test bow_test first_part_test second_part_test third_part_test language_test fit_test solid_test power_test control_test playthrough:reach:{1..14}/14 playthrough:mini:{bram,beacon} playthrough:full)
"$GODOT" --headless --path "$PROJ" --import > "$OUT/import.log" 2>&1
grep -E "^\s*(SCRIPT )?ERROR" "$OUT/import.log" | head -5
run() {
	local file=${1%%:*} mode=${1#*:} log="$OUT/${1//[:\/]/_}.log"
	local args=(--headless --path "$PROJ" -s "res://tests/$file.gd")
	[[ "$file" = final_test || "$file" = story_test || "$file" = boss_test || "$file" = ride_test || "$file" = bow_test || "$file" = first_part_test || "$file" = control_test || "$file" = second_part_test || "$file" = third_part_test || "$file" = fit_test || "$file" = solid_test || "$file" = power_test ]] && args=(--fixed-fps 60 "${args[@]}")
	[ "$mode" != "$file" ] && args=(--fixed-fps 60 "${args[@]}" -- "$mode")
	XDG_DATA_HOME="$OUT/data_${1//[:\/]/_}" timeout "${LIMIT:-300}" "$GODOT" "${args[@]}" > "$log" 2>&1
	[ $? -eq 124 ] && echo "TIMEOUT" >> "$log"
	local result; result=$(grep -hE 'SONUC|TIMEOUT' "$log" | tail -1)
	grep -qE 'SCRIPT ERROR|Parse Error' "$log" && result="SONUC: BASARISIZ (script error)"  # a broken script is never a pass
	echo "$1: $result"
	grep -E '\[HATA\]|SCRIPT ERROR|Parse Error|^\s*ERROR:' "$log" | sort | uniq -c | head -8
}
for t in "${TESTS[@]}"; do run "$t" & done
wait
echo "Logs: $OUT"
