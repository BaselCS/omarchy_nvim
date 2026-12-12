return {
	{
		"jeryldev/pyworks.nvim",
		dependencies = {
			{ "jeryldev/molten-nvim", build = ":UpdateRemotePlugins" },
			{
				"3rd/image.nvim",
				opts = {
					backend = "kitty", -- Ghostty protocol works perfectly
					clear_in_insert_mode = false, -- Prevent hiding while typing
					render_on_move = false, -- Only render when the cursor stops
					render_on_change = true, -- Re-render text changes (needed for editing)
					max_width_window_percentage = 100,
					window_overlap_clear_enabled = true,
					-- Increase the debounce on re-renders while typing
					render_debounce_ms = 500, -- Wait 500ms after text stops changing
				},
			},
		},
		event = { "BufReadPre *.ipynb", "BufNewFile *.ipynb" },
		cmd = { "PyworksDiagnostics", "PyworksHelp", "PyworksStatus", "PyworksSync" },
		keys = {
			{
				"<leader>jp",
				function()
					require("pyworks.keymaps").setup_buffer_keymaps()
					require("pyworks.keymaps").setup_molten_keymaps()
					vim.notify("Pyworks ready", vim.log.levels.INFO)
				end,
				desc = "Pyworks: تفعيل الاختصارات",
			},
		},
		config = function()
			require("pyworks").setup({
				python = {
					use_uv = true,
					preferred_venv_name = ".venv",
					auto_install_essentials = true,
					essentials = { "pynvim", "ipykernel", "jupyter_client", "jupytext" },
				},
				preferred_venv_name = ".venv",
				auto_detect = true,
				-- Keep custom image.nvim opts (render_on_move=false, debounce=500ms)
				skip_image = true,
				-- Kitty protocol works perfectly with Ghostty terminal
				image_backend = "kitty",
			})

			-- Override molten defaults after pyworks's deferred configure_dependencies (100ms)
			local function apply_molten_perf_opts()
				vim.g.molten_tick_rate = 500
				vim.g.molten_auto_open_output = false
			end
			apply_molten_perf_opts()
			vim.defer_fn(apply_molten_perf_opts, 200)
		end,
	},
}
