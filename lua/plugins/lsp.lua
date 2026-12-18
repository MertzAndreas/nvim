require("blink.cmp").setup({
    signature = { enabled = true },
    snippets = { preset = "luasnip" },
    sources = {
        default = { "lsp", "path", "snippets", "buffer" },
    },
    fuzzy = { implementation = "prefer_rust" },
    appearance = {
        nerd_font_variant = "mono",
    },
    completion = {
        documentation = {
            auto_show = true,
        },
        menu = {
            draw = {
                padding = 2,
                gap = 2,
                columns = {
                    { "label", "label_description" },
                    { "kind_icon" },
                    { "kind", gap = 3 },
                },
            },
        },
    },
})

vim.lsp.config("*", {
    capabilities = require("blink.cmp").get_lsp_capabilities(),
})

require("lazydev").setup()
require("conform").setup({
    format_on_save = {
        lsp_format = "fallback",
    },
    formatters_by_ft = {
        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },
        json = { "jq" },
        lua = { "stylua" },
        rust = { "rustfmt" },
        python = { "ruff_format" },
        cs = { "csharpier", timeout_ms = 5000 },
        typst = { lsp_format = "fallback" },
    },
})

vim.keymap.set("n", "<leader>r", function()
    require("conform").format()
end, { desc = "Format file" })

vim.lsp.config("ltex_plus", {
    cmd = { "ltex-ls-plus" },
    filetypes = { "markdown", "typst", "text", "gitcommit" },
    settings = {
        ltex = {
            language = "en-GB",
            diagnosticSeverity = "information",
        },
    },
})

vim.lsp.config("tinymist", {
    settings = {
        formatterMode = "typstyle",
        formatterProseWrap = "fill",
        formatterPrintWidth = 100000,
        formatterIndentSize = 2,
    },
})

vim.lsp.enable({
    "tsc",
    "rust_analyzer",
    "lua_ls",
    "nixd",
    "roslyn_ls",
    "tailwindcss",
    "clangd",
    "tinymist",
    "basedpyright",
    "bashls",
    "ltex_plus",
})
