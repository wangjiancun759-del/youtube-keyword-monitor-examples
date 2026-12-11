#!/usr/bin/env bash
# Run YouTube Keyword Monitor and print one line per video.
# Usage: APIFY_TOKEN=... ./curl.sh
# Needs: curl. jq is optional (used only to format the output).
set -euo pipefail
: "${APIFY_TOKEN:?Set APIFY_TOKEN (Apify Console > Settings > API & Integrations)}"

ACTOR="duongtuanvu1111~youtube-keyword-monitor"

# Starts a run, waits for it to finish (up to 300 s) and returns the dataset items as JSON.
# onlyNew: true would return only videos not returned before (direct API runs share one memory).
curl -sS --fail-with-body -X POST \
  "https://api.apify.com/v2/acts/${ACTOR}/run-sync-get-dataset-items" \
  -H "Authorization: Bearer ${APIFY_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
        "keywords": ["notion", "\"notion ai\""],
        "uploadedWithin": "today",
        "maxResultsPerKeyword": 20,
        "minViews": 0,
        "onlyNew": false
      }' \
  | if command -v jq >/dev/null; then
      jq -r '.[] | if .status == "ok"
        then "\(.publishedText)\t\(.viewCount // "-") views\t\(.channelName // "-")\t\(.title[0:70])\t\(.url)"
        else "ERROR\t\(.keyword)\t\(.error)" end'
    else
      cat
    fi
