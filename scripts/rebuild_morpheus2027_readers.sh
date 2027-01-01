#!/usr/bin/env bash
# Rebuild every text's local morphology, token index, and reader from the
# Morpheus_2027 alignments. Surface forms used by editorial choices are added
# first, then the master dictionary is rebuilt from those alignments alone.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

julia --project=. scripts/expand_surface_forms.jl
julia --project=. scripts/rebuild_master_morphology.jl

mapfile -t CONFIGS < <(find scripts/Configs -name '*.toml' | sort)
for cfg in "${CONFIGS[@]}"; do
  echo "===== $cfg"
  cp "$cfg" scripts/config.toml
  julia --project=. scripts/initial_cex.jl
  julia --project=. scripts/index_morphology_to_tokens.jl
  julia --project=. scripts/generate_html_index.jl
  julia --project=. scripts/generate_html_reader_pages.jl
done

# Leave the working config on the Iliad, matching the previous checkout.
cp scripts/Configs/Homer/config-iliad.toml scripts/config.toml
echo "Rebuilt ${#CONFIGS[@]} texts."
