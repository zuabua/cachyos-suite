local fallback = {
  background = "#171416",
  surface = "#2b2528",
  surfaceRaised = "#3a3235",
  surfaceHover = "#4a4042",
  border = "#5f5150",
  text = "#f3e9dc",
  textMuted = "#b9aaa0",
  accent = "#d08b68",
  sage = "#9caf88",
  danger = "#d47772",
  warning = "#d6aa72",
  blue = "#78a9c7",
  purple = "#c08bb3",
  cyan = "#66b1aa",
}

local function cozy_palette()
  local path = vim.fn.stdpath("config"):gsub("/nvim$", "/cozy/palette.json")
  local file = io.open(path, "r")
  if not file then
    return fallback
  end

  local ok_read, contents = pcall(file.read, file, "*a")
  file:close()
  if not ok_read then
    return fallback
  end

  local ok_decode, document = pcall(vim.json.decode, contents)
  if not ok_decode or type(document) ~= "table" or type(document.palette) ~= "table" then
    return fallback
  end
  return setmetatable(document.palette, { __index = fallback })
end

vim.g.cozy_palette = cozy_palette()

local function cozy_border()
  local path = vim.fn.stdpath("config"):gsub("/nvim$", "/cozy/style.json")
  local file = io.open(path, "r")
  if not file then
    return "rounded"
  end
  local ok_read, contents = pcall(file.read, file, "*a")
  file:close()
  if not ok_read then
    return "rounded"
  end
  local ok_decode, document = pcall(vim.json.decode, contents)
  if ok_decode and type(document) == "table" and document.id == "still" then
    return "single"
  end
  return "rounded"
end

local function cozy_lualine_theme()
  local palette = cozy_palette()

  local function mode(accent)
    return {
      a = { fg = palette.background, bg = accent, gui = "bold" },
      b = { fg = accent, bg = palette.surfaceRaised },
      c = { fg = palette.textMuted, bg = palette.surface },
    }
  end

  return {
    normal = mode(palette.accent),
    insert = mode(palette.sage),
    visual = mode(palette.purple),
    replace = mode(palette.danger),
    command = mode(palette.warning),
    terminal = mode(palette.cyan),
    inactive = {
      a = { fg = palette.textMuted, bg = palette.surface },
      b = { fg = palette.textMuted, bg = palette.surface },
      c = { fg = palette.textMuted, bg = palette.background },
    },
  }
end

local logo = [[
   ██████╗ ██████╗ ███████╗██╗   ██╗
  ██╔════╝██╔═══██╗╚══███╔╝╚██╗ ██╔╝
  ██║     ██║   ██║  ███╔╝  ╚████╔╝
  ██║     ██║   ██║ ███╔╝    ╚██╔╝
  ╚██████╗╚██████╔╝███████╗   ██║
   ╚═════╝ ╚═════╝ ╚══════╝   ╚═╝
       make something lovely
]]

return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "tokyonight",
    },
  },
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      transparent = true,
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
      on_colors = function(colors)
        local palette = cozy_palette()
        vim.g.cozy_palette = palette
        colors.bg = palette.background
        colors.bg_dark = palette.background
        colors.bg_float = palette.surface
        colors.bg_highlight = palette.surfaceRaised
        colors.bg_popup = palette.surface
        colors.bg_search = palette.surfaceHover
        colors.bg_sidebar = palette.background
        colors.border = palette.border
        colors.fg = palette.text
        colors.fg_dark = palette.textMuted
        colors.fg_float = palette.text
        colors.fg_gutter = palette.border
        colors.blue = palette.blue
        colors.blue1 = palette.blue
        colors.cyan = palette.cyan
        colors.green = palette.sage
        colors.orange = palette.accent
        colors.purple = palette.purple
        colors.red = palette.danger
        colors.yellow = palette.warning
      end,
    },
  },
  {
    "folke/snacks.nvim",
    opts = {
      dashboard = {
        preset = {
          header = logo,
          keys = {
            { icon = " ", key = "f", desc = "Find file", action = ":lua Snacks.dashboard.pick('files')" },
            { icon = " ", key = "r", desc = "Recent files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
            { icon = " ", key = "p", desc = "Projects", action = ":lua Snacks.picker.projects()" },
            { icon = " ", key = "c", desc = "Configuration", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
            { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy" },
            { icon = " ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
      },
      notifier = { style = "compact", top_down = false },
      picker = { layout = { preset = "ivy" }, win = { input = { keys = { ["<Esc>"] = { "close", mode = { "n", "i" } } } } } },
      terminal = { win = { position = "float", border = cozy_border() } },
    },
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options.theme = cozy_lualine_theme()
    end,
  },
  { "folke/which-key.nvim", opts = { win = { border = cozy_border() } } },
  {
    "saghen/blink.cmp",
    opts = {
      completion = {
        -- Keep completion helpful without letting the first result behave like
        -- text the user already chose. Enter remains a newline until a result
        -- is selected; arrows select and Ctrl-Y explicitly accepts.
        list = { selection = { preselect = false, auto_insert = false } },
        menu = { border = cozy_border() },
        documentation = { window = { border = cozy_border() } },
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        qmlls = {
          cmd = { "qmlls6" },
          filetypes = { "qml", "qmljs" },
          single_file_support = true,
        },
      },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    lazy = false,
    opts = {
      ensure_installed = {
        "bash-language-server", "basedpyright", "codelldb", "debugpy", "eslint-lsp",
        "js-debug-adapter", "lua-language-server", "markdownlint-cli2",
        "marksman", "prettierd", "ruff", "shellcheck", "shfmt", "stylua", "taplo",
        "tree-sitter-cli",
        "vtsls", "yaml-language-server",
      },
      run_on_start = false,
    },
  },
}
