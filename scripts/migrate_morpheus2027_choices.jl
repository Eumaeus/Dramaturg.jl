#!/usr/bin/env julia
# Migrate editorial morphology and user lexicon choices onto Morpheus_2027 analyses.
#
# Run from the Dramaturg root, with the Morpheus_2027 project:
#
#   MORPHEUS2027=/path/to/Morpheus_2027 \
#     julia --project=$MORPHEUS2027 scripts/migrate_morpheus2027_choices.jl
#
# Unique matches are written beside the originals. Ambiguous and unmatched
# choices are kept in the migrated files and listed for an editor. Nothing is dropped.
#
# Matching follows Morpheus_2027's carry_over rules:
#   1. exact six-column match
#   2. otherwise same LSJ URN, same Morpheus lemma or alias, compatible tag
#   3. ties broken by a homograph number kept on the Unicode lemma, then by the old part of speech
# A missing degree on the old tag may match a new comparative or superlative.
# Links to urn:cite2:fu:greeklex.md: are kept. Those URNs are not in LSJ; the
# short meaning lives only in lsj_short_defs.tsv. The morphology may be mapped
# onto a unique new analysis, but the greeklex URN itself is not replaced.

using Morpheus2027
using Morpheus2027: lemma_key

const ROOT = normpath(joinpath(@__DIR__, ".."))

legacy_tag_match(old::AbstractString, new::AbstractString) = begin
    (length(old) == 9 && length(new) == 9) || return false
    (old[1] == 'v') == (new[1] == 'v') || return false
    for i in 2:9
        o, n = old[i], new[i]
        o == n && continue
        i == 2 && o == '-' && old[1] != 'v' && continue
        # Dramaturg often omitted degree. New tags mark comparative `c` and superlative `s`.
        i == 9 && o == '-' && n in ('c', 's') && continue
        return false
    end
    return true
end

homograph(s::AbstractString) = (m = match(r"[0-9]+$", s); m === nothing ? "" : String(m.match))
legacy_lemma(s::AbstractString) = lemma_key(replace(s, r"%?[0-9]+$" => ""))

struct Choice
    source::String
    line::Int
    prefix::Vector{String}   # token URN, or empty for a morphology row
    fields::Vector{String}   # the six Dramaturg columns
end

struct Migrated
    status::String           # exact, mapped, ambiguous, missing
    fields::Vector{String}   # six columns to keep
    lexeme_id::String
    short_meaning::String
    detail::String
end

function read_choices(path::String, kind::Symbol)::Vector{Choice}
    rows = Choice[]
    for (i, raw) in enumerate(readlines(path))
        line = strip(raw)
        isempty(line) && continue
        startswith(line, "urn:cts:") || kind == :morph || continue
        parts = String.(split(line, '\t'))
        if kind == :editorial
            length(parts) >= 7 || continue
            push!(rows, Choice(path, i, [parts[1]], parts[2:7]))
        else
            length(parts) == 6 || continue
            push!(rows, Choice(path, i, String[], parts))
        end
    end
    return rows
end

function six_of(a, token::AbstractString, urn::AbstractString, tag::AbstractString)
    rows = dramaturg_rows(token, [a]; keep_unlinked=true)
    for r in rows
        r[5] == urn && r[6] == tag && return r
    end
    return nothing
end

function meaning_of(a, urn::AbstractString)::String
    isempty(a.urns) && return ""
    for (i, u) in enumerate(a.urns)
        u == urn || continue
        i <= length(a.short_meanings) && return a.short_meanings[i]
    end
    return isempty(a.short_meanings) ? "" : a.short_meanings[1]
end

const GREEKLEX_PREFIX = "urn:cite2:fu:greeklex.md:"

function load_greeklex_urns(path::String)::Set{String}
    urns = Set{String}()
    isfile(path) || return urns
    for line in readlines(path)
        startswith(line, GREEKLEX_PREFIX) || continue
        push!(urns, String(split(line, '\t')[1]))
    end
    return urns
end

function greeklex_row(token::AbstractString, analysis, tag::AbstractString, urn::AbstractString)
    rows = dramaturg_rows(token, [analysis]; keep_unlinked=true)
    for r in rows
        r[6] == tag || continue
        mapped = copy(r)
        mapped[5] = String(urn)
        # Keep the recorded tag. A greeklex link is an editorial lexicon choice,
        # and the hand tag may differ from the analyzer, as with Πηληϊάδης.
        return mapped
    end
    return nothing
end

