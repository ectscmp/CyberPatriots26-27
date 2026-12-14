#!/bin/bash
FILE="/etc/login.defs"

if grep -qE '^[[:space:]]*PASS_MIN_DAYS[[:space:]]+' "/etc/login.defs"; then 
	sudo sed -i 's/^[[:space:]]*PASS_MIN_DAYS[[:space:]]+/PASS_MIN_DAYS 7/' "/etc/login.defs"
else
	echo "PASS_MIN_DAYS 7" | sudo tee -a "$FILE" > /dev/null
fi