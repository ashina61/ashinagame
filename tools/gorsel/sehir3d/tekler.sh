#!/bin/bash
# Every building at levels 13, 6 and 1, and the same turned straight for the harbour
cd "$(dirname "$0")/.."; for l in 13 6 1; do bash v40/hepsi.sh $l r/tek$l ${1:-16} 512; done
D=$(ls r/tek1 | sed 's/.png//' | grep -vE "^(divan|surlar|korsan_kalesi|tersane|iskele)$" | tr '\n' ' '); for l in 1 6 13; do bash v40/hepsi.sh $l r/lim$l ${1:-16} 512 liman=1 "$D"; done; echo bitti
