module VNGraphs

export VNGraph

import Graphs

include("libvery_nauty.jl")

"""Thin wrapper around the graph structure provided by the `very_nauty` C graph library."""
mutable struct VNGraph <: Graphs.SimpleGraphs.AbstractSimpleGraph{Cuint}
    ptr::Lib.graph_t
    function VNGraph(ptr::Lib.graph_t)
        x = new(ptr)
        finalizer(x) do x
            Lib.graph_clear(x.ptr)
            x
        end
    end
end

# Keep the owning graph alive while a C function uses its pointer.
Base.cconvert(::Type{Lib.graph_t}, g::VNGraph) = g
Base.unsafe_convert(::Type{Lib.graph_t}, g::VNGraph) = g.ptr

VNGraph(n::Integer) = VNGraph(Lib.graph_new(n))

graph_add_edge(g::VNGraph,i::Integer,j::Integer) = Lib.graph_add_edge(g,i,j)
graph_del_edge(g::VNGraph,i::Integer,j::Integer) = Lib.graph_del_edge(g,i,j)
graph_has_edge(g::VNGraph,i::Integer,j::Integer) = Lib.graph_has_edge(g,i,j)
graph_add_node(g::VNGraph) = Lib.graph_add_node(g)
nnodes(g::VNGraph) = GC.@preserve g unsafe_load(g.ptr).nnodes
nedges(g::VNGraph) = GC.@preserve g unsafe_load(g.ptr).nedges

graph_node_degree(g::VNGraph, i::Integer) = Lib.graph_node_degree(g, i)
graph_min_degree(g::VNGraph) = Lib.graph_min_degree(g)
graph_max_degree(g::VNGraph) = Lib.graph_max_degree(g)
graph_mean_degree(g::VNGraph) = Lib.graph_mean_degree(g)

graph_show(g::VNGraph) = Lib.graph_show(g)

graph_nclusters(g::VNGraph) = Lib.graph_nclusters(g)
graph_connected(g::VNGraph) = Lib.graph_connected(g)

cluster(g::VNGraph,i::Integer) = GC.@preserve g unsafe_load(unsafe_load(g.ptr).l, i)
graph_cluster_sizes(g::VNGraph) = Lib.graph_cluster_sizes(g)
graph_max_cluster(g::VNGraph) = Lib.graph_max_cluster(g)

graph_gnp(g::VNGraph, p) = iszero(p) ? Lib.graph_empty(g) : Lib.graph_gnp(g, p)
graph_gnm(g::VNGraph, m) = Lib.graph_gnm(g, m)
graph_grg(g::VNGraph, r) = Lib.graph_grg(g, r)
graph_grg_torus(g::VNGraph, r) = Lib.graph_grg_torus(g, r)
graph_lognormal_grg_torus(g::VNGraph, r, alpha) = Lib.graph_lognormal_grg_torus(g, r, alpha)

# TODO random iterators

graph_clique_number(g::VNGraph) = Lib.graph_clique_number(g)

graph_local_complement(g::VNGraph, i::Integer) = Lib.graph_local_complement(g,i)

# TODO greedy and sequential color
#graph_greedy_color(graph_t g, int perm[])
#graph_sequential_color(graph_t g,int perm[], int ub)
graph_sequential_color_repeat(g::VNGraph, n::Integer) = Lib.graph_sequential_color_repeat(g, n)
graph_chromatic_number(g::VNGraph, timeout) = Lib.graph_chromatic_number(g, timeout)
graph_edge_chromatic_number(g::VNGraph, timeout) = Lib.graph_edge_chromatic_number(g, timeout)
color(g::VNGraph,i) = GC.@preserve g unsafe_load(unsafe_load(g.ptr).c, i)
graph_ncolors(g::VNGraph) = Lib.graph_ncolors(g)
graph_check_coloring(g::VNGraph) = Lib.graph_check_coloring(g)


function Graphs.SimpleGraphs.SimpleGraph(vng::VNGraph)
    n = Int(nnodes(vng))
    fadjlist = Vector{Vector{Int}}(undef, n)

    # Build Graphs.jl's adjacency lists in bulk instead of inserting each edge
    # individually. very_nauty stores neighbors as zero-based Cuint values and
    # stores an undirected self-loop twice; SimpleGraph stores it once.
    GC.@preserve vng begin
        data = unsafe_load(vng.ptr)
        for i in 1:n
            degree = Int(unsafe_load(data.d, i))
            adjacency = unsafe_load(data.a, i)
            neighbors = Vector{Int}(undef, degree)
            for k in eachindex(neighbors)
                neighbors[k] = Int(unsafe_load(adjacency, k)) + 1
            end
            sort!(neighbors)
            unique!(neighbors)
            fadjlist[i] = neighbors
        end
    end

    return Graphs.SimpleGraphs.SimpleGraph{Int}(Int(nedges(vng)), fadjlist)
end

function VNGraph(g::Graphs.AbstractSimpleGraph)
    Graphs.is_directed(g) &&
        throw(ArgumentError("VNGraph supports undirected graphs only"))
    n = Graphs.nv(g)
    vng = VNGraph(n)
    for e in Graphs.edges(g)
        graph_add_edge(vng, Graphs.src(e) - 1, Graphs.dst(e) - 1)
    end
    return vng
