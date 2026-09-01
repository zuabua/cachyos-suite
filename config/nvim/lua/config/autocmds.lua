local group = vim.api.nvim_create_augroup("CozyEditor", { clear = true })

vim.api.nvim_create_autocmd("TextYankPost", {
  group = group,
  callback = function() vim.highlight.on_yank({ higroup = "IncSearch", timeout = 160 }) end,
})

local function apply_cozy_highlights()
    local palette = vim.g.cozy_palette or {}
    local set = vim.api.nvim_set_hl
    local background = palette.background or "#171416"
    local surface = palette.surface or "#2b2528"
    local border = palette.border or "#5f5150"
    local text = palette.text or "#f3e9dc"
    local text_muted = palette.textMuted or "#b9aaa0"
    local accent = palette.accent or "#d08b68"
    local warning = palette.warning or "#d6aa72"

    set(0, "FloatBorder", { fg = border, bg = surface })
    set(0, "NormalFloat", { fg = text, bg = surface })
    set(0, "Pmenu", { fg = text, bg = surface })
    set(0, "PmenuSel", { fg = background, bg = accent, bold = true })
    local raised = palette.surfaceRaised or surface
    local hover = palette.surfaceHover or raised
    set(0, "BlinkCmpMenu", { fg = text, bg = raised })
    set(0, "BlinkCmpMenuBorder", { fg = border, bg = raised })
    set(0, "BlinkCmpMenuSelection", { fg = text, bg = hover, bold = true })
    set(0, "BlinkCmpLabel", { fg = text, bg = raised })
    set(0, "BlinkCmpLabelMatch", { fg = accent, bg = raised, bold = true })
    set(0, "BlinkCmpLabelDetail", { fg = text_muted, bg = raised })
    set(0, "BlinkCmpLabelDescription", { fg = text_muted, bg = raised })
    set(0, "BlinkCmpKind", { fg = palette.blue or "#78a9c7", bg = raised })
    set(0, "BlinkCmpSource", { fg = text_muted, bg = raised })
    set(0, "BlinkCmpScrollBarGutter", { bg = raised })
    set(0, "BlinkCmpScrollBarThumb", { bg = border })
    set(0, "BlinkCmpDoc", { fg = text, bg = raised })
    set(0, "BlinkCmpDocBorder", { fg = border, bg = raised })
    set(0, "DiagnosticVirtualTextError", { fg = palette.danger or "#d47772", bg = "NONE" })
    set(0, "DiagnosticVirtualTextWarn", { fg = warning, bg = "NONE" })
    set(0, "DiagnosticVirtualTextInfo", { fg = palette.blue or "#78a9c7", bg = "NONE" })
    set(0, "DiagnosticVirtualTextHint", { fg = palette.sage or "#9caf88", bg = "NONE" })

    -- Noice owns Neovim's command/search line and its completion popup. Its
    -- defaults otherwise link back to Tokyonight's blue diagnostic colors.
    set(0, "NoiceCmdline", { fg = text, bg = surface })
    set(0, "NoiceCmdlinePrompt", { fg = accent, bg = surface, bold = true })
    set(0, "NoiceCmdlinePopup", { fg = text, bg = surface })
    set(0, "NoiceCmdlinePopupBorder", { fg = accent, bg = surface })
    set(0, "NoiceCmdlinePopupTitle", { fg = accent, bg = surface, bold = true })
    set(0, "NoiceCmdlineIcon", { fg = accent, bg = surface, bold = true })
    set(0, "NoicePopupmenu", { fg = text, bg = surface })
    set(0, "NoicePopupmenuBorder", { fg = border, bg = surface })
    set(0, "NoicePopupmenuMatch", { fg = accent, bg = surface, bold = true })
    set(0, "NoicePopupmenuSelected", { fg = background, bg = accent, bold = true })
    set(0, "NoiceConfirm", { fg = text, bg = surface })
    set(0, "NoiceConfirmBorder", { fg = accent, bg = surface })
    set(0, "NoiceMini", { fg = text_muted, bg = "NONE" })

    local command_kinds = {
      Cmdline = accent,
      Search = warning,
      Lua = palette.purple or "#c08bb3",
      Help = palette.blue or "#78a9c7",
      Input = palette.sage or "#9caf88",
      Filter = palette.cyan or "#66b1aa",
      Calculator = warning,
      IncRename = palette.purple or "#c08bb3",
    }
    for kind, color in pairs(command_kinds) do
      set(0, "NoiceCmdlineIcon" .. kind, { fg = color, bg = surface, bold = true })
      set(0, "NoiceCmdlinePopupBorder" .. kind, { fg = color, bg = surface })
      set(0, "NoiceCmdlinePopupTitle" .. kind, { fg = color, bg = surface, bold = true })
    end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = group,
  callback = apply_cozy_highlights,
})

-- Some completion plugins establish their default links after ColorScheme.
-- Reapply once startup settles so Blink cannot replace the Cozy popup roles.
vim.schedule(apply_cozy_highlights)

vim.api.nvim_create_autocmd({ "InsertEnter", "CmdlineEnter" }, {
  group = group,
  callback = function()
    -- Blink/Noice may lazy-load on this same event. Run immediately after
    -- their setup so the active Cozy palette owns the visible popup.
    vim.schedule(apply_cozy_highlights)
  end,
})
