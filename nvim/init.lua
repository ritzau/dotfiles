-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- Leader key (before plugins)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Common cleanup appended to every formatter chain
local function fmt(...)
  return { ..., "trim_whitespace", "trim_newlines" }
end

------------------------------------------------------------------------
-- Options
------------------------------------------------------------------------
vim.opt.number = true
vim.opt.relativenumber = true

vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.smartindent = true

vim.opt.ignorecase = true
vim.opt.smartcase = true

vim.opt.splitbelow = true
vim.opt.splitright = true

vim.opt.termguicolors = true
vim.opt.signcolumn = "yes"
vim.opt.cursorline = true
vim.opt.scrolloff = 8
vim.opt.wildmode = "longest:full,full"

vim.opt.undofile = true
vim.opt.swapfile = false

vim.opt.updatetime = 250
vim.opt.clipboard = "unnamedplus"

vim.opt.completeopt = { "menu", "menuone", "noinsert", "fuzzy", "popup" }

vim.diagnostic.config({
  -- One-line message at end of line, except on the cursor line, where the
  -- full (often multi-line, e.g. rustc) message is shown below the code.
  virtual_text = { current_line = false },
  virtual_lines = { current_line = true },
  severity_sort = true,
})

vim.opt.statusline = " %f %m%r %= %{v:lua.vim.lsp.status()} %l:%c "

vim.api.nvim_create_autocmd("LspProgress", {
  callback = function() vim.cmd.redrawstatus() end,
})

------------------------------------------------------------------------
-- Rust (read by rustaceanvim when it loads, so it must be set first)
------------------------------------------------------------------------
vim.g.rustaceanvim = {
  server = {
    on_attach = function(_, buf)
      local function rust(l, cmd, desc)
        vim.keymap.set("n", l, function() vim.cmd.RustLsp(cmd) end, { buffer = buf, desc = desc })
      end
      rust("K", { "hover", "actions" }, "Hover (with actions)")
      rust("gra", "codeAction", "Code action (grouped)")
      rust("<leader>rr", "runnables", "Run…")
      rust("<leader>rR", { "runnables", bang = true }, "Rerun last")
      rust("<leader>rt", "testables", "Test…")
      rust("<leader>rT", { "testables", bang = true }, "Retest last")
      rust("<leader>rm", "expandMacro", "Expand macro")
      rust("<leader>re", "explainError", "Explain error")
      rust("<leader>rd", "renderDiagnostic", "Render diagnostic")
      rust("<leader>rp", "parentModule", "Parent module")
      rust("<leader>rc", "openCargo", "Open Cargo.toml")
      rust("<leader>ro", "openDocs", "Open docs.rs")
      rust("<leader>rj", "joinLines", "Join lines")
      rust("<leader>rk", { "moveItem", "up" }, "Move item up")
      rust("<leader>rJ", { "moveItem", "down" }, "Move item down")
    end,
    default_settings = {
      ["rust-analyzer"] = {
        check = { command = "clippy" },
        -- Check into target/rust-analyzer so the editor and `cargo build` in
        -- a terminal don't block on each other's lock or evict each other's cache.
        cargo = { buildScripts = { enable = true }, targetDir = true },
        procMacro = { enable = true },
      },
    },
  },
}

------------------------------------------------------------------------
-- Plugins
------------------------------------------------------------------------
-- init.lua is symlinked in from the dotfiles repo; resolve it so lazy writes
-- its lockfile next to this file instead of into ~/.config/nvim (untracked).
local init_path = vim.uv.fs_realpath(vim.fn.stdpath("config") .. "/init.lua")
local lockfile = init_path and (vim.fs.dirname(init_path) .. "/lazy-lock.json") or nil

