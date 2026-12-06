-- neotex.plugins.ai.claude.commands.picker.display.entries
-- Entry creation for telescope picker with hierarchical display

local M = {}

-- Dependencies
local scan = require("neotex.plugins.ai.claude.commands.picker.utils.scan")
local metadata = require("neotex.plugins.ai.claude.commands.picker.artifacts.metadata")
local helpers = require("neotex.plugins.ai.claude.commands.picker.utils.helpers")

--- Format hook event header for display
--- @param event_name string Hook event name
--- @param indent_char string Tree character (├─ or └─)
--- @param event_hooks table Array of hooks associated with this event
--- @param is_event_local boolean|nil Whether the event itself is from local settings
--- @return string Formatted display string
local function format_hook_event(event_name, indent_char, event_hooks, is_event_local)
  local prefix = " "

  local registry = require("neotex.plugins.ai.claude.commands.picker.artifacts.registry")
  local description = ""
  if registry.HOOK_EVENT_DESCRIPTIONS and registry.HOOK_EVENT_DESCRIPTIONS[event_name] then
    description = registry.HOOK_EVENT_DESCRIPTIONS[event_name].short
  end

  return string.format(
    "%s  %s %-37s %s",
    prefix,
    indent_char,
    event_name,
    description
  )
end

--- Format command entry for display
--- @param command table Command data
--- @param indent_char string Tree character
--- @param is_dependent boolean Whether this is a dependent command
--- @return string Formatted display string
local function format_command(command, indent_char, is_dependent)
  local prefix = " "
  local description = command.description or ""

  if is_dependent then
    return string.format(
      "%s   %s %-37s %s",
      prefix,
      indent_char,
      command.name,
      description
    )
  else
    return string.format(
      "%s %s %-38s %s",
      prefix,
      indent_char,
      command.name,
      description
    )
  end
end

