# Utility Scripts

## `convert_greek_encoding.jl`

To convert a Unicode Greek text to BetaCode:

```
julia --project=. utilities/convert_greek_encoding.jl -i PATH/TO/UNICODE/TEXT.txt -o PATH/TO/BETACODE/TEXT.txt -d beta
```

To convert a BetaCode Greek text to Unicode:

```
julia --project=. utilities/convert_greek_encoding.jl -i PATH/TO/BETACODE/TEXT.txt -o PATH/TO/UNICODE/TEXT.txt -d unicode
```

## `convert_greek_tsv.jl`

Convert a single column in a `.tsv` file to BetaCode or to Unicode:

```
julia --project=. utilities/convert_greek_tsv.jl -i PATH/TO/UNICODE/TSV.tsv -o PATH/TO/BETACODE/TSV -c COLNUM -d beta
```

## `align_lemmata.jl`

## `update_oedipus_lsj_defs.jl`

Replace each `<span class="ot_lsj_def">` in `webapps/Oedipus2020/html/pages` with the current short definition from `source-data/dictionaries/lsj_short_defs.tsv`. Page links use `urn:cite2:hmt:lsj:`; the TSV uses `urn:cite2:hmt:lsj.chicago_md:` for the same entry number.

```
julia utilities/update_oedipus_lsj_defs.jl
```

Add `--dry-run` to report the changes without writing the HTML files.


