#!/bin/bash
cd "$(dirname "$0")/.."; export DOKU=s/doku1; mkdir -p r/gorev; for n in ${@:-0 1 2 3 4 5 6}; do [ -f r/gorev/z$n ] || until v/bin/python v40/zemin.py $n && touch r/gorev/z$n; do sleep 20; done; done
