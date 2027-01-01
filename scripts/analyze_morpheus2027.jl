#!/usr/bin/env julia
# Analyze the current text with Morpheus_2027 and write Dramaturg's six-column TSV.
#
#   julia --project=. scripts/analyze_morpheus2027.jl
#   julia --project=. scripts/analyze_morpheus2027.jl --apply
#
# --apply also copies the six-column file onto morphology.morph_lemmata_alignment,
# which the unmodified downstream scripts already read.
#
# The Julia engine is found from MORPHEUS2027, then [morpheus2027].home, then a
# sibling checkout named Morpheus_2027. The legacy Docker Morpheus path is unchanged.

using Dramaturg
using TOML

function dramaturg_root()
    return normpath(joinpath(@__DIR__, ".."))
end

function resolve_home(config::Dict)::String
    candidates = String[]
    env = get(ENV, "MORPHEUS2027", "")
    isempty(env) || push!(candidates, env)
    section = get(config, "morpheus2027", Dict())
    home = string(get(section, "home", ""))
    isempty(home) || push!(candidates, home)
    push!(candidates, joinpath(dirname(dramaturg_root()), "Morpheus_2027"))
    push!(candidates, joinpath(dramaturg_root(), "Morpheus_2027"))
    for c in candidates
        path = isabspath(c) ? c : joinpath(dramaturg_root(), c)
        isfile(joinpath(path, "Project.toml")) && isfile(joinpath(path, "bin", "analyze.jl")) && return abspath(path)
    end
    error("Morpheus_2027 not found. Clone https://github.com/Eumaeus/Morpheus_2027 and set MORPHEUS2027 to that checkout.")
end

function output_paths(config::Dict)
    section = get(config, "morpheus2027", Dict())
    indexes = joinpath(config["processing"]["data_root"], config["processing"]["indexes_dir"])
    name = config["input"]["file_name"]
    dramaturg = string(get(section, "dramaturg_output", joinpath(indexes, name * "_morpheus2027.tsv")))
    full = string(get(section, "full_output", joinpath(indexes, name * "_morpheus2027_full.tsv")))
    return dramaturg, full
end

function main()
    apply = "--apply" in ARGS
    config = read_config()
    println("Loaded config for text: ", config["input"]["text_urn"])

    home = resolve_home(config)
    section = get(config, "morpheus2027", Dict())
    profile = string(get(section, "profile", "all"))
    vocab = get_output_path(config, "vocabulary_unicode")
    isfile(vocab) || error("Unicode vocabulary not found: $vocab. Run scripts/tokenize_cex.jl first.")

    dramaturg_out, full_out = output_paths(config)
    mkpath(dirname(dramaturg_out))
    mkpath(dirname(full_out))

    println("Morpheus_2027: $home")
    println("Profile: $profile")
    println("Vocabulary: $vocab")
    println("Six-column TSV: $dramaturg_out")
    println("Full TSV: $full_out")

    cmd = `$(Base.julia_cmd()) --project=$home $(joinpath(home, "bin", "analyze.jl")) --file $vocab --profile $profile --dramaturg $dramaturg_out --full $full_out`
    run(cmd)

    if apply
        alignment = config["morphology"]["morph_lemmata_alignment"]
        mkpath(dirname(alignment))
        cp(dramaturg_out, alignment; force=true)
        println("Copied six-column TSV to $alignment for the downstream scripts.")
    else
        println("Downstream scripts still read $(config["morphology"]["morph_lemmata_alignment"]).")
        println("Re-run with --apply when this text should use the Julia analyses.")
    end
end

main()
