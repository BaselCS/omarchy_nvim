return {
	"mg979/vim-visual-multi",
	branch = "master",
	init = function()
		-- When visual-multi exits, it unmaps buffer-local keys (<CR>, <Down>, <Up>, etc.).
		-- Trigger blink.cmp to re-apply buffer keymaps so completion works immediately.
		vim.api.nvim_create_autocmd("User", {
			pattern = "visual_multi_exit",
			callback = function()
				vim.schedule(function()
					local ok, apply = pcall(require, "blink.cmp.keymap.apply")
					if ok and apply.keymap_to_current_buffer then
						local keymap = require("blink.cmp.keymap")
						local cfg = require("blink.cmp.config")
						if cfg.enabled() then
							local mappings = keymap.get_mappings(cfg.keymap, "default")
							apply.keymap_to_current_buffer(mappings)
						end
					end
				end)
			end,
		})
	end,
}
