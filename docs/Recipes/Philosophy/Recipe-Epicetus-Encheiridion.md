# Recipe: Epictetus Encheiridion

Using `scripts/Configs/Philosophy/config-epictetus-encheiridion.toml` as a starting point.

cd PATH/TO/Dramaturg/

[Start Docker]

cp scripts/Configs/Philosophy/config-epictetus-encheiridion.toml scripts/config.toml

julia --project=. scripts/tokenize_cex.jl

cp data/vocabulary/Philosophy/Epictetus_Encheiridion/Epictetus_Encheiridion_beta_vocabulary.txt morph/source-data/words.txt

docker run --platform linux/amd64 -v /Users/cblackwell/cite/grok/Dramaturg/morph:/morpheus/morph -it perseidsproject/morpheus /bin/bash

[In the Docker VM terminal] 

MORPHLIB=stemlib bin/cruncher -S < morph/source-data/words.txt > morph/output/epictetus-encheiridion-analysis.txt 2> morph/output/epictetus-encheiridion-errors.log

exit


MORPHLIB=stemlib bin/cruncher -S < morph/source-data/words.txt > morph/output/epictetus-encheiridion-analysis.txt 2> morph/output/epictetus-encheiridion-errors.log

exit

[Back in the host computer]

julia --project=. scripts/parse_morpheus.jl

julia --project=. scripts/align_lemmata.jl

julia --project=. scripts/initial_cex.jl

julia --project=. scripts/update_morphology_dictionary.jl

julia --project=. scripts/index_morphology_to_tokens.jl

cp scripts/Configs/Philosophy/config-epictetus-encheiridion.toml scripts/config.toml

julia --project=. scripts/generate_html_index.jl

julia --project=. scripts/generate_html_reader_pages.jl

## Julia Morpheus

This text is rebuilt with Morpheus_2027. Follow `docs/Recipes/Morpheus2027.md` and use this text's config. The Docker steps above are the archived procedure; the earlier parsings are in `source-data/archive/pre-morpheus2027/`.