require("lazy").setup({
  { "saghen/blink.cmp", version = "1.*", opts = { keymap = { preset = "default" }, completion = { documentation = { auto_show = true } }, signature = { enabled = true } } },
  -- Quick navigation (replaces easymotion)
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    keys = {
      { "s", mode = { "n", "x" }, function() require("flash").jump() end, desc = "Flash" },
      { "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
    },
  },

  -- Enhanced text objects
  { "nvim-mini/mini.ai", version = "*", opts = {} },

  -- File browser
  {
    "stevearc/oil.nvim",
    lazy = false,
    opts = {
      delete_to_trash = true,
    },
    keys = {
      { "-", "<cmd>Oil<cr>", desc = "Open parent directory" },
    },
  },
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      "nvim-tree/nvim-web-devicons", -- optional, needs a Nerd Font
    },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle left<cr>", desc = "File tree" },
      { "<leader>E", "<cmd>Neotree focus<cr>", desc = "Focus tree" },
    },
    opts = {
      filesystem = {
        follow_current_file = { enabled = true },
        hijack_netrw_behavior = "disabled", -- let oil keep `nvim .`
      },
    },
  },

  -- Git
  { "tpope/vim-fugitive", cmd = "Git" },
  { "lewis6991/gitsigns.nvim", event = "BufReadPre",
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local map = function(l, r, desc) vim.keymap.set("n", l, r, { buffer = buf, desc = desc }) end
        map("]c", function() gs.nav_hunk("next") end, "Next hunk")
        map("[c", function() gs.nav_hunk("prev") end, "Prev hunk")
        map("<leader>hp", gs.preview_hunk, "Preview hunk")
        map("<leader>hs", gs.stage_hunk, "Stage hunk")
        map("<leader>hr", gs.reset_hunk, "Reset hunk")
        map("<leader>hb", gs.blame_line, "Blame line")
      end,
    },
  },
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory" },
    keys = {
      { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Diff vs index" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
    },
  },

  -- Treesitter (main branch: no more nvim-treesitter.configs module;
  -- parsers are installed via require("nvim-treesitter").install and
  -- highlighting/indent are enabled per-buffer with core vim.treesitter).
  -- Parser compilation requires the optional tree-sitter CLI.
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    config = function()
      local ts = require("nvim-treesitter")
      -- Parsers are installed on demand, never in a startup batch.
      local installing = {}
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
          if not lang then return end
          -- Most plugin filetypes (oil, neo-tree, fzf, ...) have no parser;
          -- asking nvim-treesitter for one warns and forces a hit-enter prompt.
          local known = require("nvim-treesitter.parsers")[lang] ~= nil
          local function start()
            if not vim.api.nvim_buf_is_valid(args.buf) then return end
            if pcall(vim.treesitter.start, args.buf) then
              vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            end
          end
          if pcall(vim.treesitter.language.inspect, lang) then
            start()
          elseif known and vim.fn.executable("tree-sitter") == 1 and vim.fn.system({ "tree-sitter", "--version" }) ~= "" and vim.v.shell_error == 0 and not installing[lang] then
            installing[lang] = true
            ts.install({ lang }):await(function()
              installing[lang] = nil
              start()
            end)
          end
        end,
      })
    end,
  },

  -- Fuzzy finder
  {
    "ibhagwan/fzf-lua",
    cmd = "FzfLua",
    keys = {
      { "<leader>f", function() require("fzf-lua").files() end, desc = "Find files" },
      { "<leader>g", function() require("fzf-lua").live_grep() end, desc = "Grep" },
      { "<leader>b", function() require("fzf-lua").buffers() end, desc = "Buffers" },
    },
  },

  -- LSP (server configs come from lspconfig; enabling is built into nvim)
  {
    "neovim/nvim-lspconfig",
    config = function()
      -- Use clangd defaults; project flags belong in .clangd.
      -- Enable only servers actually installed on this machine.
      local servers = {
        clangd = "clangd",
        basedpyright = "basedpyright-langserver",
        ruff = "ruff",
        gopls = "gopls",
        -- rust-analyzer is started by rustaceanvim; enabling it here too
        -- would attach two clients.
        taplo = "taplo",
        lua_ls = "lua-language-server",
        yamlls = "yaml-language-server",
        jsonls = "vscode-json-language-server",
      }
      for server, executable in pairs(servers) do
        if vim.fn.executable(executable) == 1 then
          vim.lsp.enable(server)
        end
      end
    end,
  },

  -- Rust: runs rust-analyzer itself (no lspconfig) and adds runnables,
  -- macro expansion, grouped code actions, etc. Configured through
  -- vim.g.rustaceanvim above; it lazy-loads on its own.
  { "mrcjkb/rustaceanvim", version = "^9", lazy = false },

  -- Cargo.toml: versions, features and updates, via an in-process LSP
  -- (completion through blink, hover with K, code actions with gra).
  {
    "saecki/crates.nvim",
    tag = "stable",
    event = "BufRead Cargo.toml",
    opts = {
      lsp = { enabled = true, actions = true, completion = true, hover = true },
    },
  },

  -- Formatting
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        c = fmt("clang-format"),
        cpp = fmt("clang-format"),
        cuda = fmt("clang-format"),
        python = fmt("ruff_format"),
        rust = fmt("rustfmt"),
        sh = fmt("shfmt"),
        bash = fmt("shfmt"),
        yaml = fmt("yamlfmt"),
        json = fmt("biome"),
        jsonc = fmt("biome"),
        javascript = fmt("biome"),
        typescript = fmt("biome"),
        bzl = fmt("buildifier"),
        ["_"] = { "trim_whitespace", "trim_newlines" }, -- everything else
      },
      format_on_save = { timeout_ms = 1000, lsp_format = "fallback" },
    },
  },

  -- Coverage
  {
    "andythigpen/nvim-coverage",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "Coverage", "CoverageLoad", "CoverageToggle" },
    keys = {
      { "<leader>ct", "<cmd>CoverageToggle<CR>", desc = "Toggle coverage" },
      { "<leader>cl", "<cmd>CoverageLoad<CR>", desc = "Load coverage" },
      { "<leader>cs", "<cmd>CoverageSummary<CR>", desc = "Coverage summary" },
    },
    opts = {
      auto_reload = true,
      lang = {
        cpp = {
          coverage_file = function()
            local root = vim.fs.root(0, ".git")
            return root and (root .. "/.cache/coverage/lcov.info") or "lcov.info"
          end,
        },
      },
    },
  },

  { "kylechui/nvim-surround", opts = {} },
  { "lukas-reineke/indent-blankline.nvim", main = "ibl", opts = {} },
  { "HiPhish/rainbow-delimiters.nvim" },

  -- Theme
  {
    "folke/tokyonight.nvim",
    priority = 1000,
    config = function()
      vim.cmd.colorscheme("tokyonight")
    end,
  },
}, {
  lockfile = lockfile,
})

