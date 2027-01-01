# VNGraphs.jl

```@docs
VNGraphs.VNGraph
```

## Convert a graph

Use `VNGraph` to convert an undirected graph from Graphs.jl.
This example converts a path with four vertices and checks that converting it
back to a `SimpleGraph` preserves the vertices and edges.

```jldoctest
julia> using Graphs, VNGraphs

julia> g = path_graph(4);

julia> vng = VNGraph(g);

julia> SimpleGraph(vng) == g
true
```
