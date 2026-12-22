local H = {}
local MertzBreadcrumbs = {}

--- @param symbol lsp.DocumentSymbol
function H.contain_cursor(symbol)
    if symbol.range == nil then
        return false
    end
    local cursor_pos = vim.api.nvim_win_get_cursor(0)
    local cursor_line = cursor_pos[1] - 1
    return symbol.range.start.line <= cursor_line and symbol.range["end"].line >= cursor_line
end

--- @param symbols lsp.DocumentSymbol[]?
--- @param flattened lsp.DocumentSymbol[]
--- @return lsp.DocumentSymbol[]
function H.walk(symbols, flattened)
    for _, s in ipairs(symbols or {}) do
        if H.contain_cursor(s) then
            table.insert(flattened, s)
            H.walk(s.children, flattened)
            break
        end
    end
    return flattened
end

--- @param symbols lsp.DocumentSymbol[]?
--- @return lsp.DocumentSymbol[]
function H.make_flattened(symbols)
    local filtered = {}
    for _, symbol in ipairs(H.walk(symbols, {}) or {}) do
        if MertzBreadcrumbs.config.allowed_kinds[symbol.kind] then
            table.insert(filtered, symbol)
        end
    end
    return filtered
end

H.cache = {}

function H.request_symbols(buf)
    local method = vim.lsp.protocol.Methods.textDocument_documentSymbol
    local client = vim.lsp.get_clients({ bufnr = buf, method = method })[1]
    if not client then
        return
    end

    local params = { textDocument = { uri = vim.uri_from_bufnr(buf) } }
    client:request(method, params, function(err, symbols)
        if err then
            return H.error(err.message)
        end
        if vim.api.nvim_buf_is_valid(buf) then
            H.cache[buf] = symbols
            MertzBreadcrumbs.render({ buf = buf })
        end
    end, buf)
end

H.hl_cache = {}

function H.get_icon_hl(hl)
    if H.hl_cache[hl] then
        return H.hl_cache[hl]
    end

    local status_hl = vim.api.nvim_get_hl(0, { name = "MiniStatuslineFilename", link = false })
    local icon_hl = vim.api.nvim_get_hl(0, { name = hl, link = false })
    local new_hl = "MertzBreadcrumbs" .. hl

    vim.api.nvim_set_hl(0, new_hl, {
        fg = icon_hl.fg,
        bg = status_hl.bg,
    })

    H.hl_cache[hl] = new_hl
    return new_hl
end

function MertzBreadcrumbs.render(args)
    args = args or {}
    if args.trunc_width and vim.api.nvim_win_get_width(0) < args.trunc_width then
        return ""
    end

    local buf = args.buf or vim.api.nvim_get_current_buf()
    local symbols = H.cache[buf]
    if not symbols then
        return ""
    end

    local parts = {}
    for _, s in ipairs(H.make_flattened(symbols)) do
        local kind_name = vim.lsp.protocol.SymbolKind[s.kind]:lower()
        local icon, hl = MiniIcons.get("lsp", kind_name)
        local icon_hl = H.get_icon_hl(hl)
        parts[#parts + 1] = string.format("%%#%s#%s%%#MiniStatuslineFilename# %s", icon_hl, icon, s.name)
    end

    return table.concat(parts, " > ")
end

MertzBreadcrumbs.setup = function(config)
    _G.MertzBreadcrumbs = MertzBreadcrumbs

    config = H.setup_config(config)

    H.apply_config(config)
    H.create_autocommands()
end

local Kind = vim.lsp.protocol.SymbolKind

MertzBreadcrumbs.config = {
    allowed_kinds = {
        [Kind.Module] = true,
        [Kind.Namespace] = true,
        [Kind.Class] = true,
        [Kind.Method] = true,
        [Kind.Constructor] = true,
        [Kind.Interface] = true,
        [Kind.Function] = true,
        [Kind.Struct] = true,
    },
    use_icons = true,
}

H.default_config = vim.deepcopy(MertzBreadcrumbs.config)

function H.setup_config(config)
    H.check_type("config", config, "table", true)
    config = vim.tbl_deep_extend("force", vim.deepcopy(H.default_config), config or {})
    return config
end

function H.create_autocommands()
    local group = vim.api.nvim_create_augroup("MertzBreadcrumbs", { clear = true })

    --- Request symbols on changes / new buffer
    vim.api.nvim_create_autocmd({ "LspAttach", "BufEnter", "BufWinEnter", "TextChanged", "InsertLeave" }, {
        group = group,
        callback = function(arg)
            H.request_symbols(arg.buf)
        end,
    })

    --- Reuse cache
    vim.api.nvim_create_autocmd("CursorMoved", {
        group = group,
        callback = function(arg)
            MertzBreadcrumbs.render({ buf = arg.buf })
        end,
    })

    --- Cleanup
    vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
        group = group,
        callback = function(arg)
            H.cache[arg.buf] = nil
        end,
    })
end

function H.apply_config(config)
    MertzBreadcrumbs.config = config
end

--- Utils
H.check_type = function(name, val, ref, allow_nil)
    if type(val) == ref or (ref == "callable" and vim.is_callable(val)) or (allow_nil and val == nil) then
        return
    end
    H.error(string.format("`%s` should be %s, not %s", name, ref, type(val)))
end

H.error = function(msg)
    error("(MertzBreadcrumbs) " .. msg, 0)
end

return MertzBreadcrumbs
