#!/usr/bin/env julia
# Add morphology rows for the surface forms that occur in the text.
#
# The vocabulary sent to Morpheus uses presentation forms: elided words are
# expanded and grave accents are written as acute. Editorial choices record the
# surface form of the token, such as δ’ or καὶ. The reader matches all six
# fields, so the master dictionary needs a row for that surface form.
#
# This script copies each presentation-form analysis onto the surface forms that
# the tokenizer maps to it. Existing rows are kept.

using Dramaturg
using BetaReader

function beta_form(s::AbstractString)::String
    safestring = replace(replace(String(s), "ʼ" => "'"), "ʹ" => "'")
    uc_string = unicodeToBeta(safestring)
    cap_string = replace(uc_string, r"([A-Z])([)(\\/=]*)" => s"*\2\1") |> lowercase
    return cap_string
end

function alignment_index(path::String)
    rows = Dict{String,Vector{Vector{String}}}()
    for line in readlines(path)
        isempty(strip(line)) && continue
        fields = String.(split(line, '\t'))
        length(fields) == 6 || continue
        push!(get!(Vector{Vector{String}}, rows, fields[1]), fields)
    end
    return rows
end

function token_surfaces(config)
    tokenized = get_output_path(config, "tokenized")
    presentation = Dramaturg.load_presentation_dict(config)
    pairs = Tuple{String,String}[]
    seen = Set{Tuple{String,String}}()
    for line in Dramaturg.extract_ctsdata_lines(read(tokenized, String))
        occursin('#', line) || continue
        _, surface = split(line, '#'; limit=2)
        surface = strip(surface)
        isempty(surface) && continue
        canon = Dramaturg.get_presentation_form(surface, presentation)
        key = (String(surface), canon)
        key in seen && continue
        push!(seen, key)
        push!(pairs, key)
    end
    return pairs
end

function expand_config(path::String)
    config = TOML.parsefile(path)
    alignment = config["morphology"]["morph_lemmata_alignment"]
    isfile(alignment) || error("Alignment not found: $alignment")
    by_form = alignment_index(alignment)
    existing = Set{NTuple{6,String}}()
    for rows in values(by_form), row in rows
        push!(existing, Tuple(row))
    end

    added = String[]
    for (surface, canon) in token_surfaces(config)
        surface == canon && haskey(by_form, surface) && continue
        source = get(by_form, canon, Vector{String}[])
        isempty(source) && haskey(by_form, surface) && continue
        isempty(source) && continue
        bc = beta_form(surface)
        for row in source
            new = [surface, bc, row[3], row[4], row[5], row[6]]
            key = Tuple(new)
            key in existing && continue
            push!(existing, key)
            push!(added, join(new, '\t'))
        end
    end

    if !isempty(added)
        open(alignment, "a") do io
            for line in added
                println(io, line)
            end
        end
    end
    println(config["input"]["file_name"], ": added $(length(added)) surface-form rows to $alignment")
end

using TOML

root = normpath(joinpath(@__DIR__, ".."))
configs = String[]
for (dir, _, names) in walkdir(joinpath(root, "scripts", "Configs"))
    for name in names
        endswith(name, ".toml") && push!(configs, joinpath(dir, name))
    end
end
for path in sort(configs)
    expand_config(path)
end
