local function auto_discover_vm_service(callback)
	local vm_service = require("flutter-tools.vm_service")
	if vm_service.is_connected() then
		if callback then callback() end
		return
	end

	local handle = io.popen("ps aux | grep -oE 'http://127.0.0.1:[0-9]+/[^ /]+' | head -n 1")
	if not handle then return end
	local url = handle:read("*l")
	handle:close()

	if url and url:match("^http://127%.0%.0%.1:%d+/") then
		vm_service.connect(url, function()
			vim.schedule(function()
				vim.notify("󰈤 Connected to Flutter VM Service (Tap-to-jump active)", vim.log.levels.INFO, { title = "Flutter" })
				if callback then callback() end
			end)
		end)
	end
end

local function toggle_inspect_widget()
	local vm_service = require("flutter-tools.vm_service")
	if not vm_service.is_connected() then
		auto_discover_vm_service(function()
			vm_service.toggle_inspector()
		end)
	else
		vm_service.toggle_inspector()
	end
end

local function open_devtools_webview()
	local dev_tools = require("flutter-tools.dev_tools")
	local url = dev_tools.get_profiler_url()

	local function launch_webview(target_url)
		if not target_url or target_url == "" then
			vim.notify("No Flutter DevTools URL found. Make sure Flutter app is running.", vim.log.levels.WARN, { title = "Flutter DevTools" })
			return
		end

		vim.notify("🚀 Launching DevTools in WebView...", vim.log.levels.INFO, { title = "Flutter DevTools" })

		local cmd
		if vim.fn.executable("chromium") == 1 then
			cmd = { "chromium", "--app=" .. target_url, "--class=flutter-devtools-webview", "--user-data-dir=/tmp/flutter_devtools_webview_profile" }
		elseif vim.fn.executable("google-chrome") == 1 then
			cmd = { "google-chrome", "--app=" .. target_url, "--class=flutter-devtools-webview" }
		elseif vim.fn.executable("brave") == 1 then
			cmd = { "brave", "--app=" .. target_url, "--class=flutter-devtools-webview" }
		elseif vim.fn.executable("zen-browser") == 1 then
			cmd = { "zen-browser", "--new-window", target_url }
		else
			cmd = { "uv", "run", "--with", "pywebview", "--with", "PyGObject", "python", "-c",
				string.format("import webview; webview.create_window('Flutter DevTools', '%s', width=1280, height=850); webview.start()", target_url) }
		end

		vim.fn.jobstart(cmd, {
			detach = true,
			on_exit = function(_, code)
				if code ~= 0 then
					vim.notify("Failed to open DevTools webview", vim.log.levels.ERROR, { title = "Flutter DevTools" })
				end
			end,
		})
	end

	if url then
		launch_webview(url)
		return
	end

	local handle = io.popen("ps aux | grep -oE 'http://127.0.0.1:[0-9]+/[^ /]+' | head -n 1")
	local vm_url = nil
	if handle then
		vm_url = handle:read("*l")
		handle:close()
	end

	if vm_url and vm_url:match("^http://127%.0%.0%.1:") then
		dev_tools.start()
		local attempts = 0
		local timer = vim.uv.new_timer()
		timer:start(500, 500, vim.schedule_wrap(function()
			attempts = attempts + 1
			local u = dev_tools.get_profiler_url() or (dev_tools.get_url() and (dev_tools.get_url() .. "/?uri=" .. vim.fn.escape(vm_url, "&?")))
			if u then
				timer:stop()
				timer:close()
				launch_webview(u)
			elseif attempts >= 10 then
				timer:stop()
				timer:close()
				launch_webview(vm_url)
			end
		end))
	else
		vim.cmd("FlutterDevTools")
		local attempts = 0
		local timer = vim.uv.new_timer()
		timer:start(500, 500, vim.schedule_wrap(function()
			attempts = attempts + 1
			local u = dev_tools.get_profiler_url() or dev_tools.get_url()
			if u then
				timer:stop()
				timer:close()
				launch_webview(u)
			elseif attempts >= 8 then
				timer:stop()
				timer:close()
				vim.notify("Could not detect DevTools URL. Is Flutter app running?", vim.log.levels.WARN, { title = "Flutter DevTools" })
			end
		end))
	end
end

local log_win_id = nil

