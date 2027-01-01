using Documenter
using VNGraphs

makedocs(
    sitename = "VNGraphs.jl",
    modules = [VNGraphs],
    repo = "https://github.com/JuliaGraphs/VNGraphs.jl/blob/{commit}{path}#L{line}",
    format = Documenter.HTML(
        repolink = "https://github.com/JuliaGraphs/VNGraphs.jl",
    ),
    pages = [
        "Home" => "index.md",
    ],
)

deploydocs(
    repo = "github.com/JuliaGraphs/VNGraphs.jl.git",
    push_preview = true,
)
