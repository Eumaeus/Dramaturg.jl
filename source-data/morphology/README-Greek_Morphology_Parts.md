# Greek Morphology Master File

The master dictionary is rebuilt from the Morpheus_2027 alignments. Start from the template, then run each text through `scripts/update_morphology_dictionary.jl`, or use `scripts/rebuild_morpheus2027_readers.sh`.

The earlier master, split into parts, is in `source-data/archive/pre-morpheus2027/morphology/`.

## Reconstituting the archived `Greek_Morphology.cex`

`cat Greek_Morphology_partaa Greek_Morphology_partab Greek_Morphology_partac > Greek_Morphology.cex`

## Splitting `Greek_Morphology.cex`

`split -b 50M Greek_Morphology.cex Greek_Morphology_part`

## Copying it for Use

The scripts, by default, look for `data/morphology/Greek_Morphology.cex`.

Once you've used `cat` to assemble the large file, move it into place.
