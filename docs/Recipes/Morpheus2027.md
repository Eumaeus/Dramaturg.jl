# Recipe: re-run a text with Morpheus_2027

The Docker Morpheus recipe for each text is unchanged. Use this recipe when you choose to re-run a text with the Julia engine at [Eumaeus/Morpheus_2027](https://github.com/Eumaeus/Morpheus_2027).

Morpheus_2027 writes the six-column TSV that `scripts/initial_cex.jl` and `scripts/update_morphology_dictionary.jl` already consume:

`form_unicode, form_beta, lemma_unicode, lemma_beta, lsj_urn, tag`

It also writes a full TSV with `lexeme_id`, the LSJ URN, and the short meaning. Two-termination adjectives are tagged as adjectives. Verbal adjectives stay tagged with a leading `a`, so the current reader still describes them.

The default profile is `all`: analyses are ranked only as the engine ranks them, and nothing is dropped for dialect. Guessed compounds stay in the output, marked in the full TSV.

## One-time setup

```
git clone https://github.com/Eumaeus/Morpheus_2027.git
export MORPHEUS2027="$PWD/Morpheus_2027"
```

From the Dramaturg checkout, assemble the master morphology dictionary if it is not already in place:

```
cat source-data/morphology/Greek_Morphology_partaa \
    source-data/morphology/Greek_Morphology_partab \
    source-data/morphology/Greek_Morphology_partac \
    > data/morphology/Greek_Morphology.cex
```

## Re-run one text

Copy that text's config, tokenize, then analyze with the Julia engine. `--apply` writes the six-column TSV to the path the downstream scripts already read. Those scripts are otherwise unchanged.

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

Any other text uses the same steps with its own config under `scripts/Configs/`.

Outputs for the text, using Lysias 1 as the example:

- `data/indexes/Oratory/Lysias_1/Lysias_1_morpheus2027.tsv` — six-column TSV
- `data/indexes/Oratory/Lysias_1/Lysias_1_morpheus2027_full.tsv` — full analyses, including `lexeme_id`, LSJ URN, and short meaning
- `data/indexes/Oratory/Lysias_1/Lysias_1_triplets_lemmata.tsv` — the same six columns, after `--apply`

Skip `parse_morpheus.jl` and `align_lemmata.jl` on this path. The Julia engine already links lemmata to LSJ.

## Editorial and lexicon choices

The reader finds an editor's choice only when all six fields match. After a text is re-run, migrate the recorded choices:

```
julia --project="$MORPHEUS2027" scripts/migrate_morpheus2027_choices.jl
```

Migrated editorial files are written under `source-data/edited_morphology_morpheus2027/`. The live indexes under `source-data/edited_morphology/` are left in place, so the Docker path keeps working. Ambiguous and unmatched choices stay in the migrated files and are listed in `source-data/morphology/morpheus2027/choice_migration_leftovers.tsv`.

Point a text's `editor_index_files` at the migrated directory only after you have switched that text to the Julia analyses. User morphology with hand-made lexicon links is migrated to `source-data/morphology/morpheus2027/user_morphology.tsv`. Copy that file into the user morphology directory only for a Julia rebuild, because the current scripts load every TSV in that directory.

## What stays the same

- The Docker recipes under `docs/Recipes/` still run the C Morpheus analyzer.
- Philological choices already recorded for this project are unchanged: two-termination adjectives are adjectives, verbal adjectives keep the LSJ link and the leading `a`, dialect ranking drops nothing when the profile is `all`, and guessed compounds stay.