function classify_greeklex(fields::Vector{String}, analyses, known::Set{String})::Migrated
    urn = fields[5]
    if !(urn in known)
        return Migrated("missing", fields, "", "", "greeklex URN is not in lsj_short_defs.tsv")
    end
    token = fields[1]
    lk = legacy_lemma(fields[4])
    hits = Dict{Tuple{String,String},Any}()
    numbered = Dict{Tuple{String,String},Any}()
    loose = Dict{Tuple{String,String},Any}()
    num = homograph(fields[3])
    for a in analyses
        ks = [k for k in (a.key, a.aliases...) if legacy_lemma(k) == lk]
        lemma_ok = !isempty(ks)
        for t in postags(a)
            legacy_tag_match(fields[6], t) || continue
            row = greeklex_row(token, a, t, urn)
            row === nothing && continue
            loose[(a.lexeme_id, t)] = (a, row)
            lemma_ok || continue
            hits[(a.lexeme_id, t)] = (a, row)
            !isempty(num) && any(k -> homograph(k) == num, ks) && (numbered[(a.lexeme_id, t)] = (a, row))
        end
    end
    isempty(numbered) || (hits = numbered)
    isempty(hits) && length(loose) == 1 && (hits = loose)
    if length(hits) > 1
        same = Dict(k => v for (k, v) in hits if k[2][1] == fields[6][1])
        isempty(same) || (hits = same)
    end
    if length(hits) == 1
        a, row = first(values(hits))
        row[6] = fields[6]
        return Migrated("mapped", row, a.lexeme_id, "", "")
    elseif length(hits) > 1
        detail = join(["$(k[1]) $(k[2])" for k in keys(hits)], "; ")
        return Migrated("ambiguous", fields, "", "", detail)
    else
        return Migrated("kept", fields, "", "", "greeklex link kept; no unique Morpheus analysis")
    end
end

function classify(fields::Vector{String}, analyses; greeklex::Set{String}=Set{String}())::Migrated
    startswith(fields[5], GREEKLEX_PREFIX) && return classify_greeklex(fields, analyses, greeklex)
    token = fields[1]
    exact = nothing
    for a in analyses
        for r in dramaturg_rows(token, [a]; keep_unlinked=true)
            r == fields && (exact = (a, r); break)
        end
        exact === nothing || break
    end
    if exact !== nothing
        a, r = exact
        return Migrated("exact", r, a.lexeme_id, meaning_of(a, r[5]), "")
    end

    lk = legacy_lemma(fields[4])
    hits = Dict{Tuple{String,String},Any}()
    numbered = Dict{Tuple{String,String},Any}()
    num = homograph(fields[3])
    for a in analyses
        fields[5] in a.urns || continue
        ks = [k for k in (a.key, a.aliases...) if legacy_lemma(k) == lk]
        isempty(ks) && continue
        for t in postags(a)
            legacy_tag_match(fields[6], t) || continue
            row = six_of(a, token, fields[5], t)
            row === nothing && continue
            hits[(a.lexeme_id, t)] = (a, row)
            !isempty(num) && any(k -> homograph(k) == num, ks) && (numbered[(a.lexeme_id, t)] = (a, row))
        end
    end
    isempty(numbered) || (hits = numbered)
    if length(hits) > 1
        same = Dict(k => v for (k, v) in hits if k[2][1] == fields[6][1])
        isempty(same) || (hits = same)
    end
    if length(hits) == 1
        a, row = first(values(hits))
        return Migrated("mapped", row, a.lexeme_id, meaning_of(a, row[5]), "")
    elseif length(hits) > 1
        detail = join(["$(k[1]) $(k[2])" for k in keys(hits)], "; ")
        return Migrated("ambiguous", fields, "", "", detail)
    else
        return Migrated("missing", fields, "", "", "")
    end
end

function editorial_root()
    live = joinpath(ROOT, "source-data", "edited_morphology")
    archived = joinpath(ROOT, "source-data", "archive", "pre-morpheus2027", "edited_morphology")
    return isdir(live) ? live : archived
end

function editorial_files()
    root = editorial_root()
    files = String[]
    isdir(root) || return files
    for (dir, _, names) in walkdir(root)
        for name in names
            endswith(lowercase(name), ".tsv") && push!(files, joinpath(dir, name))
        end
    end
    return sort(files)
end

function morphology_files()
    live = joinpath(ROOT, "source-data", "archive", "pre-morpheus2027", "morphology", "user-generated")
    current = joinpath(ROOT, "source-data", "morphology", "user-generated")
    # Prefer the archived hand files. The live directory holds the migrated copy.
    dir = isdir(live) ? live : current
    files = String[]
    isdir(dir) || return files
    for name in readdir(dir)
        endswith(lowercase(name), ".tsv") && push!(files, joinpath(dir, name))
    end
    return sort(files)
end

function migrated_editorial_path(src::String)::String
    rel = relpath(src, editorial_root())
    return joinpath(ROOT, "source-data", "edited_morphology_morpheus2027", rel)
end

function write_report(path::String, rows)
    mkpath(dirname(path))
    open(path, "w") do io
        println(io, join(["kind", "status", "source", "line", "token_urn", "form", "lemma", "lsj_urn", "old_tag", "new_form", "new_lemma", "new_lsj", "new_tag", "lexeme_id", "short_meaning", "detail"], '\t'))
        for r in rows
            println(io, join(r, '\t'))
        end
    end
end

