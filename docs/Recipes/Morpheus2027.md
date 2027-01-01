# Recipe: rebuild a text with Morpheus_2027

The texts are rebuilt from the Julia Morpheus at [Eumaeus/Morpheus_2027](https://github.com/Eumaeus/Morpheus_2027). The earlier Morpheus parsings, editorial files, and master dictionary are kept in `source-data/archive/pre-morpheus2027/`.

Morpheus_2027 writes the six-column TSV that `scripts/initial_cex.jl` and `scripts/update_morphology_dictionary.jl` already consume:

`form_unicode, form_beta, lemma_unicode, lemma_beta, lsj_urn, tag`

It also writes a full TSV with `lexeme_id`, the LSJ URN, and the short meaning. Two-termination adjectives are tagged as adjectives. Verbal adjectives stay tagged with a leading `a`, so the current reader still describes them.

The default profile is `all`: analyses are ranked only as the engine ranks them, and nothing is dropped for dialect. Guessed compounds stay in the output, marked in the full TSV.

The master dictionary is rebuilt from these analyses. Earlier Morpheus parsings are not appended beside them.

## One-time setup

```
git clone https://github.com/Eumaeus/Morpheus_2027.git
export MORPHEUS2027="$PWD/Morpheus_2027"
```

## Rebuild one text

Copy that text's config, tokenize, then analyze with the Julia engine. `--apply` writes the six-column TSV to the path the downstream scripts already read. Those scripts are otherwise unchanged.

Start the master dictionary from the template when the rebuild should contain only the new analyses:

```
cp source-data/morphology/Greek_Morphology_template.cex data/morphology/Greek_Morphology.cex
```

Lysias 1:

```
cp scripts/Configs/Oratory/config-lysias-1.toml scripts/config.toml
julia --project=. scripts/tokenize_cex.jl
julia --project=. scripts/analyze_morpheus2027.jl --apply
julia --project=. scripts/initial_cex.jl
julia --project=. scripts/update_morphology_dictionary.jl
julia --project=. scripts/index_morphology_to_tokens.jl
julia --project=. scripts/generate_html_index.jl
julia --project=. scripts/generate_html_reader_pages.jl
```

Any other text uses the same steps with its own config under `scripts/Configs/`. To analyze every text in one pass, loading the lexicon once:

```
julia --project="$MORPHEUS2027" scripts/analyze_morpheus2027_all.jl
bash scripts/rebuild_morpheus2027_readers.sh
```

`scripts/rebuild_morpheus2027_readers.sh` copies each presentation-form analysis onto the surface forms in the text, rebuilds the master from those alignments and the hand morphology, then builds every reader. The surface-form rows are needed because editorial choices record the token as it stands in the text, such as `δ’` or `καὶ`.

Outputs for the text, using Lysias 1 as the example:

- `data/indexes/Oratory/Lysias_1/Lysias_1_morpheus2027.tsv` — six-column TSV
- `data/indexes/Oratory/Lysias_1/Lysias_1_morpheus2027_full.tsv` — full analyses, including `lexeme_id`, LSJ URN, and short meaning
- `data/indexes/Oratory/Lysias_1/Lysias_1_triplets_lemmata.tsv` — the same six columns, after `--apply`

Skip `parse_morpheus.jl` and `align_lemmata.jl` on this path. The Julia engine already links lemmata to LSJ.

## Editorial and lexicon choices

Each config's `editor_index_files` points at the migrated directory under `source-data/edited_morphology_morpheus2027/`. The reader finds an editor's choice only when all six fields match.

To migrate the archived choices again:

```
julia --project="$MORPHEUS2027" scripts/migrate_morpheus2027_choices.jl
```

The migration reads `source-data/edited_morphology/` when that directory is present, and otherwise reads the archive. Links to `urn:cite2:fu:greeklex.md:` are kept. Those URNs name words, mostly proper names, that are not in LSJ. Their entries are in `source-data/dictionaries/lsj_short_defs.tsv`. Ambiguous and unmatched choices stay in the migrated files and are listed in `source-data/morphology/morpheus2027/choice_migration_leftovers.tsv`.

Hand morphology, including the greeklex links, is `source-data/morphology/user-generated/user_morphology.tsv`.

## What stays the same

Philological choices already recorded for this project are unchanged: two-termination adjectives are adjectives, verbal adjectives keep the LSJ link and the leading `a`, dialect ranking drops nothing when the profile is `all`, and guessed compounds stay.
