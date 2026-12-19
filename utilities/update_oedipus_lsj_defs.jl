# utilities/update_oedipus_lsj_defs.jl
#
# Refresh the short definitions in the legacy Oedipus 2020 pages from
# source-data/dictionaries/lsj_short_defs.tsv.
#
# Each token commentary looks like:
#
#   <a href="http://folio2.furman.edu/lsj/?urn=urn:cite2:hmt:lsj:n61676" ...>
#     ...
#   </a>
#   <span class="ot_lsj_def">...</span>
#
# The span text is replaced with the TSV row for that entry. Page links use
# the folio collection urn:cite2:hmt:lsj:; the TSV stores the same entry in
# the Chicago Markdown edition, urn:cite2:hmt:lsj.chicago_md:. The object
# identifier (n61676, n9a, …) is shared.
#
# The span receives the whole TSV definition, with &, <, and > escaped.
# Edit the TSV, then re-run this script.
#
# From the repository root, or from anywhere:
#
#   julia utilities/update_oedipus_lsj_defs.jl
#   julia utilities/update_oedipus_lsj_defs.jl --dry-run

const REPO_ROOT = normpath(joinpath(@__DIR__, ".."))
const TSV_PATH = joinpath(REPO_ROOT, "source-data", "dictionaries", "lsj_short_defs.tsv")
const PAGES_DIR = joinpath(REPO_ROOT, "webapps", "Oedipus2020", "html", "pages")

# Anchor, the whitespace that follows it, and the short-definition span.
# Group 1 is everything through the opening span tag (kept as-is).
# Group 2 is the folio URN. Group 3 is the current definition text.
# Group 4 is the closing </span>.
const ENTRY_RE = r"""(<a href="http://folio2\.furman\.edu/lsj/\?urn=(urn:cite2:[^"]+)"[^>]*>.*?</a>\s*<span class="ot_lsj_def">)(.*?)(</span>)"""s

mutable struct Tally
    updated::Int
    unchanged::Int
    missing::Vector{String}
end

"""Escape the three characters that would break element text."""
function html_text(s::AbstractString)::String
    out = IOBuffer()
    for c in s
        if c == '&'
            print(out, "&amp;")
        elseif c == '<'
            print(out, "&lt;")
        elseif c == '>'
            print(out, "&gt;")
        else
            print(out, c)
        end
    end
    return String(take!(out))
end

"""
Read urn<TAB>definition rows. Comment lines (`// ...`) and blank lines are
skipped. A later duplicate URN replaces the earlier one.
"""
function load_short_defs(path::AbstractString)::Dict{String,String}
    isfile(path) || error("Short-definition TSV not found: $path")
    defs = Dict{String,String}()
    for (i, line) in enumerate(eachline(path))
        stripped = lstrip(line)
        (isempty(strip(line)) || startswith(stripped, "//")) && continue
        tab = findfirst('\t', line)
        if tab === nothing
            @warn "No tab on line $i of $(basename(path)); skipped"
            continue
        end
        urn = strip(line[1:prevind(line, tab)])
        defn = line[nextind(line, tab):end]
        if haskey(defs, urn)
            @warn "Duplicate URN $urn on line $i; the later row wins"
        end
        defs[urn] = defn
    end
    return defs
end

"""
Page URNs (`urn:cite2:hmt:lsj:n61676`) and TSV URNs
(`urn:cite2:hmt:lsj.chicago_md:n61676`) name the same entry.
"""
function resolve_def(defs::Dict{String,String}, html_urn::AbstractString)
    haskey(defs, html_urn) && return defs[html_urn]
    m = match(r"^urn:cite2:hmt:lsj:(.+)$", html_urn)
    m === nothing && return nothing
    alt = "urn:cite2:hmt:lsj.chicago_md:" * m.captures[1]
    return get(defs, alt, nothing)
end

"""
Text that should replace one matched link-and-definition block.
`m` is a match of `ENTRY_RE`.
"""
function replacement_for(m::RegexMatch, defs::Dict{String,String}, tally::Tally)::String
    urn = String(m.captures[2])
    current = String(m.captures[3])
    defn = resolve_def(defs, urn)
    if defn === nothing
        push!(tally.missing, urn)
        return String(m.match)
    end
    fresh = html_text(defn)
    if fresh == current
        tally.unchanged += 1
        return String(m.match)
    end
    tally.updated += 1
    return String(m.captures[1]) * fresh * String(m.captures[4])
end

"""Replace short definitions in one HTML file. Returns whether it was written."""
function update_page!(path::AbstractString, defs::Dict{String,String}, tally::Tally; dry_run::Bool=false)::Bool
    original = read(path, String)
    out = IOBuffer()
    pos = 1
    for m in eachmatch(ENTRY_RE, original)
        # `offset` is the byte index where this match begins.
        write(out, original[pos:prevind(original, m.offset)])
        write(out, replacement_for(m, defs, tally))
        pos = m.offset + ncodeunits(m.match)
    end
    write(out, original[pos:end])
    updated = String(take!(out))
    changed = updated != original
    if changed && !dry_run
        tmp = path * ".tmp"
        write(tmp, updated)
        mv(tmp, path; force=true)
    end
    return changed
end

function main()
    dry_run = "--dry-run" in ARGS
    unknown = filter(a -> a != "--dry-run", ARGS)
    if !isempty(unknown)
        error("Unrecognized argument(s): $(join(unknown, ", ")). The only option is --dry-run.")
    end
    isdir(PAGES_DIR) || error("Pages directory not found: $PAGES_DIR")

    defs = load_short_defs(TSV_PATH)
    println("Loaded $(length(defs)) short definitions from:")
    println("  ", TSV_PATH)

    pages = sort(filter(f -> endswith(lowercase(f), ".html"), readdir(PAGES_DIR)))
    tally = Tally(0, 0, String[])
    files_changed = 0
    for page in pages
        if update_page!(joinpath(PAGES_DIR, page), defs, tally; dry_run=dry_run)
            files_changed += 1
        end
    end

    verb = dry_run ? "Would update" : "Updated"
    println("$verb $(tally.updated) definitions in $files_changed of $(length(pages)) HTML files ($(tally.unchanged) already current).")
    if isempty(tally.missing)
        println("Every linked URN had a short definition.")
    else
        unique_missing = unique(tally.missing)
        println("$(length(tally.missing)) links ($(length(unique_missing)) URNs) had no TSV row and were left unchanged:")
        shown = first(unique_missing, min(20, length(unique_missing)))
        for urn in shown
            println("  ", urn)
        end
        if length(unique_missing) > length(shown)
            println("  … and $(length(unique_missing) - length(shown)) more")
        end
    end
end

if abspath(PROGRAM_FILE) == abspath(@__FILE__)
    main()
end
