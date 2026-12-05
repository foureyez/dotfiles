return {
  {
    "saghen/blink.cmp",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = {
      "rafamadriz/friendly-snippets",
    },
    -- use a release tag to download pre-built binaries
    version = "1.*",
    -- OR build from source, requires nightly: https://rust-lang.github.io/rustup/concepts/channels.html#working-with-nightly-rust
    -- build = 'cargo build --release',

    opts = {
      keymap = { preset = "super-tab" },

      appearance = {
        nerd_font_variant = "mono",
      },

      sources = {
        -- default = { "lsp", "path", "snippets", "buffer", "codeium" },
        default = { "lsp", "path", "snippets", "buffer" },
        -- providers = {
        --   codeium = { name = 'Codeium', module = 'codeium.blink', async = true },
        -- },
      },

      fuzzy = { implementation = "prefer_rust_with_warning" },

      -- experimental signature help support
      signature = {
        enabled = true,
        window = {
          show_documentation = false,
        },
      },

      completion = {
        documentation = { auto_show = false },
        ghost_text = {
          enabled = true,
          show_with_menu = true,
        },
      },
      cmdline = {
        keymap = {
          preset = "inherit",
        },
        completion = {
          -- ghost_text = { enabled = true },
          menu = { auto_show = true },
        },
      },
    },
    opts_extend = { "sources.default" },
  },
  {
    "saghen/blink.pairs",
    event = "InsertEnter",
    version = "*", -- (recommended) only required with prebuilt binaries
    -- build = function() require('blink.pairs').download():pwait(60000) end
    build = function() require('blink.pairs').build():pwait(60000) end,

    dependencies = 'saghen/blink.lib',
    -- OR build from source, requires nightly:
    -- https://rust-lang.github.io/rustup/concepts/channels.html#working-with-nightly-rust
    -- build = 'cargo build --release',
    -- If you use nix, you can build from source using latest nightly rust with:
    -- build = 'nix run .#build-plugin',

    --- @module 'blink.pairs'
    --- @type blink.pairs.Config
    opts = {
      mappings = {
        -- you can call require("blink.pairs.mappings").enable()
        -- and require("blink.pairs.mappings").disable()
        -- to enable/disable mappings at runtime
        enabled = true,
        cmdline = true,
        -- or disable with `vim.g.pairs = false` (global) and `vim.b.pairs = false` (per-buffer)
        -- and/or with `vim.g.blink_pairs = false` and `vim.b.blink_pairs = false`
        disabled_filetypes = {},
        wrap = {
          -- move closing pair via motion
          ["<C-b>"] = "motion",
          -- move opening pair via motion
          ["<C-S-b>"] = "motion_reverse",
          -- set to 'treesitter' or 'treesitter_reverse' to use treesitter instead of motions
          -- set to nil, '' or false to disable the mapping
          -- normal_mode = {} <- for normal mode mappings, only supports 'motion' and 'motion_reverse'
        },
        -- see the defaults:
        -- https://github.com/Saghen/blink.pairs/blob/main/lua/blink/pairs/config/mappings.lua#L52
        pairs = {},
      },
      highlights = {
        enabled = true,
        -- requires require('vim._extui').enable({}), otherwise has no effect
        cmdline = true,
        -- set to { 'BlinkPairs' } to disable rainbow highlighting
        groups = { "BlinkPairsOrange", "BlinkPairsPurple", "BlinkPairsBlue" },
        unmatched_group = "BlinkPairsUnmatched",

        -- highlights matching pairs under the cursor
        matchparen = {
          enabled = true,
          -- known issue where typing won't update matchparen highlight, disabled by default
          cmdline = false,
          -- also include pairs not on top of the cursor, but surrounding the cursor
          include_surrounding = false,
          group = "BlinkPairsMatchParen",
          priority = 250,
        },
      },
      debug = false,
    },
  },
  {
    "saghen/blink.indent",
    --- @module 'blink.indent'
    --- @type blink.indent.Config
    -- opts = {},
  },
}
