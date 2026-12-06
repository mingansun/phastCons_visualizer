#!/usr/bin/env bash
# End-to-end example pipeline for phastCons_visualizer.
# Edit the variables below to match your data, then run: bash run_pipeline.sh
set -euo pipefail

BIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/../bin" && pwd)"
DATA="$(cd "$(dirname "${BASH_SOURCE[0]}")/data" && pwd)"

PHASTCONS="hg38.phastCons30way.bw"   # UCSC phastCons wig/bigWig file
REGIONS="$DATA/example_regions.bed"  # BED file of genomic regions
PREFIX="demo"                       # output prefix
FLANK=5000                          # flanking length on each side (bp)

echo "== Step 1/3: split phastCons by chromosome =="
perl "$BIN/phastCons_split.pl" --outdir phastCons.hg38 "$PHASTCONS"

echo "== Step 2/3: extract flanking scores =="
perl "$BIN/phastCons_extract.pl" --flank "$FLANK" --prefix "$PREFIX" \
     "$REGIONS" phastCons.hg38

echo "== Step 3/3: visualize =="
# average profile
Rscript "$BIN/phastCons_plot.R" -i "$PREFIX.cns" -p profile \
        -o "$PREFIX.profile.pdf" --y-min 0 --y-max 0.25 --smooth-window 25

# heatmap sorted by mean signal
Rscript "$BIN/phastCons_plot.R" -i "$PREFIX.cns" -p heatmap \
        -o "$PREFIX.heatmap.png" --sort-regions mean --min 0 --max 1 \
        --width 5 --height 10 --heatmap-y-label Regions

# integrated figure: profile above, heatmap below
Rscript "$BIN/phastCons_plot.R" -i "$PREFIX.cns" -p both \
        -o "$PREFIX.both.png" --y-min 0 --y-max 0.25 \
        --width 5 --height 12 --sort-regions mean --profile-height 0.6

echo "== Done. Outputs: $PREFIX.cns, $PREFIX.ave, $PREFIX.* figures =="
