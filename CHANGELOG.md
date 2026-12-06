# Changelog

All notable changes to this project are documented here.

## [1.0.0] - 2026-12-06

First packaged release of the phastCons_visualizer toolkit.

### Added
- Unified CLI entry `bin/phastCons_visualizer` with `split`, `extract`, `plot`, `version`, `help` subcommands.
- `phastCons_split.pl`: split genome-wide phastCons wig/bigWig into per-chromosome files.
- `phastCons_extract.pl`: extract flanking phastCons scores for BED regions into `.cns` / `.ave`.
- `phastCons_plot.R` (v1.1.0): profile / heatmap / integrated `both` plot, multi-file overlaid comparison, deepTools-style parameters.
- `examples/run_pipeline.sh` end-to-end workflow and example BED data.
- README and Chinese user manual (`docs/用户手册.md`).

### Changed
- `plot_heatmap()` color-key margins fixed to avoid `figure margins too large` on narrow images.
- `--plot both` outputs a single integrated figure (profile above, heatmap below) with shared x axis.
- Palette lookup is case-insensitive with built-in viridis/magma/plasma/inferno/cividis fallbacks for older R.
- Heatmap region index ticks removed; label configurable via `--heatmap-y-label` and `--heatmap-label-line`.