--- Create entries for context section
--- Scans .opencode/context/ for all markdown files
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_context_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  local context_files = scan.scan_context_directory(base_dir, project_dir, global_dir)

  if #context_files > 0 then
    -- Group files by category
    local by_category = {}
    for _, file in ipairs(context_files) do
      if not by_category[file.category] then
        by_category[file.category] = {}
      end
      table.insert(by_category[file.category], file)
    end

    -- Process categories in order
    local categories = { "core", "project" }
    local all_entries_added = {}

    for _, category in ipairs(categories) do
      local files = by_category[category]
      if files and #files > 0 then
        -- Add subheading for this category
        local category_display = category:sub(1, 1):upper() .. category:sub(2)

        -- Add entries for this category
        for i, file in ipairs(files) do
          local is_last = (i == #files)
          local indent_char = helpers.get_tree_char(is_last)
          local display_name = file.subpath:gsub("/", " > ")
          local description = metadata.parse_context_description(file.filepath)

          table.insert(all_entries_added, {
            display = helpers.format_display(
              " ",
              " " .. indent_char,
              display_name,
              description
            ),
            entry_type = "context",
            name = file.name,
            filepath = file.filepath,
            category = file.category,
            subpath = file.subpath,
            is_local = file.is_local,
            ordinal = "zzzz_context_" .. category .. "_" .. file.subpath:gsub("/", "_")
          })
        end

        -- Insert category subheading (will appear before entries due to reverse order)
        table.insert(all_entries_added, {
          is_subheading = true,
          name = "~~~context_" .. category .. "_heading",
          display = string.format("  %s", category_display),
          entry_type = "subheading",
          ordinal = "zzzz_context_sub_" .. category
        })
      end
    end

    -- Reverse to maintain correct order (since create_picker_entries reverses everything)
    for i = #all_entries_added, 1, -1 do
      table.insert(entries, all_entries_added[i])
    end

    -- Add main heading
    table.insert(entries, {
      is_heading = true,
      name = "~~~context_heading",
      display = string.format("%-40s %s", "[Context]", "Knowledge base and standards"),
      entry_type = "heading",
      ordinal = "context",
      config = config,
    })
  end

  return entries
end

--- Create entries for memory section
--- Scans .opencode/memory/10-Memories/ and 20-Indices/
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_memory_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  -- Scan 10-Memories/ for MEM-*.md files
  local local_memories = {}
  local global_memories = {}

  local local_mem_path = project_dir .. "/" .. base_dir .. "/memory/10-Memories"
  local global_mem_path = global_dir .. "/" .. base_dir .. "/memory/10-Memories"

  -- Scan local memories
  if vim.fn.isdirectory(local_mem_path) == 1 then
    local files = vim.fn.glob(local_mem_path .. "/MEM-*.md", false, true)
    for _, filepath in ipairs(files) do
      local filename = vim.fn.fnamemodify(filepath, ":t")
      local date_str, num = filename:match("MEM%-(%d%d%d%d%-%d%d%-%d%d)%-(%d+)%.md$")
      if date_str then
        table.insert(local_memories, {
          name = filename:gsub("%.md$", ""),
          filepath = filepath,
          date = date_str,
          num = tonumber(num),
          is_local = true,
        })
      end
    end
  end

  -- Scan global memories
  if vim.fn.isdirectory(global_mem_path) == 1 then
    local files = vim.fn.glob(global_mem_path .. "/MEM-*.md", false, true)
    for _, filepath in ipairs(files) do
      local filename = vim.fn.fnamemodify(filepath, ":t")
      local date_str, num = filename:match("MEM%-(%d%d%d%d%-%d%d%-%d%d)%-(%d+)%.md$")
      if date_str then
        -- Check if already in local
        local exists = false
        for _, local_mem in ipairs(local_memories) do
          if local_mem.name == filename:gsub("%.md$", "") then
            exists = true
            break
          end
        end
        if not exists then
          table.insert(global_memories, {
            name = filename:gsub("%.md$", ""),
            filepath = filepath,
            date = date_str,
            num = tonumber(num),
            is_local = false,
          })
        end
      end
    end
  end

  -- Merge memories
  local all_memories = {}
  vim.list_extend(all_memories, local_memories)
  vim.list_extend(all_memories, global_memories)

  -- Sort reverse-chronologically (newest first)
  table.sort(all_memories, function(a, b)
    if a.date ~= b.date then
      return a.date > b.date  -- Reverse chronological
    end
    return a.num > b.num
  end)

  -- Check for index.md in 20-Indices/
  local index_entries = {}
  local local_index = project_dir .. "/" .. base_dir .. "/memory/20-Indices/index.md"
  local global_index = global_dir .. "/" .. base_dir .. "/memory/20-Indices/index.md"
  local index_path = nil
  local index_is_local = false

  if vim.fn.filereadable(local_index) == 1 then
    index_path = local_index
    index_is_local = true
  elseif vim.fn.filereadable(global_index) == 1 then
    index_path = global_index
    index_is_local = false
  end

  if index_path then
    table.insert(index_entries, {
      display = helpers.format_display(
        " ",
        " ├─",
        "Index",
        "Memory index and navigation"
      ),
      entry_type = "memory",
      name = "index",
      filepath = index_path,
      is_local = index_is_local,
      ordinal = "zzzz_memory_index"
    })
  end

  -- Create memory entries
  if #all_memories > 0 then
    for i, mem in ipairs(all_memories) do
      local is_last = (i == #all_memories)
      local indent_char = helpers.get_tree_char(is_last)
      local title = metadata.parse_memory_title(mem.filepath)
      local display_name = mem.date .. ": " .. title

      table.insert(entries, {
        display = helpers.format_display(
          " ",
          " " .. indent_char,
          display_name,
          ""
        ),
        entry_type = "memory",
        name = mem.name,
        filepath = mem.filepath,
        date = mem.date,
        is_local = mem.is_local,
        ordinal = "zzzz_memory_" .. mem.date .. "_" .. string.format("%03d", mem.num)
      })
    end

    -- Add index entry if exists
    for _, idx_entry in ipairs(index_entries) do
      table.insert(entries, idx_entry)
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~memories_heading",
      display = string.format("%-40s %s", "[Memories]", "Knowledge memories"),
      entry_type = "heading",
      ordinal = "memories",
      config = config,
    })
  end

  return entries
end

--- Create entries for rules section
--- Scans .opencode/rules/ for *.md files
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_rules_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  local local_rules = scan.scan_directory(project_dir .. "/" .. base_dir .. "/rules", "*.md")
  local global_rules = scan.scan_directory(global_dir .. "/" .. base_dir .. "/rules", "*.md")
  local all_rules = scan.merge_artifacts(local_rules, global_rules)

  if #all_rules > 0 then
    table.sort(all_rules, function(a, b) return a.name < b.name end)

    for i, rule in ipairs(all_rules) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)
      local description = metadata.parse_rule_description(rule.filepath)

      table.insert(entries, {
        display = helpers.format_display(
          " ",
          " " .. indent_char,
          rule.name,
          description
        ),
        entry_type = "rule",
        name = rule.name,
        filepath = rule.filepath,
        is_local = rule.is_local,
        ordinal = "zzzz_rule_" .. rule.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~rules_heading",
      display = string.format("%-40s %s", "[Rules]", "Behavioral rules and standards"),
      entry_type = "heading",
      ordinal = "rules",
      config = config,
    })
  end

  return entries
end

--- Create entries for docs section
--- Only shows docs/README.md (not all .md files in docs/)
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_docs_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  -- Only show docs/README.md (not all .md files in docs/)
  local readme_path = nil
  local is_local = false
  local local_readme = project_dir .. "/" .. base_dir .. "/docs/README.md"
  local global_readme = global_dir .. "/" .. base_dir .. "/docs/README.md"

  if vim.fn.filereadable(local_readme) == 1 then
    readme_path = local_readme
    is_local = true
  elseif vim.fn.filereadable(global_readme) == 1 then
    readme_path = global_readme
    is_local = false
  end

  if readme_path then
    local description = metadata.parse_doc_description(readme_path)

    table.insert(entries, {
      display = helpers.format_display(
        " ",
        " " .. helpers.get_tree_char(true),
        "README",
        description
      ),
      entry_type = "doc",
      name = "README",
      filepath = readme_path,
      is_local = is_local,
      ordinal = "zzzz_doc_README"
    })

    table.insert(entries, {
      is_heading = true,
      name = "~~~docs_heading",
      display = string.format("%-40s %s", "[Docs]", "Integration guides"),
      entry_type = "heading",
      ordinal = "docs",
      config = config,
    })
  end

  return entries