local function toggle_flutter_log_float()
	if log_win_id and vim.api.nvim_win_is_valid(log_win_id) then
		pcall(vim.api.nvim_win_close, log_win_id, true)
		log_win_id = nil
		return
	end

	local log_mod = require("flutter-tools.log")
	local bufnr = log_mod.buf
	if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
		for _, b in ipairs(vim.api.nvim_list_bufs()) do
			local name = vim.api.nvim_buf_get_name(b)
			if name:match("__FLUTTER_DEV_LOG__") then
				bufnr = b
				break
			end
		end
	end

	if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
		bufnr = vim.fn.bufnr("__FLUTTER_DEV_LOG__", true)
		vim.bo[bufnr].buftype = "nofile"
		vim.bo[bufnr].filetype = "log"
		vim.bo[bufnr].bufhidden = "hide"
	end

	local width = math.max(60, math.floor(vim.o.columns * 0.85))
	local height = math.max(15, math.floor(vim.o.lines * 0.75))
	local row = math.floor((vim.o.lines - height) / 2)
	local col = math.floor((vim.o.columns - width) / 2)

	local win_opts = {
		relative = "editor",
		width = width,
		height = height,
		row = row,
		col = col,
		style = "minimal",
		border = "rounded",
		title = " 🪵 Flutter App Output (q: close | c: clear) ",
		title_pos = "center",
	}

	local ok, win = pcall(vim.api.nvim_open_win, bufnr, true, win_opts)
	if not ok or not win then
		vim.notify("Could not open floating log window", vim.log.levels.WARN, { title = "Flutter Log" })
		return
	end

	log_win_id = win

	vim.wo[win].number = false
	vim.wo[win].relativenumber = false
	vim.wo[win].wrap = true
	vim.wo[win].cursorline = true

	local function close_win()
		if log_win_id and vim.api.nvim_win_is_valid(log_win_id) then
			pcall(vim.api.nvim_win_close, log_win_id, true)
			log_win_id = nil
		end
	end

	vim.keymap.set("n", "q", close_win, { buffer = bufnr, nowait = true, silent = true })
	vim.keymap.set("n", "<Esc>", close_win, { buffer = bufnr, nowait = true, silent = true })
	vim.keymap.set("n", "c", function()
		pcall(require("flutter-tools.log").clear)
		vim.notify("🧹 Flutter Log Cleared", vim.log.levels.INFO, { title = "Flutter Log" })
	end, { buffer = bufnr, nowait = true, silent = true })

	local line_count = vim.api.nvim_buf_line_count(bufnr)
	pcall(vim.api.nvim_win_set_cursor, win, { math.max(1, line_count), 0 })
end

local function run_dart_fix(current_file_only)
	local target = current_file_only and vim.api.nvim_buf_get_name(0) or "."
	local cmd = { "dart", "fix", "--apply" }
	if current_file_only and target and target ~= "" then
		table.insert(cmd, target)
	end

	vim.notify("Running dart fix --apply...", vim.log.levels.INFO, { title = "Dart Fix" })

	vim.fn.jobstart(cmd, {
		stdout_buffered = true,
		stderr_buffered = true,
		on_exit = function(_, code, _)
			if code == 0 then
				vim.notify("✨ Dart Fix Applied! (const, containers, lints auto-fixed)", vim.log.levels.INFO, { title = "Dart Fix" })
				vim.cmd("checktime")
			else
				vim.notify("Dart fix finished with warnings.", vim.log.levels.WARN, { title = "Dart Fix" })
			end
		end,
	})
end

local function apply_fix_all_on_save(bufnr)
	local clients = vim.lsp.get_clients({ bufnr = bufnr, name = "dartls" })
	if #clients == 0 then return end
	local client = clients[1]
	if not client or not client.supports_method("textDocument/codeAction") then return end

	local file = vim.api.nvim_buf_get_name(bufnr)
	if not file or file == "" or not file:match("%.dart$") then return end

	local line_count = vim.api.nvim_buf_line_count(bufnr)
	local params = {
		textDocument = { uri = vim.uri_from_bufnr(bufnr) },
		range = {
			start = { line = 0, character = 0 },
			["end"] = { line = math.max(0, line_count - 1), character = 0 },
		},
		context = {
			only = { "source.fixAll" },
			diagnostics = {},
		},
	}

	local ok_req, res = pcall(vim.lsp.buf_request_sync, bufnr, "textDocument/codeAction", params, 600)
	if not ok_req or not res then return end

	for _, client_res in pairs(res) do
		if client_res.result and not client_res.error then
			for _, action in ipairs(client_res.result) do
				if action.command then
					pcall(function() client:exec_cmd(action.command, { bufnr = bufnr }) end)
				elseif action.edit then
					pcall(vim.lsp.util.apply_workspace_edit, action.edit, client.offset_encoding)
				end
			end
		end
	end
