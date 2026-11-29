"""
DW - DataWibble pack shim for Julia (MIT). Base Julia only, no dependencies.

Tables move between notebook languages as Parquet files in the shared workspace
(`<workspace>/.dw/exchange/<name>.parquet`) through the image's `dw-exchange` tool.

    using DW
    rows = DW.read("orders")      # Vector{Dict{String,Any}}
    DW.write("totals", rows)      # -> totals.parquet
    DW.temp_save("totals")        # -> ~temp.totals (scoped token only)
    DW.temp_load("orders")        # ~temp.orders -> orders.parquet
"""
module DW

# DW.read / DW.write shadow Base.read / Base.write inside this module: IO calls
# below use Base.write explicitly.

const NAME = r"^[A-Za-z_][A-Za-z0-9_.-]{0,127}$"

checkname(name::AbstractString) = occursin(NAME, name) ? String(name) : error("DW: invalid table name: $name")

function run_exchange(args::Vector{String}; input::Union{Nothing,String}=nothing)
    out, err = IOBuffer(), IOBuffer()
    inp = input === nothing ? devnull : IOBuffer(input)
    proc = run(pipeline(ignorestatus(`dw-exchange $args`); stdin=inp, stdout=out, stderr=err))
    success(proc) || error("dw-exchange: " * strip(String(take!(err))))
    String(take!(out))
end

function parse_cell(s::String)
    v = tryparse(Int, s); v !== nothing && return v
    v = tryparse(Float64, s); v !== nothing && return v
    s == "true" && return true
    s == "false" && return false
    return s
end

function parse_csv(text::String)
    rows = Vector{Vector{String}}()
    row, cell = String[], IOBuffer()
    quoted, any = false, false
    chars = collect(text)
    i = 1
    while i <= length(chars)
        c = chars[i]
        if quoted
            if c == '"' && i < length(chars) && chars[i+1] == '"'
                Base.write(cell, '"'); i += 1
            elseif c == '"'
                quoted = false
            else
                Base.write(cell, c)
            end
        elseif c == '"'
            quoted = true; any = true
        elseif c == ','
            push!(row, String(take!(cell))); any = true
        elseif c == '\n' || c == '\r'
            c == '\r' && i < length(chars) && chars[i+1] == '\n' && (i += 1)
            s = String(take!(cell))
            if any || !isempty(s)
                push!(row, s); push!(rows, row)
            end
            row = String[]; any = false
        else
            Base.write(cell, c); any = true
        end
        i += 1
    end
    s = String(take!(cell))
    (any || !isempty(s)) && (push!(row, s); push!(rows, row))
    rows
end

quote_cell(x) = (s = x === nothing || x === missing ? "" : string(x);
                 occursin(r"[\",\r\n]", s) ? "\"" * replace(s, "\"" => "\"\"") * "\"" : s)

"Read exchange table `name` as a vector of Dicts (numbers parsed)."
function read(name::AbstractString)
    rows = parse_csv(run_exchange(["read", checkname(name), "--format", "csv"]))
    isempty(rows) && return Dict{String,Any}[]
    header = rows[1]
    [Dict{String,Any}(header[j] => parse_cell(r[j]) for j in eachindex(header)) for r in rows[2:end]]
end

"Write rows (Dicts or NamedTuples with the same keys) to exchange table `name`."
function write(name::AbstractString, rows; columns=nothing)
    rs = collect(rows)
    cols = columns === nothing ? (isempty(rs) ? String[] : [string(k) for k in keys(first(rs))]) : string.(columns)
    io = IOBuffer()
    println(io, join(quote_cell.(cols), ","))
    for r in rs
        get_(k) = r isa AbstractDict ? get(r, k, get(r, Symbol(k), nothing)) : getproperty(r, Symbol(k))
        println(io, join((quote_cell(get_(k)) for k in cols), ","))
    end
    run_exchange(["write", checkname(name), "--format", "csv"]; input=String(take!(io)))
    nothing
end

temp_save(name::AbstractString, table=nothing) =
    (run_exchange(vcat(["temp-save", checkname(name)], table === nothing ? String[] : ["--table", checkname(table)])); nothing)

temp_load(table::AbstractString, name=nothing) =
    (run_exchange(vcat(["temp-load", checkname(table)], name === nothing ? String[] : ["--name", checkname(name)])); nothing)

path(name::AbstractString) = strip(run_exchange(["path", checkname(name)]))

end # module