end

--- Create entries for lib section
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_lib_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  local local_lib = scan.scan_directory(project_dir .. "/" .. base_dir .. "/lib", "*.sh")
  local global_lib = scan.scan_directory(global_dir .. "/" .. base_dir .. "/lib", "*.sh")
  local all_lib = scan.merge_artifacts(local_lib, global_lib)

  if #all_lib > 0 then
    table.sort(all_lib, function(a, b) return a.name < b.name end)

    for i, lib in ipairs(all_lib) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)
      local description = metadata.parse_script_description(lib.filepath)

      table.insert(entries, {
        display = helpers.format_display(
          " ",
          " " .. indent_char,
          lib.name,
          description
        ),
        entry_type = "lib",
        name = lib.name,
        filepath = lib.filepath,
        is_local = lib.is_local,
        ordinal = "zzzz_lib_" .. lib.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~lib_heading",
      display = string.format("%-40s %s", "[Lib]", "Utility libraries"),
      entry_type = "heading",
      ordinal = "lib",
      config = config,
    })
  end

  return entries
end

--- Create entries for templates section
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_templates_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  local local_templates = scan.scan_directory(project_dir .. "/" .. base_dir .. "/templates", "*.yaml")
  local global_templates = scan.scan_directory(global_dir .. "/" .. base_dir .. "/templates", "*.yaml")
  local all_templates = scan.merge_artifacts(local_templates, global_templates)

  if #all_templates > 0 then
    table.sort(all_templates, function(a, b) return a.name < b.name end)

    for i, tmpl in ipairs(all_templates) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)
      local description = metadata.parse_template_description(tmpl.filepath)

      table.insert(entries, {
        display = helpers.format_display(
          " ",
          " " .. indent_char,
          tmpl.name,
          description
        ),
        entry_type = "template",
        name = tmpl.name,
        filepath = tmpl.filepath,
        is_local = tmpl.is_local,
        ordinal = "zzzz_template_" .. tmpl.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~templates_heading",
      display = string.format("%-40s %s", "[Templates]", "Workflow templates"),
      entry_type = "heading",
      ordinal = "templates",
      config = config,
    })
  end

  return entries
end

--- Create entries for scripts section
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_scripts_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  local local_scripts = scan.scan_directory(project_dir .. "/" .. base_dir .. "/scripts", "*.sh")
  local global_scripts = scan.scan_directory(global_dir .. "/" .. base_dir .. "/scripts", "*.sh")
  local all_scripts = scan.merge_artifacts(local_scripts, global_scripts)

  if #all_scripts > 0 then
    table.sort(all_scripts, function(a, b) return a.name < b.name end)

    for i, script in ipairs(all_scripts) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)
      local description = metadata.parse_script_description(script.filepath)

      table.insert(entries, {
        display = helpers.format_display(
          " ",
          " " .. indent_char,
          script.name,
          description
        ),
        entry_type = "script",
        name = script.name,
        filepath = script.filepath,
        is_local = script.is_local,
        ordinal = "zzzz_script_" .. script.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~scripts_heading",
      display = string.format("%-40s %s", "[Scripts]", "Standalone CLI tools"),
      entry_type = "heading",
      ordinal = "scripts",
      config = config,
    })
  end

  return entries
end

--- Create entries for tests section
--- @param config table|nil Picker configuration for config-aware path construction
--- @return table Array of entries
function M.create_tests_entries(config)
  local entries = {}
  local project_dir = vim.fn.getcwd()
  local global_dir = config and config.global_source_dir or scan.get_global_dir()
  local base_dir = config and config.base_dir or ".claude"

  local local_tests = scan.scan_directory(project_dir .. "/" .. base_dir .. "/tests", "test_*.sh")
  local global_tests = scan.scan_directory(global_dir .. "/" .. base_dir .. "/tests", "test_*.sh")
  local all_tests = scan.merge_artifacts(local_tests, global_tests)

  if #all_tests > 0 then
    table.sort(all_tests, function(a, b) return a.name < b.name end)

    for i, test in ipairs(all_tests) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)
      local description = metadata.parse_script_description(test.filepath)

      table.insert(entries, {
        display = helpers.format_display(
          " ",
          " " .. indent_char,
          test.name,
          description
        ),
        entry_type = "test",
        name = test.name,
        filepath = test.filepath,
        is_local = test.is_local,
        ordinal = "zzzz_test_" .. test.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~tests_heading",
      display = string.format("%-40s %s", "[Tests]", "Test suites"),
      entry_type = "heading",
      ordinal = "tests",
      config = config,
    })
  end

  return entries
