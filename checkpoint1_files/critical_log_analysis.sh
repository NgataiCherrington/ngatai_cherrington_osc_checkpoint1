#!/bin/bash

INPUT="sys_log.txt"
OUTPUT="top10_critical.txt"

# Check for input
if [ ! -f "$INPUT" ]; then
	echo "Log file $INPUT not found"
	exit 1
fi

grep -iE "ERROR|CRITICAL|FAIL" "$INPUT" \
	| cut -d ':' -f4- \
	| awk '{ for (i=1; i<=NF; i++) print $i }' \
	| tr -d '[:punct:]' \
	| tr '[:upper:]' '[:lower:]' \
	| sort \
	| uniq -c \
	| sort -nr \
	| head -10 \
	> "$OUTPUT"
# Display the result
echo "Top 10 critical tokens saved to output: $OUTPUT"
cat "$OUTPUT"
