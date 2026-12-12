local cached_packages = nil
local cache_file = vim.fn.expand("~/.cache/nvim/top_pypi_packages.json")

local function ensure_top_packages()
	if cached_packages and #cached_packages > 0 then
		return cached_packages
	end

	if vim.fn.filereadable(cache_file) == 1 then
		local f = io.open(cache_file, "r")
		if f then
			local content = f:read("*a")
			f:close()
			local ok, data = pcall(vim.json.decode, content)
			if ok and data and data.rows then
				cached_packages = {}
				for _, r in ipairs(data.rows) do
					if r.project then
						table.insert(cached_packages, r.project)
					end
				end
				return cached_packages
			end
		end
	end

	-- Trigger background download if missing
	vim.fn.mkdir(vim.fn.expand("~/.cache/nvim"), "p")
	vim.fn.jobstart({
		"curl",
		"-sSL",
		"https://hugovk.dev/top-pypi-packages/top-pypi-packages-30-days.min.json",
		"-o",
		cache_file,
	}, {
		on_exit = function(_, code)
			if code == 0 then
				cached_packages = nil
			end
		end,
	})

	return {}
end

local function search_and_add_python_package(is_dev)
	local has_snacks, snacks = pcall(require, "snacks")
	if not has_snacks or not snacks.picker then
		-- Fallback to standard input if snacks not loaded
		vim.ui.input({ prompt = is_dev and "Add Dev Package (uv): " or "Add Package (uv): " }, function(input)
			if not input or input == "" then
				return
			end
			local pkg = vim.trim(input)
			local cmd = { "uv", "add" }
			if is_dev then
				table.insert(cmd, "--dev")
			end
			table.insert(cmd, pkg)
			vim.notify("Running uv add " .. pkg .. "...", vim.log.levels.INFO, { title = "uv add" })
			vim.fn.jobstart(cmd, {
				on_exit = function(_, code)
					if code == 0 then
						vim.notify("Successfully added " .. pkg .. "!", vim.log.levels.INFO, { title = "uv add" })
						vim.cmd("checktime")
					else
						vim.notify("Failed to add " .. pkg, vim.log.levels.ERROR, { title = "uv add" })
					end
				end,
			})
		end)
		return
	end

	snacks.picker({
		title = is_dev and "PyPI.org (Dev Dependency - uv)" or "PyPI.org (Dependency - uv)",
		live = true,
		finder = function(_, ctx)
			local query = ctx.filter.search
			local list = ensure_top_packages()
			local items = {}
			local seen = {}

			if query and #query > 0 then
				local q_clean = vim.trim(query)
				local q_lower = q_clean:lower()

				-- Always offer the exact query first so any package can be installed
				table.insert(items, {
					text = q_clean,
					is_exact = true,
				})
				seen[q_lower] = true

				-- Fuzzy/substring search in top packages
				local count = 0
				for _, name in ipairs(list) do
					local name_lower = name:lower()
					if name_lower:find(q_lower, 1, true) and not seen[name_lower] then
						seen[name_lower] = true
						table.insert(items, {
							text = name,
							is_exact = false,
						})
						count = count + 1
						if count >= 80 then
							break
						end
					end
				end
			else
				-- Initial top packages when search query is empty
				for i = 1, math.min(50, #list) do
					table.insert(items, {
						text = list[i],
						is_exact = false,
					})
				end
			end

			return items
		end,
		format = function(item, _)
			if item.is_exact then
				return {
					{ " ", "DiagnosticInfo" },
					{ item.text, "Title" },
					{ "  (exact / custom input)", "Comment" },
				}
			end
			return {
				{ " ", "Special" },
				{ item.text, "Title" },
			}
		end,
		preview = function(ctx)
			local pkg = ctx.item and ctx.item.text
			if not pkg or pkg == "" then
				ctx.preview:set_lines({})
				return
			end

			local handle = io.popen("curl -s --connect-timeout 2 --max-time 4 'https://pypi.org/pypi/" .. vim.fn.escape(pkg, "'") .. "/json'")
			if not handle then
				ctx.preview:set_lines({ "Package: " .. pkg })
				return
			end
			local res = handle:read("*a")
			handle:close()

			local ok, data = pcall(vim.json.decode, res)
			if ok and data and type(data.info) == "table" then
				local info = data.info
				local lines = {
					"Package: " .. tostring(info.name or pkg),
					"Version: " .. tostring(info.version or "unknown"),
					"",
					"Summary:",
					"  " .. tostring(info.summary or "No summary available"),
					"",
					"Home Page: " .. tostring(info.home_page or (type(info.project_urls) == "table" and info.project_urls.Homepage) or "N/A"),
					"Author:    " .. tostring(info.author or "N/A"),
					"License:   " .. tostring(info.license or "N/A"),
				}
				if type(info.requires_dist) == "table" and #info.requires_dist > 0 then
					table.insert(lines, "")
					table.insert(lines, "Dependencies (" .. #info.requires_dist .. "):")
					for i = 1, math.min(10, #info.requires_dist) do
						table.insert(lines, "  • " .. tostring(info.requires_dist[i]))
					end
					if #info.requires_dist > 10 then
						table.insert(lines, "  ... and " .. (#info.requires_dist - 10) .. " more")
					end
				end
				ctx.preview:set_lines(lines)
			else
				ctx.preview:set_lines({
					"Package: " .. pkg,
					"",
					"Status: Not yet queried / Not found in PyPI.",
					"Press <Enter> to run: uv add " .. (is_dev and "--dev " or "") .. pkg,
				})
			end
		end,
		confirm = function(picker, item)
			picker:close()
			if not item or not item.text or item.text == "" then
				return
			end
			local pkg = item.text
			local cmd = { "uv", "add" }
			if is_dev then
				table.insert(cmd, "--dev")
			end
			table.insert(cmd, pkg)

			vim.notify("Adding " .. pkg .. " via uv add...", vim.log.levels.INFO, { title = "uv add" })

			vim.fn.jobstart(cmd, {
				stdout_buffered = true,
				stderr_buffered = true,
				on_exit = function(_, code, _)
					if code == 0 then
						vim.notify("Successfully added " .. pkg .. "!", vim.log.levels.INFO, { title = "uv add" })
						vim.cmd("checktime")
					else
						vim.notify("Failed to add " .. pkg .. ". Check terminal logs.", vim.log.levels.ERROR, { title = "uv add" })
					end
				end,
			})
		end,
	})
end

return {
	{
		"folke/which-key.nvim",
		opts = function(_, opts)
			local keys = {
				{
					"<leader>xa",
					function()
						search_and_add_python_package(false)
					end,
					desc = "PyPI: Search & Add Dependency (uv)",
				},
				{
					"<leader>xA",
					function()
						search_and_add_python_package(true)
					end,
					desc = "PyPI: Search & Add Dev Dependency (uv)",
				},
				{
					"<leader>pa",
					function()
						search_and_add_python_package(false)
					end,
					desc = "PyPI: Search & Add Dependency (uv)",
				},
				{
					"<leader>pA",
					function()
						search_and_add_python_package(true)
					end,
					desc = "PyPI: Search & Add Dev Dependency (uv)",
				},
			}
			for _, k in ipairs(keys) do
				table.insert(opts.spec or {}, k)
			end
		end,
		keys = {
			{
				"<leader>xa",
				function()
					search_and_add_python_package(false)
				end,
				desc = "PyPI: Search & Add Dependency (uv)",
			},
			{
				"<leader>xA",
				function()
					search_and_add_python_package(true)
				end,
				desc = "PyPI: Search & Add Dev Dependency (uv)",
			},
			{
				"<leader>pa",
				function()
					search_and_add_python_package(false)
				end,
				desc = "PyPI: Search & Add Dependency (uv)",
			},
			{
				"<leader>pA",
				function()
					search_and_add_python_package(true)
				end,
				desc = "PyPI: Search & Add Dev Dependency (uv)",
			},
		},
	},
}