end

--- Format skill entry for display
--- @param skill table Skill data
--- @param indent_char string Tree character (├─ or └─)
--- @return string Formatted display string
local function format_skill(skill, indent_char)
  local prefix = " "
  local description = skill.description or ""

  return string.format(
    "%s %s %-38s %s",
    prefix,
    indent_char,
    skill.name,
    description
  )
end

--- Format agent entry for display
--- @param agent table Agent data
--- @param indent_char string Tree character (├─ or └─)
--- @return string Formatted display string
local function format_agent(agent, indent_char)
  local prefix = " "
  local description = agent.description or ""

  return string.format(
    "%s %s %-38s %s",
    prefix,
    indent_char,
    agent.name,
    description
  )
end

--- Create entries for skills section
--- @param structure table Extended structure from parser
--- @param config table|nil Picker configuration for threading to heading entries
--- @return table Array of entries
function M.create_skills_entries(structure, config)
  local entries = {}
  local skills = structure.skills or {}

  if #skills > 0 then
    table.sort(skills, function(a, b) return a.name < b.name end)

    for i, skill in ipairs(skills) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)

      table.insert(entries, {
        display = format_skill(skill, indent_char),
        entry_type = "skill",
        name = skill.name,
        description = skill.description,
        allowed_tools = skill.allowed_tools,
        context = skill.context,
        filepath = skill.filepath,
        dirname = skill.dirname,
        is_local = skill.is_local,
        ordinal = "zzzz_skill_" .. skill.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~skills_heading",
      display = string.format("%-40s %s", "[Skills]", "Model-invoked capabilities"),
      entry_type = "heading",
      ordinal = "skills",
      config = config,
    })
  end

  return entries
end

--- Create entries for agents section
--- @param structure table Extended structure from parser
--- @param config table|nil Picker configuration for threading to heading entries
--- @return table Array of entries
function M.create_agents_entries(structure, config)
  local entries = {}
  local agents = structure.agents or {}

  if #agents > 0 then
    table.sort(agents, function(a, b) return a.name < b.name end)

    for i, agent in ipairs(agents) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)

      table.insert(entries, {
        display = format_agent(agent, indent_char),
        entry_type = "agent",
        name = agent.name,
        description = agent.description,
        filepath = agent.filepath,
        is_local = agent.is_local,
        ordinal = "zzzz_agent_" .. agent.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~agents_heading",
      display = string.format("%-40s %s", "[Agents]", "AI agent definitions"),
      entry_type = "heading",
      ordinal = "agents",
      config = config,
    })
  end

  return entries
end

--- Format root file entry for display
--- @param root_file table Root file data
--- @param indent_char string Tree character (├─ or └─)
--- @return string Formatted display string
local function format_root_file(root_file, indent_char)
  local prefix = " "
  local description = root_file.description or ""

  return string.format(
    "%s %s %-38s %s",
    prefix,
    indent_char,
    root_file.name,
    description
  )
end

--- Create entries for root files section
--- @param structure table Extended structure from parser
--- @param config table|nil Picker configuration for threading to heading entries
--- @return table Array of entries
function M.create_root_files_entries(structure, config)
  local entries = {}
  local root_files = structure.root_files or {}

  if #root_files > 0 then
    table.sort(root_files, function(a, b) return a.name < b.name end)

    for i, root_file in ipairs(root_files) do
      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)

      table.insert(entries, {
        display = format_root_file(root_file, indent_char),
        entry_type = "root_file",
        name = root_file.name,
        description = root_file.description,
        filepath = root_file.filepath,
        is_local = root_file.is_local,
        ordinal = "zzzz_root_file_" .. root_file.name
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~root_files_heading",
      display = string.format("%-40s %s", "[Root Files]", "Configuration files"),
      entry_type = "heading",
      ordinal = "root_files",
      config = config,
    })
  end

  return entries
end

--- Create entries for hooks section
--- @param structure table Extended structure from parser
--- @param config table|nil Picker configuration for threading to heading entries
--- @return table Array of entries
function M.create_hooks_entries(structure, config)
  local entries = {}
  local hook_events = structure.hook_events or {}
  local hooks = structure.hooks or {}
  local event_is_local_map = structure.event_is_local or {}

  if vim.tbl_count(hook_events) > 0 then
    local sorted_event_names = {}
    for event_name, _ in pairs(hook_events) do
      table.insert(sorted_event_names, event_name)
    end
    table.sort(sorted_event_names)

    for i, event_name in ipairs(sorted_event_names) do
      local event_hook_names = hook_events[event_name]

      local event_hooks = {}
      for _, hook_name in ipairs(event_hook_names) do
        for _, hook in ipairs(hooks) do
          if hook.name == hook_name then
            table.insert(event_hooks, hook)
            break
          end
        end
      end

      local is_first = (i == 1)
      local indent_char = helpers.get_tree_char(is_first)

      -- Get event-level locality
      local is_event_local = event_is_local_map[event_name]

      table.insert(entries, {
        name = event_name,
        display = format_hook_event(event_name, indent_char, event_hooks, is_event_local),
        is_primary = true,
        entry_type = "hook_event",
        hooks = event_hooks,
        is_event_local = is_event_local,
      })
    end

    table.insert(entries, {
      is_heading = true,
      name = "~~~hooks_heading",
      display = string.format("%-40s %s", "[Hook Events]", "Event-triggered scripts"),
      entry_type = "heading",
      ordinal = "hooks",
      config = config,
    })
  end

  return entries
