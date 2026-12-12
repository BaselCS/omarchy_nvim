return {
	{
		"saghen/blink.cmp",
		opts = function(_, opts)
			opts.signature = opts.signature or {}
			opts.signature.enabled = true

			opts.completion = opts.completion or {}
			opts.completion.list = opts.completion.list or {}
			opts.completion.list.selection = opts.completion.list.selection or {}
			opts.completion.list.selection.preselect = false
			opts.completion.list.selection.auto_insert = false

			opts.completion.accept = opts.completion.accept or {}
			opts.completion.accept.auto_brackets = opts.completion.accept.auto_brackets or {}
			opts.completion.accept.auto_brackets.enabled = true

			-- Enable auto_brackets for constructors (like Flutter widgets Text, Container, SizedBox)
			local ok_utils, bracket_utils = pcall(require, "blink.cmp.completion.brackets.utils")
			if ok_utils and bracket_utils.can_have_brackets and not bracket_utils._constructor_patched then
				bracket_utils._constructor_patched = true
				local kinds = require("blink.cmp.types").CompletionItemKind
				local orig_can_have_brackets = bracket_utils.can_have_brackets
				bracket_utils.can_have_brackets = function(item, brackets_for_filetype)
					if item.kind == kinds.Constructor then
						return true
					end
					return orig_can_have_brackets(item, brackets_for_filetype)
				end
			end

			opts.keymap = opts.keymap or {}
			opts.keymap.preset = "enter"
			opts.keymap["<CR>"] = {
				"accept",
				LazyVim.cmp.map({ "ai_accept" }),
				"fallback",
			}
			opts.keymap["<C-j>"] = { "select_next", "fallback" }
			opts.keymap["<C-k>"] = { "select_prev", "show_signature", "hide_signature", "fallback" }
			opts.keymap["<Tab>"] = {
				"select_next",
				"snippet_forward",
				LazyVim.cmp.map({ "ai_accept" }),
				"fallback",
			}
			opts.keymap["<S-Tab>"] = {
				"select_prev",
				"snippet_backward",
				"fallback",
			}
			opts.keymap["<Down>"] = { "select_next", "fallback" }
			opts.keymap["<Up>"] = { "select_prev", "fallback" }
			opts.keymap["<C-n>"] = { "select_next", "fallback" }
			opts.keymap["<C-p>"] = { "select_prev", "fallback" }

			-- Resilient keymap restoration across all buffers and after external unmaps:
			local ok, apply = pcall(require, "blink.cmp.keymap.apply")
			if ok and apply.keymap_to_current_buffer and not apply._resilient_patched then
				apply._resilient_patched = true

				local keymap = require("blink.cmp.keymap")
				local cfg = require("blink.cmp.config")
				local fallback_mod = require("blink.cmp.keymap.fallback")
				local DESC_PREFIX = apply.DESC_PREFIX

				local snippet_commands = {
					"snippet_forward",
					"snippet_backward",
					"show_signature",
					"hide_signature",
					"scroll_signature_up",
					"scroll_signature_down",
				}

				local function get_desc(commands)
					local parts = {}
					for _, cmd in ipairs(commands) do
						if cmd ~= "fallback" and cmd ~= "fallback_to_mappings" then
							if type(cmd) == "string" then
								local r = cmd:gsub("_", " "):gsub("(%a)(%w*)", function(first, rest)
									return first:upper() .. rest
								end)
								table.insert(parts, r)
							elseif type(cmd) == "function" then
								table.insert(parts, "<Custom Fn>")
							end
						end
					end
					if #parts == 0 then
						return DESC_PREFIX .. "No-op"
					end
					return DESC_PREFIX .. table.concat(parts, ", ")
				end

				apply.keymap_to_current_buffer = function(keys_to_commands)
					if not cfg.enabled() then
						return
					end

					-- Always fetch latest configured mappings so new buffers never get stale keymaps
					keys_to_commands = keymap.get_mappings(cfg.keymap, "default")

					local buf_keymaps = vim.api.nvim_buf_get_keymap(0, "i")
					local mapped = {}
					for _, m in ipairs(buf_keymaps) do
						if m.desc and vim.startswith(m.desc, DESC_PREFIX) then
							mapped[vim.api.nvim_replace_termcodes(m.lhs, true, true, true)] = true
						end
					end

					local all_present = true
					for k, _ in pairs(keys_to_commands) do
						if not mapped[vim.api.nvim_replace_termcodes(k, true, true, true)] then
							all_present = false
							break
						end
					end

					if all_present then
						return
					end

					-- Clean stale partial mappings
					for _, m in ipairs(buf_keymaps) do
						if m.desc and vim.startswith(m.desc, DESC_PREFIX) then
							pcall(vim.keymap.del, "i", m.lhs, { buffer = 0 })
						end
					end
					for _, m in ipairs(vim.api.nvim_buf_get_keymap(0, "s")) do
						if m.desc and vim.startswith(m.desc, DESC_PREFIX) then
							pcall(vim.keymap.del, "s", m.lhs, { buffer = 0 })
						end
					end

					-- Apply insert mode mappings
					for key, commands in pairs(keys_to_commands) do
						local fallback = fallback_mod.wrap("i", key)
						apply.set("i", key, function()
							if not cfg.enabled() then
								return fallback()
							end

							for _, command in ipairs(commands) do
								if command == "fallback" or command == "fallback_to_mappings" then
									return fallback(command == "fallback_to_mappings")
								elseif type(command) == "function" then
									local ret = command(require("blink.cmp"))
									if type(ret) == "string" then
										return ret
									end
									if ret then
										return
									end
								elseif require("blink.cmp")[command]() then
									return
								end
							end
						end, get_desc(commands))
					end

					-- Apply snippet mode mappings
					for key, commands in pairs(keys_to_commands) do
						if apply.has_snippet_commands(commands) then
							local fallback = fallback_mod.wrap("s", key)
							apply.set("s", key, function()
								if not cfg.enabled() then
									return fallback()
								end

								for _, command in ipairs(commands) do
									if command == "fallback" or command == "fallback_to_mappings" then
										return fallback(command == "fallback_to_mappings")
									elseif type(command) == "function" then
										if command(require("blink.cmp")) then
											return
										end
									elseif vim.tbl_contains(snippet_commands, command) then
										if require("blink.cmp")[command]() then
											return
										end
									end
								end
							end, get_desc(commands))
						end
					end
				end

				-- Auto-ensure keymaps on buffer enter as well as insert enter
				vim.api.nvim_create_autocmd({ "BufEnter", "InsertEnter" }, {
					callback = function()
						if cfg.enabled() then
							apply.keymap_to_current_buffer()
						end
					end,
				})
			end

			return opts
		end,
	},
}
