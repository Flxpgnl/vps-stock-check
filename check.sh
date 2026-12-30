#!/usr/bin/env bash
# Opens a GitHub issue when OVHcloud's VPS-3 2027 is in stock with Linux.
# An issue keeps the label "in-stock" until that location sells out, so each restock alerts once.
set -euo pipefail

PLAN=vps-2027-model3
OWNER=${GITHUB_REPOSITORY_OWNER}
EU_API="https://eu.api.ovh.com/1.0/vps/order/rule/datacenter?ovhSubsidiary=FR&planCode=$PLAN"
US_API="https://api.us.ovhcloud.com/1.0/vps/order/rule/datacenter?ovhSubsidiary=US&planCode=$PLAN"
EU_ORDER="https://www.ovhcloud.com/fr/vps/configurator/?planCode=$PLAN"
US_ORDER="https://us.ovhcloud.com/vps/configurator/?os=option-linux&planCode=$PLAN"

city() {
  case $1 in
    GRA) echo "Gravelines, France" ;; EU-WEST-RBX) echo "Roubaix, France" ;; SBG) echo "Strasbourg, France" ;;
    DE) echo "Limburg, Germany" ;; EU-SOUTH-MIL) echo "Milan, Italy" ;; WAW) echo "Warsaw, Poland" ;;
    UK) echo "London, United Kingdom" ;; BHS) echo "Beauharnois, Canada" ;; SGP) echo "Singapore" ;;
    SYD) echo "Sydney, Australia" ;; YNM) echo "Mumbai, India" ;;
    US-EAST-VA) echo "Virginia, United States" ;; US-WEST-OR) echo "Oregon, United States" ;; *) echo "$1" ;;
  esac
}

fetch() { curl -fsS --max-time 20 --retry 4 --retry-delay 20 --retry-all-errors "$1"; }

open_with_label() { gh issue list --state open --label "$1" --limit 100 --json number,title; }

check() { # name, stock address, order link
  local json codes open
  if ! json=$(fetch "$2") || ! jq -e '.datacenters | length > 0 and all(.[]; has("linuxStatus"))' <<<"$json" >/dev/null; then
    echo "$1: stock could not be read"
    if [ "$(open_with_label "broken-$1" | jq length)" = 0 ]; then
      gh issue create --title "VPS-3 stock check is not working ($1)" --label "broken-$1" \
        --body "@$OWNER OVHcloud's stock data could not be read. The check keeps trying."
    fi
    return
  fi
  open_with_label "broken-$1" | jq -r '.[].number' | while read -r n; do gh issue edit "$n" --remove-label "broken-$1"; done

  jq -r '.datacenters[] | "\(.datacenter): \(.linuxStatus)"' <<<"$json"
  codes=$(jq -r '.datacenters[] | select(.linuxStatus | startswith("out-of-stock") | not) | .datacenter' <<<"$json")
  open=$(open_with_label "in-stock-$1")

  for code in $codes; do
    if ! jq -e --arg c "[$code]" 'any(.[]; .title | endswith($c))' <<<"$open" >/dev/null; then
      gh issue create --title "OVHcloud VPS-3 in stock with Linux: $(city "$code") [$code]" --label "in-stock-$1" \
        --body "@$OWNER **[Order the VPS-3 now]($3)**

Check that VPS-3 and Ubuntu or Debian are selected. Location: $(city "$code")."
    fi
  done

  # Sold out: remove the label, which sends no email, so that the next restock alerts again.
  jq -r '.[] | "\(.number) \(.title | capture("\\[(?<c>[^\\]]+)\\]$").c)"' <<<"$open" | while read -r n code; do
    grep -qxF "$code" <<<"$codes" || gh issue edit "$n" --remove-label "in-stock-$1"
  done
}

for l in in-stock-eu in-stock-us broken-eu broken-us; do gh label create "$l" --force >/dev/null; done

if [ "${TEST:-false}" = true ]; then
  gh issue create --title "TEST - OVHcloud VPS-3 stock alert" --body "@$OWNER This is a test. A real alert links here: **[order page]($EU_ORDER)**"
fi
check eu "$EU_API" "$EU_ORDER"
check us "$US_API" "$US_ORDER"