end

--- Create entries for commands section
--- @param structure table Extended structure from parser
--- @param config table|nil Picker configuration for threading to heading entries
--- @return table Array of entries
function M.create_commands_entries(structure, config)
  local entries = {}

  local sorted_primary_names = {}
  for primary_name, _ in pairs(structure.primary_commands) do
    table.insert(sorted_primary_names, primary_name)
  end
  table.sort(sorted_primary_names)

  for _, primary_name in ipairs(sorted_primary_names) do
    local primary_data = structure.primary_commands[primary_name]
    local primary_command = primary_data.command
    local dependents = primary_data.dependents

    -- Insert dependents
    for i, dep in ipairs(dependents) do
      local is_last = (i == #dependents)
      local tree_char = is_last and "└─" or "├─"

      table.insert(entries, {
        name = dep.name,
        display = format_command(dep, tree_char, true),
        command = dep,
        parent_command = primary_command,
        is_primary = false,
        entry_type = "command",
        ordinal = "command_" .. primary_name .. "_dep_" .. dep.name
      })
    end

    -- Insert primary command
    local has_children = #dependents > 0
    local tree_char = has_children and "├─" or "└─"

    table.insert(entries, {
      name = primary_command.name,
      display = format_command(primary_command, tree_char, false),
      command = primary_command,
      is_primary = true,
      entry_type = "command",
      ordinal = "command_" .. primary_name
    })
  end

  table.insert(entries, {
    is_heading = true,
    name = "~~~commands_heading",
    display = string.format("%-40s %s", "[Commands]", "Slash commands"),
    entry_type = "heading",
    ordinal = "commands",
    config = config,
  })

  return entries
end

--- Create entries for extensions section
--- @param config table|nil Picker configuration with extensions_module
--- @return table Array of entries
function M.create_extensions_entries(config)
  local entries = {}

  -- Get extensions module from config or default to claude
  local extensions_module = config and config.extensions_module or "neotex.plugins.ai.claude.extensions"

  -- Try to load extensions module
  local ok, extensions = pcall(require, extensions_module)
  if not ok then
    return entries
  end

  local available = extensions.list_available()
  if #available == 0 then
    return entries
  end

  -- Sort by name
  table.sort(available, function(a, b) return a.name < b.name end)

  for i, ext in ipairs(available) do
    local is_first = (i == 1)
    local indent_char = helpers.get_tree_char(is_first)

    -- Asterisk prefix for active extensions (loaded and current)
    local prefix = (ext.status == "active") and "*" or " "

    -- Only show [update] indicator; active/inactive is conveyed by asterisk prefix
    local status_indicator = ext.status == "update-available" and "[update]" or ""

    local display = string.format(
      "%s %s %-28s %-10s %s",
      prefix,
      indent_char,
      ext.name,
      status_indicator,
      ext.description or ""
    )

    table.insert(entries, {
      display = display,
      entry_type = "extension",
      name = ext.name,
      description = ext.description,
      status = ext.status,
      version = ext.version,
      language = ext.language,
      ordinal = "zzzz_extension_" .. ext.name,
    })
  end

  if #entries > 0 then
    table.insert(entries, {
      is_heading = true,
      name = "~~~extensions_heading",
      display = string.format("%-40s %s", "[Extensions]", "Domain-specific capability packs"),
      entry_type = "heading",
      ordinal = "extensions"
    })
  end

  return entries
end

--- Create special entries (help and load core agent system)
--- @param config table|nil Picker configuration for threading to previewer
--- @return table Array of entries
function M.create_special_entries(config)
  local entries = {}

  table.insert(entries, {
    is_help = true,
    name = "~~~help",
    display = string.format(
      "%-40s %s",
      "[Keyboard Shortcuts]",
      "Help"
    ),
    command = nil,
    entry_type = "special",
    config = config,  -- Thread config for previewer access
  })

  -- SYNC OBLIGATION (read before editing any of the three bulk-operation special entries
  -- below): each entry's one-line `display` text, its `description`/`detail` preview payload
  -- (rendered by previewer.lua's shared `entry_type == "special"` branch), and the actual
  -- implementation function it names must all agree. A change to one without the other two is a
  -- defect -- this is exactly the bug this phase fixed (display/entries.lua:980-982 used to
  -- describe [Regenerate]'s behavior under [Reload All]'s name). [Reload All] describes
  -- `manager.resync_all`; [Regenerate] describes `manager.wipe`; [Global Update] describes
  -- `manager.resync_all` run per registered repo (repo_registry.lua's list()).
  --
  -- COHERENCE OBLIGATION across all three one-liners: each must make its SCOPE (current repo
  -- vs. all registered repos) and its DESTRUCTIVENESS unambiguous as the first thing it says,
  -- and no two may read as synonyms. [Reload All] and [Regenerate] are both current-repo-only;
  -- [Global Update] is the only cross-repo entry.
  --
  -- REDUNDANCY RULING (Decision 3, recorded here with its reasoning): keep both [Reload All] and
  -- [Regenerate] as separate entries, with destructiveness stated FIRST in both one-liners,
  -- rather than collapsing [Regenerate] into the [Reload All] submenu. Collapsing would bury a
  -- recovery operation two keypresses deep, and a third bulk entry (Global Update, below) lands
  -- in this same task, so a flat set of self-describing entries is more discoverable than one
  -- entry fronting a multi-item submenu. Renaming alone was rejected too: the defect was a false
  -- description, not an ambiguous name.
  --
  -- EXTENDED TO [Defaults] (M.create_defaults_entries, below this function): the same SYNC
  -- OBLIGATION covers its heading row and its per-governed-key child rows. A child row's
  -- `display` one-liner, its `detail` payload, and the `is_default_key` handler branch in
  -- picker/init.lua must all agree -- unlike the three entries below, [Defaults]' child-row
  -- content is generated from `loader.governed_keys()`, so the agreement is structural (the
  -- handler reads the same `key`/`label`/`allowed_values` fields the display builds from)
  -- rather than three independently hand-written descriptions.

  -- [Reload All] appears just above [Keyboard Shortcuts] (inserted after it due to descending
  -- sort). Non-destructive: force-resyncs every currently loaded extension in dependency order
  -- via manager.resync_all; never unloads, so there is no destructive intermediate state.
  table.insert(entries, {
    is_reload_all = true,
    name = "~~~reload_all",
    title = "[Reload All]",
    display = string.format(
      "%-40s %s",
      "[Reload All]",
      "Non-destructive, current repo only: force-resyncs all loaded extensions"
    ),
    entry_type = "special",
    description = "Non-destructive, current repo only: force-resyncs all loaded extensions",
    detail = {
      "What it does: force-resyncs every currently loaded extension in dependency order via",
      "manager.resync_all (manager.load(..., {force = true}) per extension).",
      "What it touches: the current repo only (vim.fn.getcwd()) -- every extension already",
      "loaded into it. For every REGISTERED repo's own loaded set, use [Global Update] instead.",
      "Destructive: no. Never unloads; each extension is re-loaded in place, so there is no",
      "intermediate \"everything unloaded\" state.",
      "Prompts: no confirmation dialog.",
    },
    config = config,
  })

  -- [Regenerate] appears just above [Reload All] (inserted after it due to descending sort).
  -- Destructive: wipes base_dir and rebuilds it from the surviving project-root extension
  -- manifest via manager.wipe (snapshot -> rm -rf base_dir -> regenerate -> restore
  -- settings.local.json and .syncprotect paths -> clear staging).
  table.insert(entries, {
    is_regenerate = true,
    name = "~~~regenerate",
    title = "[Regenerate]",
    display = string.format(
      "%-40s %s",
      "[Regenerate]",
      "Destructive (confirmation required), current repo only: wipe and rebuild"
    ),
    entry_type = "special",
    description = "Destructive (confirmation required), current repo only: wipe and rebuild",
    detail = {
      "What it does: wipes the deployed directory and rebuilds it from the surviving",
      "project-root extension manifest via manager.wipe (snapshot -> rm -rf -> regenerate ->",
      "restore settings.local.json and .syncprotect-listed paths -> clear staging).",
      "What it touches: the current repo only (vim.fn.getcwd()) -- same single-repo scope as",
      "[Reload All]; it does NOT reload any other repo's extension set, and it is NOT",
      "\"[Reload All] across every repo\" -- that is [Global Update]'s job, not this entry's.",
      "Destructive: yes. The deployed directory is deleted and rebuilt from scratch before",
      "being restored.",
      "Prompts: yes, confirmation is required before it proceeds.",
    },
    config = config,
  })

  -- [Global Update] appears just above [Regenerate] (inserted after it due to descending sort).
  -- Non-destructive, cross-repo: for every repo repo_registry.lua has on record, resyncs THAT
  -- repo's OWN loaded-extension set via the same non-destructive manager.resync_all path
  -- [Reload All] uses -- never manager.wipe, and never the current repo's extension set applied
  -- to other repos. A repo is registered the first time <leader>al loads an extension into it
  -- (see repo_registry.lua); the host repo (this ~/.config/nvim tree) is deliberately excluded
  -- from registration so this entry cannot recurse into itself.
  table.insert(entries, {
    is_global_update = true,
    name = "~~~global_update",
    title = "[Global Update]",
    display = string.format(
      "%-40s %s",
      "[Global Update]",
      "Non-destructive, all registered repos: resyncs each repo's own loaded extensions"
    ),
    entry_type = "special",
    description = "Non-destructive, all registered repos: resyncs each repo's own loaded"
      .. " extensions",
    detail = {
      "What it does: for every repo registered in repo_registry.lua, calls manager.resync_all",
      "scoped to THAT repo -- each repo gets its own loaded-extension set resynced, never the",
      "current repo's set applied elsewhere.",
      "What it touches: every registered repo (any repo <leader>al has previously loaded an",
      "extension into) except the host repo, which is never registered.",
      "Destructive: no. Uses the same non-destructive manager.resync_all path as [Reload All];",
      "never manager.wipe.",
      "Prompts: no confirmation dialog. An unreachable registered repo is skipped, reported,",
      "and pruned from the registry automatically rather than aborting the whole operation.",
      "Reports: one message with the total extension count resynced across all repos, plus an",
      "explicit per-repo failure list when any repo failed.",
    },
    config = config,
  })

  return entries
end

--- Create entries for the [Defaults] section: one heading row plus one actionable child row per
--- governed key (loader.governed_keys("settings.local.json")), each showing that key's current
--- source-store value. Built entirely from each descriptor's own `key`/`label`/`allowed_values`/
--- `help` fields, so adding a governed key to loader.lua's AUTHORITATIVE_ROOT_FILE_KEYS needs no
--- change here (this module stays key-agnostic).
---
--- Child rows carry `entry_type = "special"` and a `detail` payload rendered by previewer.lua's
--- existing shared `entry_type == "special"` branch (no previewer change needed -- see the
--- plan's Decision 3). The heading row follows the ordinary `is_heading` / `entry_type =
--- "heading"` pattern every other category heading uses.
---
--- SYNC OBLIGATION (same obligation entries.lua's special-entry definitions above already
--- state): each child row's `display` one-liner, its `detail` payload, and the `is_default_key`
--- handler in picker/init.lua that acts on it must all agree.
---
--- Degrades gracefully: when the template is unreadable, malformed, or a key is absent from it,
--- the child row still renders with an explicit "(unknown)" value marker rather than erroring or
--- being silently dropped.
--- @param config table|nil Picker configuration from shared.picker.config
--- @return table Array of entries (heading last, for descending-sort placement)
function M.create_defaults_entries(config)
  local entries = {}

  local loader = require("neotex.plugins.ai.shared.extensions.loader")
  local manifest = require("neotex.plugins.ai.shared.extensions.manifest")

  local settings_file = (config and config.settings_file) or "settings.local.json"
  local descriptors = loader.governed_keys(settings_file)

  -- Nothing governed for this preset's settings file (e.g. OpenCode's "settings.json", which
  -- AUTHORITATIVE_ROOT_FILE_KEYS declares no entries for -- D7's deliberate non-goal): render no
  -- section at all, not an empty heading with zero children.
  if #descriptors == 0 then
    return entries
  end

  -- manifest.get_extension needs the EXTENSION-SYSTEM config (global_extensions_dir), not the
  -- picker's own `config` (shared.picker.config, which has no such field -- confirmed
  -- empirically: passing the picker config directly always resolves to nil). Resolve it the
  -- same way picker/init.lua's is_default_key handler does: via the extensions module's sibling
  -- `.config` submodule, threading the picker's own global_source_dir through.
  local extensions_module = (config and config.extensions_module)
    or "neotex.plugins.ai.claude.extensions"
  local ok_ext_cfg, ext_config_mod = pcall(require, extensions_module .. ".config")
  local ext_config = ok_ext_cfg and ext_config_mod.get(config and config.global_source_dir)
  local core_ext = ext_config and manifest.get_extension("core", ext_config)
  local template_path = core_ext and core_ext.path
    and (core_ext.path .. "/root-files/" .. settings_file)

  local template = nil
  if template_path and vim.fn.filereadable(template_path) == 1 then
    local ok_decode, decoded = pcall(
      vim.json.decode,
      table.concat(vim.fn.readfile(template_path), "\n")
    )
    if ok_decode and type(decoded) == "table" then
      template = decoded
    end
  end

  for i, descriptor in ipairs(descriptors) do
    -- Matches the majority convention among sibling categories whose heading is inserted
    -- AFTER its children with no manual pre-reversal (scripts, tests, skills, agents, etc.):
    -- get_tree_char is passed `is_first`, not `is_last`, so the correct branch glyph survives
    -- create_picker_entries' own top-level reversal.
    local is_first = (i == 1)
    local indent_char = helpers.get_tree_char(is_first)

    local current_value = "(unknown)"
    if template and template[descriptor.key] ~= nil then
      current_value = tostring(template[descriptor.key])
    end

    table.insert(entries, {
      is_default_key = true,
      entry_type = "special",
      name = "~~~default_" .. descriptor.key,
      title = "[" .. descriptor.label .. "]",
      key = descriptor.key,
      label = descriptor.label,
      allowed_values = descriptor.allowed_values,
      display = helpers.format_display(" ", " " .. indent_char, descriptor.label, current_value),
      description = descriptor.label .. ": " .. current_value,
      detail = {
        "What it does: opens a choice list of this key's declared allowed values; selecting",
        "one writes it into the source-store settings.local.json template and resyncs the",
        "current repo so the change takes effect immediately.",
        "What it touches: the source-store template at",
        "agent-system/extensions/core/root-files/settings.local.json, then the current repo on",
        "resync. Every other key in the deployed settings file is left untouched.",
        "Destructive: no. The template is rewritten through merge.write_json (jq pretty-print),",
        "and only this one key changes.",
        "Scope: current repo only, on this reload. Another repo picks up the change only on its",
        "own next load, or via [Global Update] -- whose cross-repo reach is currently",
        "unreliable, because the repo registry it walks is measured incomplete.",
        "",
        descriptor.help,
      },
      config = config,
      ordinal = "~~~default_" .. descriptor.key,
    })
  end

  table.insert(entries, {
    is_heading = true,
    name = "~~~defaults_heading",
    display = string.format(
      "%-40s %s",
      "[Defaults]",
      "Governed session defaults -- current repo only, on reload"
    ),
    entry_type = "heading",
    ordinal = "defaults",
    config = config,
  })

  return entries
end

--- Create all picker entries from structure
--- Insertion order is REVERSED for descending sort: last inserted appears at TOP
--- @param structure table Extended structure from parser.get_extended_structure()
--- @param config table|nil Picker configuration from shared.picker.config
--- @return table Array of entries for telescope
function M.create_picker_entries(structure, config)
  local all_entries = {}

  -- Insert in reverse order (last inserted appears first with descending sort)

  -- 1. Special entries (appear at bottom)
  local special = M.create_special_entries(config)
  for _, entry in ipairs(special) do
    table.insert(all_entries, entry)
  end

  -- 1b. Defaults section (governed session defaults) -- adjacent to the bulk-operation special
  -- entries above, always shown regardless of whether any extension is loaded (this is a
  -- session-settings surface, not an artifact-browsing one, so it is not gated behind the
  -- "extensions loaded" check below).
  local defaults = M.create_defaults_entries(config)
  for _, entry in ipairs(defaults) do
    table.insert(all_entries, entry)
  end

  -- 2. Extensions section (always shown)
  local ext_entries = M.create_extensions_entries(config)
  for _, entry in ipairs(ext_entries) do
    table.insert(all_entries, entry)
  end

  -- Gate: only show artifact sections when extensions are loaded
  local extensions_module = config and config.extensions_module
    or "neotex.plugins.ai.claude.extensions"
  local ok, extensions = pcall(require, extensions_module)
  if not ok or #extensions.list_loaded() == 0 then
    return all_entries
  end

  -- 3. Docs section
  local docs = M.create_docs_entries(config)
  for _, entry in ipairs(docs) do
    table.insert(all_entries, entry)
  end

  -- 4. Context section
  local context = M.create_context_entries(config)
  for _, entry in ipairs(context) do
    table.insert(all_entries, entry)
  end

  -- 5. Lib section
  local lib = M.create_lib_entries(config)
  for _, entry in ipairs(lib) do
    table.insert(all_entries, entry)
  end

  -- 4. Templates section
  local templates = M.create_templates_entries(config)
  for _, entry in ipairs(templates) do
    table.insert(all_entries, entry)
  end

  -- 5. Scripts section
  local scripts = M.create_scripts_entries(config)
  for _, entry in ipairs(scripts) do
    table.insert(all_entries, entry)
  end

  -- 6. Tests section
  local tests = M.create_tests_entries(config)
  for _, entry in ipairs(tests) do
    table.insert(all_entries, entry)
  end

  -- 7. Rules section
  local rules = M.create_rules_entries(config)
  for _, entry in ipairs(rules) do
    table.insert(all_entries, entry)
  end

  -- 8. Memory section
  local memories = M.create_memory_entries(config)
  for _, entry in ipairs(memories) do
    table.insert(all_entries, entry)
  end

  -- 10. Hooks section
  local hooks = M.create_hooks_entries(structure, config)
  for _, entry in ipairs(hooks) do
    table.insert(all_entries, entry)
  end

  -- 11. Skills section
  local skills = M.create_skills_entries(structure, config)
  for _, entry in ipairs(skills) do
    table.insert(all_entries, entry)
  end

  -- 12. Agents section
  local agents = M.create_agents_entries(structure, config)
  for _, entry in ipairs(agents) do
    table.insert(all_entries, entry)
  end

  -- 13. Root Files section (between Agents and Commands)
  local root_files = M.create_root_files_entries(structure, config)
  for _, entry in ipairs(root_files) do
    table.insert(all_entries, entry)
  end

  -- 14. Commands section (appears at top)
  local commands = M.create_commands_entries(structure, config)
  for _, entry in ipairs(commands) do
    table.insert(all_entries, entry)
  end

  return all_entries
end

return M
