# The four great islands at full size, two at a time; then the eight of the world map and the models.
cd "$(dirname "$0")/.."; export DOKU=s/doku1; mkdir -p r/adason; B=${BL:-b3/bin/python}
one(){ [ -s r/adason/$1.png ] || $B v40/ada.py $1 r/adason/_$1.png px=$2 spp=$3 thr=2 > r/adason/$1.log 2>&1 && [ -s r/adason/_$1.png ] && mv r/adason/_$1.png r/adason/$1.png; }
(one mermer 1.31 10; one cini 1.31 10; for g in mermer_a kahve_a cini_a guherchile_a; do one $g 1.1 24; done) & (one kahve 1.31 10; one guherchile 1.31 10; for g in mermer_b kahve_b cini_b guherchile_b; do one $g 1.1 24; done) & wait; echo tamam
