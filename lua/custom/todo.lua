local M = {}

local config = {
    dir = "~/notes/todos",
}

function M.setup(opts)
    config = vim.tbl_deep_extend("force", config, opts or {})
end

local function todo_path()
    local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
    local name = vim.fs.basename(root)
    local flat = root:gsub("/", "%%")
    local dir = vim.fn.expand(config.dir)
    return string.format("%s/%s.md", dir, flat), name, dir
end

function M.open()
    local path, name, dir = todo_path()
    vim.fn.mkdir(dir, "p")

    if vim.fn.filereadable(path) == 0 then
        vim.fn.writefile({ "# " .. name .. " todo", "", "- [ ] " }, path)
    end

    local buf = vim.fn.bufadd(path)
    vim.fn.bufload(buf)
    local w = math.floor(vim.o.columns * 0.6)
    local h = math.floor(vim.o.lines * 0.6)
    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = w,
        height = h,
        col = math.floor((vim.o.columns - w) / 2),
        row = math.floor((vim.o.lines - h) / 2),
        style = "minimal",
        border = "rounded",
        title = " " .. name .. " ",
    })

    vim.bo[buf].filetype = "markdown"
    vim.wo[win].wrap = true

    -- matches "- [ ] ", "- [x] " and the sloppy "- [] "
    local checkbox = "^%s*%- %[[ xX]?%] "

    vim.keymap.set("n", "q", function()
        vim.cmd "silent! write"
        vim.api.nvim_win_close(win, true)
    end, { buffer = buf })

    vim.keymap.set("n", "<leader>x", function()
        local line = vim.api.nvim_get_current_line()
        local new, n = line:gsub("^(%s*%- )%[[xX]%]", "%1[ ]")
        if n == 0 then
            new, n = line:gsub("^(%s*%- )%[ ?%]", "%1[x]")
        end
        if n > 0 then
            vim.api.nvim_set_current_line(new)
        end
    end, { buffer = buf })

    for _, key in ipairs({ "o", "O" }) do
        vim.keymap.set("n", key, function()
            if vim.api.nvim_get_current_line():match(checkbox) then
                return key .. "- [ ] "
            end
            return key
        end, { buffer = buf, expr = true })
    end

    vim.keymap.set("i", "<CR>", function()
        local line = vim.api.nvim_get_current_line()
        if line:match "^%s*%- %[[ xX]?%]%s*$" then
            vim.api.nvim_set_current_line ""
            return
        end
        local keys = line:match(checkbox) and "<CR>- [ ] " or "<CR>"
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "n", false)
    end, { buffer = buf })
end

return M
