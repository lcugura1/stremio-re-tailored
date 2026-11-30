#!/bin/bash
# Installs or updates "Stremio Re-Tailored" for the current user.
/bin/bash "$(dirname "$0")/desktop/install.sh" --reveal
echo
read -n 1 -s -r -p 'Pritisni bilo koju tipku za zatvaranje...'
echo
