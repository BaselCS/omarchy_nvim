return {
	"benomahony/uv.nvim",
	ft = { "python" },
	dependencies = {
		"folke/snacks.nvim",
	},
	opts = {
		picker_integration = true,
		keymaps = {
			prefix = "<leader>x",
			commands = true,
			run_file = true,
			run_selection = true,
			run_function = true,
			venv = true,
			init = true,
			add = false, -- Handled by live PyPI search picker (<leader>xa)
			remove = true,
			sync = true,
			sync_all = true,
		},

		-- Auto-activate virtual envs when found
		auto_activate_venv = true,
		notify_activate_venv = false, -- Show notification when venv activates

		-- Auto-commands for directory changes
		auto_commands = true,

		-- Execution options
		execution = {
			notify_output = true, -- Show command output in notifications
			notification_timeout = 10000, -- 10 second timeout for notifications
		},
	},
}
