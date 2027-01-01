using BenchmarkTools
using Graphs
using VNGraphs

const SUITE = BenchmarkGroup()

const SAMPLE_GRAPHS = Dict(
    n => path_graph(n) for n in (100, 1_000, 5_000)
)
const SAMPLE_VNGRAPHS = Dict(n => VNGraph(g) for (n, g) in SAMPLE_GRAPHS)

SUITE["conversion"] = BenchmarkGroup()
for n in keys(SAMPLE_GRAPHS)
    g = SAMPLE_GRAPHS[n]
    vng = SAMPLE_VNGRAPHS[n]
    SUITE["conversion"]["Graphs_to_VNGraph", n] =
        @benchmarkable VNGraph($g)
    SUITE["conversion"]["VNGraph_to_Graphs", n] =
        @benchmarkable SimpleGraph($vng)
end

SUITE["interface"] = BenchmarkGroup()
const SAMPLE_VNGRAPH = SAMPLE_VNGRAPHS[1_000]
SUITE["interface"]["nv"] = @benchmarkable nv($SAMPLE_VNGRAPH)
SUITE["interface"]["ne"] = @benchmarkable ne($SAMPLE_VNGRAPH)
SUITE["interface"]["has_edge"] = @benchmarkable has_edge($SAMPLE_VNGRAPH, 500, 501)
SUITE["interface"]["neighbors"] = @benchmarkable neighbors($SAMPLE_VNGRAPH, 500)
SUITE["interface"]["edges_iteration"] = @benchmarkable collect(edges($SAMPLE_VNGRAPH))