------------------------------------------------------------------------
-- Keymaps
------------------------------------------------------------------------
local map = vim.keymap.set

-- jk as Esc
vim.keymap.set("i", "jk", "<Esc>")
vim.opt.timeoutlen = 500

-- Window navigation
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

-- Clear search highlight
map("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- LSP navigation for every server. Builds on nvim's defaults (grn rename,
-- gra code action, K hover, ]d/[d diagnostics, <C-]> via tagfunc) and
-- routes multi-result lists through fzf-lua; a single result jumps directly.
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local fzf = function(picker, opts)
      return function() require("fzf-lua")[picker](opts) end
    end
    local function lmap(l, r, desc)
      vim.keymap.set("n", l, r, { buffer = args.buf, desc = desc })
    end
    lmap("gd", fzf("lsp_definitions", { jump1 = true }), "Go to definition")
    lmap("gD", vim.lsp.buf.declaration, "Go to declaration")
    lmap("gy", fzf("lsp_typedefs", { jump1 = true }), "Go to type definition")
    lmap("grt", fzf("lsp_typedefs", { jump1 = true }), "Go to type definition")
    lmap("grr", fzf("lsp_references", { jump1 = true, includeDeclaration = false }), "References")
    lmap("gri", fzf("lsp_implementations", { jump1 = true }), "Implementations")
    lmap("<leader>ci", fzf("lsp_incoming_calls"), "Incoming calls")
    lmap("<leader>co", fzf("lsp_outgoing_calls"), "Outgoing calls")
    lmap("<leader>s", fzf("lsp_document_symbols"), "Document symbols")
    lmap("<leader>S", fzf("lsp_live_workspace_symbols"), "Workspace symbols")
    lmap("<leader>d", fzf("diagnostics_document"), "Diagnostics (buffer)")
    lmap("<leader>D", fzf("diagnostics_workspace"), "Diagnostics (workspace)")
    lmap("<leader>ih", function()
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = args.buf }), { bufnr = args.buf })
    end, "Toggle inlay hints")

    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
    end
    if client and client:supports_method("textDocument/documentHighlight") then
      -- Highlight other uses of the symbol under the cursor.
      local group = vim.api.nvim_create_augroup("lsp_highlight", { clear = false })
      vim.api.nvim_clear_autocmds({ group = group, buffer = args.buf })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        buffer = args.buf, group = group, callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave" }, {
        buffer = args.buf, group = group, callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})

map("n", "<leader>a", function()
  local clients = vim.lsp.get_clients({ bufnr = 0, name = "clangd" })
  if #clients == 0 then
    vim.notify("clangd is not attached", vim.log.levels.INFO)
    return
  end
  clients[1]:request("textDocument/switchSourceHeader", { uri = vim.uri_from_bufnr(0) }, function(err, uri)
    if err or not uri or uri == "" then return end
    vim.schedule(function()
      vim.cmd.edit(vim.fn.fnameescape(vim.uri_to_fname(uri)))
    end)
  end, 0)
end, { desc = "Source/header" })