end

Base.eltype(::VNGraph) = Cuint
Base.zero(::Type{VNGraph}) = VNGraph(0)
Base.copy(g::VNGraph) = VNGraph(g)
Graphs.edgetype(::VNGraph) = Graphs.SimpleGraphs.SimpleEdge{Cuint}
Graphs.has_vertex(g::VNGraph,n::Integer) = 1 ≤ n ≤ nnodes(g)
Graphs.is_directed(::Type{VNGraph}) = false
Graphs.ne(g::VNGraph) = nedges(g)
Graphs.nv(g::VNGraph) = nnodes(g)
Graphs.vertices(g::VNGraph) = Cuint(1):Cuint(nnodes(g))

# The C library numbers vertices from zero; Graphs.jl numbers them from one.
function Graphs.has_edge(g::VNGraph, s::Integer, d::Integer)
    Graphs.has_vertex(g, s) && Graphs.has_vertex(g, d) || return false
    return !iszero(graph_has_edge(g, s - 1, d - 1))
end

# AbstractSimpleGraph's generic edge/tuple overloads can recurse through
# edgetype(g)(x) unless the concrete graph handles edge values directly.
Graphs.has_edge(g::VNGraph, e::Graphs.SimpleGraphEdge) =
    Graphs.has_edge(g, Graphs.src(e), Graphs.dst(e))

struct VNEdgeIterator <: Graphs.AbstractEdgeIter
    graph::VNGraph
end

Base.IteratorSize(::Type{VNEdgeIterator}) = Base.HasLength()
Base.eltype(::Type{VNEdgeIterator}) = Graphs.SimpleGraphs.SimpleEdge{Cuint}
Base.length(it::VNEdgeIterator) = Int(Graphs.ne(it.graph))
Base.show(io::IO, it::VNEdgeIterator) = print(io, "VNEdgeIterator ", length(it))
Base.in(e::Graphs.SimpleGraphEdge, it::VNEdgeIterator) = Graphs.has_edge(it.graph, e)

function Base.iterate(it::VNEdgeIterator, state=(1, 1))
    g = it.graph
    n = Int(Graphs.nv(g))
    i, k = state

    GC.@preserve g begin
        data = unsafe_load(g.ptr)
        while i ≤ n
            degree = Int(unsafe_load(data.d, i))
            if k > degree
                i += 1
                k = 1
                continue
            end

            adjacency = unsafe_load(data.a, i)
            neighbor_index = k
            j = Int(unsafe_load(adjacency, neighbor_index)) + 1
            k += 1
            # The adjacency list of an undirected graph contains both
            # orientations. Emit each edge exactly once.
            if i < j || (i == j && (neighbor_index == 1 || unsafe_load(adjacency, neighbor_index - 1) != i - 1))
                return (Graphs.SimpleGraphs.SimpleEdge{Cuint}(i, j), (i, k))
            end
        end
    end

    return nothing
end

Graphs.edges(g::VNGraph) = VNEdgeIterator(g)

function _vn_neighbors(g::VNGraph, v::Integer)
    Graphs.has_vertex(g, v) || throw(BoundsError(g, v))
    result = Vector{Cuint}(undef, Int(graph_node_degree(g, v - 1)))
    GC.@preserve g begin
        data = unsafe_load(g.ptr)
        adjacency = unsafe_load(data.a, v)
        for k in eachindex(result)
            result[k] = unsafe_load(adjacency, k) + one(Cuint)
        end
    end
    sort!(result)
    unique!(result) # very_nauty stores an undirected self-loop twice
    return result
end

Graphs.outneighbors(g::VNGraph, v::Integer) = _vn_neighbors(g, v)
Graphs.inneighbors(g::VNGraph, v::Integer) = _vn_neighbors(g, v)
Graphs.neighbors(g::VNGraph, v::Integer) = _vn_neighbors(g, v)

function Graphs.add_edge!(g::VNGraph, s::Integer, d::Integer)
    Graphs.has_vertex(g, s) && Graphs.has_vertex(g, d) || return false
    Graphs.has_edge(g, s, d) && return false
    graph_add_edge(g, s - 1, d - 1)
    return true
end

Graphs.add_edge!(g::VNGraph, e::Graphs.SimpleGraphEdge) =
    Graphs.add_edge!(g, Graphs.src(e), Graphs.dst(e))

function Graphs.add_vertex!(g::VNGraph)
    nnodes(g) == typemax(Cuint) && return false
    graph_add_node(g)
    return true
end

function Graphs.rem_edge!(g::VNGraph, s::Integer, d::Integer)
    Graphs.has_vertex(g, s) && Graphs.has_vertex(g, d) || return false
    return graph_del_edge(g, s - 1, d - 1) != 0
end

Graphs.rem_edge!(g::VNGraph, e::Graphs.SimpleGraphEdge) =
    Graphs.rem_edge!(g, Graphs.src(e), Graphs.dst(e))

end
