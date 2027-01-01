using Test

# Matching helpers used by scripts/migrate_morpheus2027_choices.jl.
# Loaded here without Morpheus_2027 so the Dramaturg test suite can check the rules.

function legacy_tag_match(old::AbstractString, new::AbstractString)
    (length(old) == 9 && length(new) == 9) || return false
    (old[1] == 'v') == (new[1] == 'v') || return false
    for i in 2:9
        o, n = old[i], new[i]
        o == n && continue
        i == 2 && o == '-' && old[1] != 'v' && continue
        i == 9 && o == '-' && n in ('c', 's') && continue
        return false
    end
    return true
end

@testset "Morpheus_2027 choice matching" begin
    @test legacy_tag_match("n-s---mn-", "a-s---mn-")
    @test legacy_tag_match("a-s---mn-", "a-s---mn-")
    @test legacy_tag_match("p-s---md-", "p-s---md-")
    @test legacy_tag_match("p-s---md-", "p1s---md-")
    @test legacy_tag_match("p----md-", "p1s---md-") == false
    @test legacy_tag_match("a-s---mnc", "a-s---mnc")
    @test legacy_tag_match("a-s---mn-", "a-s---mnc")
    @test legacy_tag_match("a-s---mn-", "a-s---mns")
    @test legacy_tag_match("v3spia---", "v3spia---")
    @test legacy_tag_match("v3spia---", "n-s---mn-") == false
    @test legacy_tag_match("a-s---mn-", "a-p---mn-") == false
end
