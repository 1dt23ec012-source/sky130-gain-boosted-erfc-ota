#!/bin/bash
OUT="drc_summary_out.txt"
echo "=== Working Dir: $(pwd) ===" > "$OUT"

FILES=$(find . -maxdepth 4 -type f \( \
  -name "*.drc.summary" -o -name "*.sum" -o -name "*.rep" -o -name "*.err" -o -name "*drc*.rpt" \
  \) 2>/dev/null | xargs -r ls -1t | head -n 5)

if [ -z "$FILES" ]; then
  echo "No DRC summary files found in $(pwd)." >> "$OUT"
else
  echo "Newest DRC files found:" >> "$OUT"
  echo "$FILES" >> "$OUT"
  LATEST=$(echo "$FILES" | head -n 1)
  echo -e "\n=== Non-zero rules from: $LATEST ===" >> "$OUT"
  grep -Ei "RULECHECK|Total Result|TOTAL|Summary|ERROR|WARN|VIOLATION" "$LATEST" \
    | grep -Ev "Result[[:space:]]+0([[:space:]]|$|\()" \
    | head -n 200 >> "$OUT"
  echo -e "\n=== Tail of $LATEST ===" >> "$OUT"
  tail -n 50 "$LATEST" >> "$OUT"
fi

cat "$OUT"
echo "--------------------------------------"
echo "Saved to: $(pwd)/$OUT"
