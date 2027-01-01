@testitem "Graphs.jl AbstractGraph interface" begin
    using VNGraphs
    using Graphs
    using GraphsInterfaceChecker
    using Interfaces
    using Test

    graphs = VNGraph[
        VNGraph(0),
        VNGraph(1),
        VNGraph(5),
        begin
            g = VNGraph(5)
            add_edge!(g, 1, 2)
            add_edge!(g, 2, 3)
            add_edge!(g, 3, 4)
            add_edge!(g, 4, 1)
            g
        end,
        VNGraph(path_graph(8)),
    ]

    Interfaces.@implements AbstractGraphInterface VNGraph graphs
    @test Interfaces.test(AbstractGraphInterface, VNGraph)
end

@testitem "VNGraph edge and neighbor API" begin
    using VNGraphs
    using Graphs
    using Test

    source = path_graph(5)
    add_edge!(source, 1, 5)
    add_edge!(source, 2, 2)
    g = VNGraph(source)

    @test nv(g) == 5
    @test ne(g) == 6
    @test collect(vertices(g)) == collect(1:5)
    @test has_edge(g, 1, 2)
    @test has_edge(g, 2, 1)
    @test has_edge(g, 1, 5)
    @test has_edge(g, 2, 2)
    @test has_edge(g, Graphs.SimpleEdge(1, 2))
    @test has_edge(g, (1, 2))
    @test copy(g) isa VNGraph
    @test Graphs.SimpleGraph(copy(g)) == Graphs.SimpleGraph(g)
    @test !has_edge(g, Graphs.SimpleEdge(1, 3))
    @test !has_edge(g, 1, 3)
    @test !has_edge(g, 0, 1)
    @test !has_edge(g, 1, 6)

    @test outneighbors(g, 1) == Cuint[2, 5]
    @test inneighbors(g, 5) == Cuint[1, 4]
    @test outneighbors(g, 2) == Cuint[1, 2, 3]

    vn_edges = Set((src(e), dst(e)) for e in edges(g))
    graph_edges = Set((src(e), dst(e)) for e in edges(source))
    @test vn_edges == graph_edges
    @test length(edges(g)) == ne(g)
    @test first(edges(g)) in edges(g)
    @test reverse(first(edges(g))) in edges(g)
    @test !(Graphs.SimpleEdge(1, 3) in edges(g))
    @test edges(VNGraph(0)) isa Graphs.AbstractEdgeIter
    @test isempty(collect(edges(VNGraph(0))))

    for n in 1:12
        source = erdos_renyi(n, 0.25)
        converted = VNGraph(source)
        @test collect(edges(converted)) == collect(edges(source))
        @test Graphs.SimpleGraph(converted) == source
        for v in vertices(source)
            @test outneighbors(converted, v) == outneighbors(source, v)
            @test inneighbors(converted, v) == inneighbors(source, v)
        end
    end

    for v in (-1, 0, 6)
        @test_throws BoundsError outneighbors(g, v)
        @test_throws BoundsError inneighbors(g, v)
    end
end

@testitem "VNGraph mutation and conversion" begin
    using VNGraphs
    using Graphs
    using Test

    g = VNGraph(path_graph(4))
    @test add_edge!(g, 1, 4)
    @test !add_edge!(g, 1, 4)
    @test add_edge!(g, 2, 2)
    @test !add_edge!(g, 2, 2)
    @test has_edge(g, 1, 4)
    @test rem_edge!(g, Graphs.SimpleEdge(1, 4))
    @test !rem_edge!(g, 1, 4)
    @test !has_edge(g, 1, 4)
    @test !add_edge!(g, 0, 1)
    @test !add_edge!(g, 1, 99)
    @test !rem_edge!(g, 0, 1)
    @test !rem_edge!(g, 1, 99)
    @test add_vertex!(g)
    @test nv(g) == 5
    @test add_edge!(g, 1, 5)

    roundtrip = Graphs.SimpleGraph(g)
    @test nv(roundtrip) == nv(g)
    @test ne(roundtrip) == ne(g)
    @test Set((src(e), dst(e)) for e in edges(roundtrip)) ==
          Set((src(e), dst(e)) for e in edges(g))
    @test roundtrip == Graphs.SimpleGraph(g)

    with_loop = SimpleGraph(4)
    add_edge!(with_loop, 1, 1)
    add_edge!(with_loop, 1, 3)
    add_edge!(with_loop, 2, 4)
    @test Graphs.SimpleGraph(VNGraph(with_loop)) == with_loop
    @test_throws ArgumentError VNGraph(SimpleDiGraph(3))
end