end

return {
	{
		"akinsho/flutter-tools.nvim",
		ft = { "dart" },
		cmd = {
			"FlutterRun",
			"FlutterReload",
			"FlutterRestart",
			"FlutterQuit",
			"FlutterDevices",
			"FlutterEmulators",
			"FlutterOutlineToggle",
			"FlutterDevTools",
			"FlutterDevToolsWebView",
			"FlutterLogFloat",
			"FlutterPubGet",
			"FlutterPubUpgrade",
		},
		dependencies = {
			"nvim-lua/plenary.nvim",
			"mfussenegger/nvim-dap",
		},
		opts = {
			ui = {
				border = "rounded",
				notification_style = "native",
			},
			decorations = {
				status_bar = {
					device = true,
					app_version = true,
				},
			},
			widget_guides = {
				enabled = true,
			},
			closing_tags = {
				highlight = "Comment",
				prefix = "// ",
				enabled = true,
			},
			dev_log = {
				enabled = true,
				filter = nil,
				notify_errors = false,
				open_cmd = "15split",
				focus_on_open = false,
				auto_flush = true,
			},
			dev_tools = {
				autostart = false,
				auto_open_browser = false,
			},
			outline = {
				open_cmd = "35vnew",
				auto_open = false,
			},
			debugger = {
				enabled = true,
				run_via_dap = true,
				register_configurations = function(_)
					pcall(require("dap.ext.vscode").load_launchjs)
				end,
			},
			lsp = {
				color = {
					enabled = true,
					background = false,
					foreground = false,
					virtual_text = true,
					virtual_text_str = "■",
				},
				on_attach = function(client, bufnr)
					-- 1. Auto-add const and fix lints before and after save
					vim.api.nvim_create_autocmd("BufWritePre", {
						buffer = bufnr,
						callback = function()
							pcall(apply_fix_all_on_save, bufnr)
						end,
					})

					vim.api.nvim_create_autocmd("BufWritePost", {
						buffer = bufnr,
						callback = function()
							local file = vim.api.nvim_buf_get_name(bufnr)
							if file and file ~= "" and file:match("%.dart$") then
								vim.fn.jobstart({ "dart", "fix", "--apply", file }, {
									on_exit = function(_, code)
										if code == 0 then
											vim.schedule(function()
												if vim.api.nvim_buf_is_valid(bufnr) then
													vim.cmd("checktime " .. bufnr)
												end
											end)
										end
									end,
								})
							end
						end,
					})

					-- 2. Configure diagnostics display (VS Code style inline hints & float)
					vim.diagnostic.config({
						virtual_text = {
							prefix = "●",
							source = "if_many",
						},
						float = {
							border = "rounded",
							source = "always",
							header = " 🚨 Problem Details ",
							prefix = " ",
						},
						signs = true,
						underline = true,
						update_in_insert = false,
						severity_sort = true,
					})

					-- 3. Enable inlay hints for Dart
					if vim.lsp.inlay_hint and client.supports_method("textDocument/inlayHint") then
						pcall(vim.lsp.inlay_hint.enable, true, { bufnr = bufnr })
					end

					-- 4. Auto show problem popup window on cursor pause (VS Code style)
					vim.api.nvim_create_autocmd("CursorHold", {
						buffer = bufnr,
						callback = function()
							pcall(vim.diagnostic.open_float, {
								bufnr = bufnr,
								focusable = false,
								close_events = { "BufLeave", "CursorMoved", "InsertEnter", "FocusLost" },
								border = "rounded",
								source = "always",
								scope = "line",
							})
						end,
					})
				end,
				settings = {
					showTodos = true,
					completeFunctionCalls = false,
					enableSnippets = true,
					updateImportsOnRename = true,
					enableSdkFormatter = true,
					documentation = "full",
					suggestFromUnimportedLibraries = true,
					closingLabels = true,
					includeDependenciesInWorkspaceSymbols = true,
					lineLength = 120,
				},
			},
		},
		config = function(_, opts)
			-- Filter out -32007 "File is not being analyzed" error notifications after noice/snacks setup
			if not vim.g._flutter_notify_filtered then
				vim.g._flutter_notify_filtered = true
				local _notify = vim.notify
				vim.notify = function(msg, level, n_opts)
					if type(msg) == "string" and (msg:match("%-32007") or msg:match("File is not being analyzed")) then
						return
					end
					return _notify(msg, level, n_opts)
				end
			end

			require("flutter-tools").setup(opts)

			-- Auto-scan for VM service on interval
			local timer = vim.uv.new_timer()
			timer:start(1000, 3000, vim.schedule_wrap(function()
				local vm_service = require("flutter-tools.vm_service")
				if not vm_service.is_connected() then
					auto_discover_vm_service()
				end
			end))

			-- DAP output / uri listeners
			local dap_ok, dap = pcall(require, "dap")
			if dap_ok and dap.listeners then
				dap.listeners.after.event_dart_debuggerUris = dap.listeners.after.event_dart_debuggerUris or {}
				dap.listeners.after.event_dart_debuggerUris["flutter_auto_jump"] = function(_, body)
					if body and body.vmServiceUri then
						require("flutter-tools.vm_service").connect(body.vmServiceUri)
					end
				end

				dap.listeners.after.event_output = dap.listeners.after.event_output or {}
				dap.listeners.after.event_output["flutter_runtime_error_popup"] = function(_, body)
					if body and body.output then
						local text = body.output
						if text:match("EXCEPTION CAUGHT") or text:match("Unhandled exception:") or text:match("Exception:") or text:match("Assertion failed:") then
							pcall(require("flutter-tools.vm_service").handle_stderr_error_event, text)
						end
					end
				end
			end
			-- Register FlutterDevToolsWebView & FlutterLogFloat commands
			vim.api.nvim_create_user_command("FlutterDevToolsWebView", open_devtools_webview, {
				desc = "Open Flutter DevTools in a standalone WebView window",
			})
			vim.api.nvim_create_user_command("FlutterLogFloat", toggle_flutter_log_float, {
				desc = "Toggle Flutter App Output Floating Window",
			})
		end,
		keys = {
			{ "<leader>F", "", desc = "+Flutter", mode = { "n", "v" } },
			{ "<leader>Fs", "<cmd>FlutterRun<cr>", desc = "Flutter Run (Start)" },
			{ "<leader>Fr", "<cmd>FlutterReload<cr>", desc = "Flutter Hot Reload" },
			{ "<leader>FR", "<cmd>FlutterRestart<cr>", desc = "Flutter Hot Restart" },
			{ "<leader>Fq", "<cmd>FlutterQuit<cr>", desc = "Flutter Quit" },
			{ "<leader>Fd", "<cmd>FlutterDevices<cr>", desc = "Flutter Select Device" },
			{ "<leader>Fe", "<cmd>FlutterEmulators<cr>", desc = "Flutter Emulators" },
			{ "<leader>Fi", toggle_inspect_widget, desc = "Toggle Tap-to-Inspect Widget Mode on Device" },
			{ "<leader>Fo", "<cmd>FlutterOutlineToggle<cr>", desc = "Flutter Widget Tree Outline" },
			{ "<leader>Fv", open_devtools_webview, desc = "Flutter Open DevTools (WebView)" },
			{ "<leader>Fl", toggle_flutter_log_float, desc = "Flutter Toggle Dev Log (Float)" },
			{ "<leader>Fp", "<cmd>FlutterPubGet<cr>", desc = "Flutter Pub Get" },
			{ "<leader>FP", "<cmd>FlutterPubUpgrade<cr>", desc = "Flutter Pub Upgrade" },
			{ "<leader>Ff", function() run_dart_fix(true) end, desc = "Dart Fix: Auto-fix current file" },
			{ "<leader>FF", function() run_dart_fix(false) end, desc = "Dart Fix: Auto-fix entire project" },
			{ "<leader>Fw", function()
				vim.lsp.buf.code_action({
					filter = function(action)
						local title = action.title:lower()
						return title:match("wrap") or title:match("remove") or title:match("extract") or title:match("const")
					end,
					apply = false,
				})
			end, desc = "Flutter Quick Wrap / Widget Action" },
		},
	},
}