function main()
    profile_name = "all"
    println("Loading Morpheus_2027 lexicon…")
    A = Analyzer(load_lexicon())

    editorial = Choice[]
    for path in editorial_files()
        append!(editorial, read_choices(path, :editorial))
    end
    morph = Choice[]
    for path in morphology_files()
        append!(morph, read_choices(path, :morph))
    end
    choices = vcat(editorial, morph)
    forms = unique(c.fields[1] for c in choices)
    println("Choices: $(length(editorial)) editorial, $(length(morph)) user morphology; $(length(forms)) distinct forms")

    analyzed = Dict{String,Any}()
    prof = profile(profile_name)
    results = analyze_all(A, forms; profile=prof)
    for (form, analyses) in zip(forms, results)
        analyzed[form] = analyses
    end

    migrated = Dict{Tuple{String,Int},Migrated}()
    report = Vector{String}[]
    greeklex = load_greeklex_urns(joinpath(ROOT, "source-data", "dictionaries", "lsj_short_defs.tsv"))
    counts = Dict("exact" => 0, "mapped" => 0, "kept" => 0, "ambiguous" => 0, "missing" => 0)
    kind_counts = Dict(
        "editorial" => Dict("exact" => 0, "mapped" => 0, "kept" => 0, "ambiguous" => 0, "missing" => 0),
        "morphology" => Dict("exact" => 0, "mapped" => 0, "kept" => 0, "ambiguous" => 0, "missing" => 0),
    )

    for c in choices
        m = classify(c.fields, get(analyzed, c.fields[1], []); greeklex=greeklex)
        migrated[(c.source, c.line)] = m
        counts[m.status] += 1
        kind = isempty(c.prefix) ? "morphology" : "editorial"
        kind_counts[kind][m.status] += 1
        push!(report, [
            kind, m.status, relpath(c.source, ROOT), string(c.line),
            isempty(c.prefix) ? "" : c.prefix[1],
            c.fields[1], c.fields[3], c.fields[5], c.fields[6],
            m.fields[1], m.fields[3], m.fields[5], m.fields[6],
            m.lexeme_id, m.short_meaning, m.detail,
        ])
    end

    # Write migrated editorial files, preserving every original row.
    by_file = Dict{String,Vector{Choice}}()
    for c in editorial
        push!(get!(Vector{Choice}, by_file, c.source), c)
    end
    for (src, rows) in by_file
        dest = migrated_editorial_path(src)
        mkpath(dirname(dest))
        open(dest, "w") do io
            for c in rows
                m = migrated[(c.source, c.line)]
                println(io, join(vcat(c.prefix, m.fields), '\t'))
            end
        end
    end

    morph_dest = joinpath(ROOT, "source-data", "morphology", "morpheus2027", "user_morphology.tsv")
    mkpath(dirname(morph_dest))
    open(morph_dest, "w") do io
        seen = Set{String}()
        for c in morph
            m = migrated[(c.source, c.line)]
            line = join(m.fields, '\t')
            line in seen && continue
            push!(seen, line)
            println(io, line)
        end
    end

    report_path = joinpath(ROOT, "source-data", "morphology", "morpheus2027", "choice_migration.tsv")
    write_report(report_path, report)

    leftovers = joinpath(ROOT, "source-data", "morphology", "morpheus2027", "choice_migration_leftovers.tsv")
    write_report(leftovers, [r for r in report if r[2] in ("ambiguous", "missing")])

    carried = counts["exact"] + counts["mapped"] + counts["kept"]
    summary = joinpath(ROOT, "source-data", "morphology", "morpheus2027", "choice_migration_summary.txt")
    open(summary, "w") do io
        println(io, "Morpheus_2027 choice migration")
        println(io, "profile: $profile_name")
        println(io, "editorial choices: $(length(editorial))")
        println(io, "user morphology rows: $(length(morph))")
        println(io, "exact: $(counts["exact"])")
        println(io, "mapped: $(counts["mapped"])")
        println(io, "greeklex kept: $(counts["kept"])")
        println(io, "carried over: $carried")
        println(io, "ambiguous: $(counts["ambiguous"])")
        println(io, "no match: $(counts["missing"])")
        println(io, "editorial exact/mapped/kept/ambiguous/missing: $(kind_counts["editorial"]["exact"])/$(kind_counts["editorial"]["mapped"])/$(kind_counts["editorial"]["kept"])/$(kind_counts["editorial"]["ambiguous"])/$(kind_counts["editorial"]["missing"])")
        println(io, "morphology exact/mapped/kept/ambiguous/missing: $(kind_counts["morphology"]["exact"])/$(kind_counts["morphology"]["mapped"])/$(kind_counts["morphology"]["kept"])/$(kind_counts["morphology"]["ambiguous"])/$(kind_counts["morphology"]["missing"])")
        gk = [r for r in report if startswith(r[8], GREEKLEX_PREFIX)]
        gk_missing = [r for r in gk if r[2] == "missing"]
        println(io, "greeklex rows: $(length(gk)); unmatched: $(length(gk_missing))")
    end

    println(read(summary, String))
    println("Migrated editorial files: source-data/edited_morphology_morpheus2027/")
    println("Migrated user morphology: $morph_dest")
    println("Report: $report_path")
    println("Leftovers for an editor: $leftovers")
end

main()
