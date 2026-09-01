local map = vim.keymap.set

map("n", "<leader>ww", "<cmd>write<cr>", { desc = "Save file" })
map("n", "<leader>qq", "<cmd>confirm qa<cr>", { desc = "Quit Neovim" })
map("n", "<leader>ut", function()
  vim.o.background = vim.o.background == "dark" and "light" or "dark"
end, { desc = "Toggle editor background" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Leave terminal mode" })
