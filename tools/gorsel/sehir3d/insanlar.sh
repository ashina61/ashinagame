#!/bin/bash
# Every picture with people in it: bash v40/insanlar.sh -> r/insan2, r/sav2 ; two at a time
cd "$(dirname "$0")/.."; export DOKU=s/doku1 THR=2 WHO=
printf '%s\n' "savas.py r/sav2 72 er_al" "savas.py r/sav2 72 er_mavi" "savas.py r/sav2 72 er_al_arka" "savas.py r/sav2 72 agir_al" "savas.py r/sav2 72 agir_mavi" "mehter.py r/mehter 72 mehter_al mehter_mavi" "insan.py r/insan2 72 halk halk_kac" "insan.py r/insan2 72 eylem asker isci isgalci" | xargs -P 2 -L 1 bash -c '../b3/bin/python v40/"$@" 2>&1 | grep -i "error" ; echo bitti "$@"' _
