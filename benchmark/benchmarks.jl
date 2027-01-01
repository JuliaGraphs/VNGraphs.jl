using BenchmarkTools
using Graphs
using VNGraphs

const SUITE = BenchmarkGroup()

const SAMPLE_GRAPH = path_graph(200)
const SAMPLE_VNGRAPH = VNGraph(SAMPLE_GRAPH)

SUITE["conversion"] = BenchmarkGroup()
SUITE["conversion"]["Graphs_to_VNGraph"] = @benchmarkable VNGraph($SAMPLE_GRAPH)
SUITE["conversion"]["VNGraph_to_Graphs"] = @benchmarkable Graphs.Graph($SAMPLE_VNGRAPH)
