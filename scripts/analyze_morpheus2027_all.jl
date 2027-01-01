#!/usr/bin/env julia
# Analyze every Dramaturg text with Morpheus_2027, loading the lexicon once.
#
#   MORPHEUS2027=/path/to/Morpheus_2027 \
#     julia --project=$MORPHEUS2027 scripts/analyze_morpheus2027_all.jl
#
# Writes the six-column TSV and the full TSV for each text, then copies the
# six-column file onto the alignment path the downstream scripts already read.

using Morpheus2027
using TOML

const ROOT = normpath(joinpath(@__DIR__, ".."))

function config_paths()
    paths = String[]
    root = joinpath(ROOT, "scripts", "Configs")
    for (dir, _, names) in walkdir(root)
        for name in names
            endswith(name, ".toml") && push!(paths, joinpath(dir, name))
        end
    end
    return sort(paths)
end

function vocab_path(config)
    text_id = split(config["input"]["text_urn"], ':')[end]
    text_id = replace(text_id, r"[^a-zA-Z0-9]" => "_")
    isempty(text_id) && (text_id = splitext(basename(config["input"]["file_name"]))[1])
    return joinpath(
        ROOT,
        config["processing"]["data_root"],
        config["processing"]["vocabulary_dir"],
        text_id * config["processing"]["vocabulary_unicode_suffix"],
    )
end

function main()
    profile_name = "all"
    println("Loading Morpheus_2027 lexicon…")
    A = Analyzer(load_lexicon())
    prof = profile(profile_name)
    configs = config_paths()
    println("Texts: $(length(configs)); profile: $profile_name")

    for path in configs
        config = TOML.parsefile(path)
        name = config["input"]["file_name"]
        vocab = vocab_path(config)
        isfile(vocab) || error("Unicode vocabulary not found for $name: $vocab")
        words = filter(w -> !isempty(w) && w != "form", strip.(readlines(vocab)))
        indexes = joinpath(ROOT, config["processing"]["data_root"], config["processing"]["indexes_dir"])
        dramaturg_out = joinpath(indexes, name * "_morpheus2027.tsv")
        full_out = joinpath(indexes, name * "_morpheus2027_full.tsv")
        alignment = joinpath(ROOT, config["morphology"]["morph_lemmata_alignment"])
        mkpath(indexes)
        mkpath(dirname(alignment))

        println("== $name ($(length(words)) forms)")
        result = write_dramaturg(dramaturg_out, A, words; profile=prof)
        analyses = analyze_all(A, words; profile=prof)
        open(full_out, "w") do io
            write_full(io, Analysis[])
            foreach(rows -> write_full(io, rows; header=false), analyses)
        end
        write(dramaturg_out * ".unanalyzed", join(result.unanalyzed, '\n') * (isempty(result.unanalyzed) ? "" : "\n"))
        cp(dramaturg_out, alignment; force=true)
        println("   $(result.rows) rows; $(length(result.unanalyzed)) unanalyzed; copied to $alignment")
    end
end

main()
