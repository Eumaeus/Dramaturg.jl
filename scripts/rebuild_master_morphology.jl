#!/usr/bin/env julia
# Rebuild the master morphology dictionary from the current alignments and
# the hand morphology. The previous master is not used, so old parsings are
# not kept beside the new analyses.

using Dates
using BetaReader
include("../src/morphology.jl")

const ROOT = normpath(joinpath(@__DIR__, ".."))
const TEMPLATE = joinpath(ROOT, "source-data", "morphology", "Greek_Morphology_template.cex")
const MASTER = joinpath(ROOT, "data", "morphology", "Greek_Morphology.cex")
const USER = joinpath(ROOT, "source-data", "morphology", "user-generated", "user_morphology.tsv")

function alignment_files()
    files = String[]
    root = joinpath(ROOT, "data", "indexes")
    for (dir, _, names) in walkdir(root)
        for name in names
            endswith(name, "_triplets_lemmata.tsv") && push!(files, joinpath(dir, name))
        end
    end
    return sort(files)
end

function add_rows!(rows, seen, path)
    isfile(path) || return
    for line in readlines(path)
        stripped = strip(line)
        isempty(stripped) && continue
        fields = split(stripped, '\t')
        length(fields) == 6 || continue
        key = (String(strip(fields[1])), String(strip(fields[3])), String(strip(fields[5])), String(strip(fields[6])))
        key in seen && continue
        push!(seen, key)
        push!(rows, String.(strip.(fields)))
    end
end

rows = Vector{String}[]
seen = Set{NTuple{4,String}}()
for path in alignment_files()
    add_rows!(rows, seen, path)
end
add_rows!(rows, seen, USER)

base_time = Dates.format(Dates.now(Dates.UTC), "yyyymmddTHHMMSS")
mkpath(dirname(MASTER))
open(MASTER, "w") do io
    write(io, read(TEMPLATE, String))
    endswith(read(TEMPLATE, String), "\n") || println(io)
    for (idx, fields) in enumerate(rows)
        uc_form, bc_form, uc_lemma, bc_lemma, lsj, pos = fields
        desc = describe_pos(bc_form, bc_lemma, pos; markdown=true) * ". See `$lsj`."
        object_id = base_time * lpad(string(idx), 6, '0')
        full_urn = "urn:cite2:fufolio:greekmorph.2026a:" * object_id
        println(io, join([full_urn, desc, uc_form, bc_form, uc_lemma, bc_lemma, lsj, pos], "#"))
    end
end
println("Wrote $(length(rows)) morphological forms to $MASTER")
