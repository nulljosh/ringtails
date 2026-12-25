#!/bin/sh
# Reads what --demo printed and fails if the game stood still: sh appstore/clock_moved.sh LOG
grep -oE "DEMO [0-9.]+" "$1" | awk '{n++; if (n == 1) a = $2; b = $2} END {print "clock went from " a " to " b " in " n " lines"; exit !(n > 1 && b > a + 1)}'
