# The strongholds of the sea: the Taht, two hisars, two karakols.  bash v40/ozel_ada.sh <game folder>
cd "$(dirname "$0")/.."; export DOKU=s/doku1; B=${BL:-b3/bin/python}; mkdir -p r/adason
for n in "mermer h" "kahve k"; do set -- $n $1; [ -s r/ada/$1_$2.npz ] || v/bin/python v40/arazi.py $1 $2; done
one(){ $B v40/ada.py $1 r/adason/_$1.png px=$2 spp=20 thr=${TH:-2} > r/adason/$1.log 2>&1 && mv r/adason/_$1.png r/adason/$1.png; }
(one mermer_t 1.45; one mermer_k 1.4) & (one guherchile_h 1.4; one mermer_h 1.4; one kahve_k 1.4) & wait
v/bin/python v40/haritaya.py $G ozel; echo tamam
