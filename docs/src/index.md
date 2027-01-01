# VNGraphs.jl

`VNGraphs.jl` is a Julia wrapper around the `very_nauty` C graph library.
It provides an undirected graph type backed by the native library and integrates
that type with the Graphs.jl graph interface.

```@docs
VNGraphs.VNGraph
```

## Convert a graph

Use `VNGraph` to copy an undirected Graphs.jl graph into the native
`very_nauty` representation. Convert back with `SimpleGraph`.

```jldoctest
julia> using Graphs, VNGraphs

julia> g = path_graph(4);

julia> vng = VNGraph(g);

julia> SimpleGraph(vng) == g
true
```

Conversion preserves the vertex count, edges, and self-loops. Directed graphs
are rejected because `very_nauty` represents undirected graphs.

The conversion is a copy, not a zero-copy view. `very_nauty` owns its graph
structure and adjacency allocations, while Graphs.jl graph types own Julia
adjacency data. The C API does not expose a constructor that adopts external
adjacency buffers with a shared lifetime. The reverse conversion therefore
constructs Julia adjacency lists in bulk, avoiding one `add_edge!` call per
edge.

## Graphs.jl interface

`VNGraph` supports the core graph operations:

- `nv`, `ne`, `vertices`, and `edges`
- `has_vertex` and `has_edge` (including edge-object queries)
- `neighbors`, `inneighbors`, and `outneighbors`
- `add_vertex!`, `add_edge!`, and `rem_edge!`

Vertex indices exposed to Julia are one-based. The wrapper translates them to
the zero-based indices used by the C library. Neighbor lists are returned in
sorted order. `VNGraph` is undirected; `inneighbors` and `outneighbors`
therefore return the same neighbors.

```jldoctest
julia> using Graphs, VNGraphs

julia> g = VNGraph(path_graph(3));

julia> (nv(g), ne(g), collect(vertices(g)))
(3, 2, UInt32[1, 2, 3])

julia> has_edge(g, 1, 2)
true

julia> neighbors(g, 2)
3-element Vector{UInt32}:
 1
 2
 3
```

