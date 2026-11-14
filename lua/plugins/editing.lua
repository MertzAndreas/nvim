require("nvim-ts-autotag").setup()
require("mini.surround").setup()
require("mini.pairs").setup()
require("mini.move").setup()
require("mini.jump2d").setup()

local ai = require "mini.ai"
local spec = ai.gen_spec
ai.setup({
    custom_textobjects = {
        c = spec.argument({
            brackets = { '%b""', "%b''" },
            separator = "%s+",
        }),
    },
})
