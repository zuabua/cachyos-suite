local M = {}

-- nvim-treesitter's current installer is asynchronous. The normal editor UI
-- can let that work finish in the background, but a bootstrap command must
-- explicitly wait or a fast headless exit leaves parsers half-installed.
function M.sync_treesitter()
  local parsers = LazyVim.opts("nvim-treesitter").ensure_installed or {}
  require("nvim-treesitter").install(parsers):wait(300000)
end

return M
