local M = {}

local defaults = {
  roots = {},
  include_hidden = false,
  recursive = true,
  max_depth = 3,
  root_markers = {},
  picker = {},
  session = {
    enabled = false,
    dir = nil,
  },
  hooks = {
    before_switch = nil,
    after_switch = nil,
  },
}

local config = vim.deepcopy(defaults)
local projects_cache = nil

local function normalize(path)
  return vim.fs.normalize(path)
end

local function realpath(path)
  local normalized = normalize(path)
  return vim.uv.fs_realpath(normalized) or normalized
end

local function has_marker(path)
  if #config.root_markers == 0 then
    return true
  end

  for _, marker in ipairs(config.root_markers) do
    if vim.uv.fs_stat(path .. "/" .. marker) then
      return true
    end
  end

  return false
end

local function run_hook(hook_name, ctx)
  local hook = config.hooks and config.hooks[hook_name]
  if type(hook) ~= "function" then
    return
  end

  local ok, err = pcall(hook, ctx)
  if not ok then
    vim.notify("project_switcher hook error (" .. hook_name .. "): " .. tostring(err), vim.log.levels.ERROR)
  end
end

local function session_dir()
  local configured = config.session and config.session.dir
  if type(configured) == "string" and configured ~= "" then
    return normalize(configured)
  end
  return vim.fn.stdpath("state") .. "/project_sessions"
end

local function session_file_for(path)
  local escaped = realpath(path):gsub("[/\\:]", "%%")
  return session_dir() .. "/" .. escaped .. ".vim"
end

local function save_session_for(path)
  if not path or path == "" or vim.fn.isdirectory(path) ~= 1 then
    return
  end

  vim.fn.mkdir(session_dir(), "p")
  local sessionoptions = vim.o.sessionoptions
  vim.opt.sessionoptions:remove({ "terminal", "blank" })
  vim.cmd("silent! mksession! " .. vim.fn.fnameescape(session_file_for(path)))
  vim.o.sessionoptions = sessionoptions
end

local function modified_buffers()
  local names = {}
  for _, buf in ipairs(vim.fn.getbufinfo({ bufmodified = 1 })) do
    if vim.bo[buf.bufnr].buftype == "" then
      table.insert(names, buf.name ~= "" and vim.fn.fnamemodify(buf.name, ":~:.") or "[No Name]")
    end
  end
  return names
end

local function wipe_file_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if
      vim.api.nvim_buf_is_valid(buf)
      and vim.bo[buf].buflisted
      and vim.bo[buf].buftype == ""
      and not vim.bo[buf].modified
    then
      pcall(vim.api.nvim_buf_delete, buf, {})
    end
  end
end

local function load_session_for(path)
  if not path or path == "" then
    return
  end

  local session_file = session_file_for(path)
  if vim.fn.filereadable(session_file) == 1 then
    vim.cmd("silent! source " .. vim.fn.fnameescape(session_file))
  end
end

local function pad_right(text, width)
  local delta = width - vim.fn.strdisplaywidth(text)
  if delta <= 0 then
    return text
  end
  return text .. string.rep(" ", delta)
end

local function pad_left(text, width)
  local delta = width - vim.fn.strdisplaywidth(text)
  if delta <= 0 then
    return text
  end
  return string.rep(" ", delta) .. text
end

local ellipsis = "…"

local function truncate(text, max_width, from_left)
  if max_width <= 0 then
    return ""
  end
  if vim.fn.strdisplaywidth(text) <= max_width then
    return text
  end
  local ellipsis_width = vim.fn.strdisplaywidth(ellipsis)
  if max_width <= ellipsis_width then
    return string.rep(".", max_width)
  end

  local keep = max_width - ellipsis_width
  local char_count = vim.fn.strchars(text)
  for len = char_count - 1, 0, -1 do
    local part = from_left and vim.fn.strcharpart(text, char_count - len) or vim.fn.strcharpart(text, 0, len)
    if vim.fn.strdisplaywidth(part) <= keep then
      return from_left and ellipsis .. part or part .. ellipsis
    end
  end
  return ellipsis
end

local function fzf_lua_width()
  local ok, fzf_config = pcall(require, "fzf-lua.config")
  local winopts = ok and fzf_config.globals and fzf_config.globals.winopts
  return type(winopts) == "table" and winopts.width or nil
end

local function picker_content_width()
  local win_width = config.picker and config.picker.winopts and config.picker.winopts.width
  if type(win_width) ~= "number" or win_width <= 0 then
    win_width = fzf_lua_width()
  end
  if type(win_width) ~= "number" or win_width <= 0 then
    win_width = 0.8
  end
  local columns = vim.o.columns
  if win_width <= 1 then
    return math.floor(columns * win_width)
  end
  return math.min(math.floor(win_width), columns)
end

local function scan_projects()
  local projects = {}
  local seen = {}

  local function add_project(path, root)
    local key = realpath(path)
    if seen[key] then
      return
    end
    seen[key] = true
    table.insert(projects, {
      name = vim.fs.basename(path),
      path = path,
      root = root,
    })
  end

  local function scan_dir(dir, root, depth)
    if depth > config.max_depth then
      return
    end

    for name, entry_type in vim.fs.dir(dir) do
      local path = dir .. "/" .. name
      if entry_type ~= "directory" and entry_type ~= "file" then
        local stat = vim.uv.fs_stat(path)
        entry_type = stat and stat.type
      end
      if entry_type == "directory" then
        local hidden = name:sub(1, 1) == "."
        if config.include_hidden or not hidden then
          if has_marker(path) then
            add_project(path, root)
          elseif config.recursive then
            scan_dir(path, root, depth + 1)
          end
        end
      end
    end
  end

  for _, root in ipairs(config.roots) do
    local expanded_root = normalize(root)
    if vim.fn.isdirectory(expanded_root) == 1 then
      if has_marker(expanded_root) then
        add_project(expanded_root, expanded_root)
      else
        scan_dir(expanded_root, expanded_root, 1)
      end
    end
  end

  table.sort(projects, function(a, b)
    local an, bn = a.name:lower(), b.name:lower()
    if an == bn then
      return a.path < b.path
    end
    return an < bn
  end)

  return projects
end

local function ensure_projects_cache()
  if projects_cache == nil then
    projects_cache = scan_projects()
  end
  return projects_cache
end

function M.discover_projects()
  return ensure_projects_cache()
end

function M.refresh_projects()
  projects_cache = scan_projects()
  return projects_cache
end

function M.switch(project_path)
  if not project_path or project_path == "" then
    return
  end

  local target = normalize(project_path)
  if vim.fn.isdirectory(target) ~= 1 then
    vim.notify("project_switcher: invalid directory: " .. target, vim.log.levels.ERROR)
    return
  end

  local from = vim.fn.getcwd()
  if realpath(from) == realpath(target) then
    vim.notify("project_switcher: already in " .. target, vim.log.levels.INFO)
    return
  end

  local sessions = config.session and config.session.enabled
  if sessions then
    local modified = modified_buffers()
    if #modified > 0 then
      vim.notify(
        "project_switcher: save or discard changes before switching:\n" .. table.concat(modified, "\n"),
        vim.log.levels.WARN
      )
      return
    end
  end

  local ctx = { from = from, to = target }

  run_hook("before_switch", ctx)
  if sessions then
    save_session_for(from)
    wipe_file_buffers()
  end
  vim.cmd("cd " .. vim.fn.fnameescape(target))
  if sessions then
    load_session_for(target)
  end
  run_hook("after_switch", ctx)

  vim.notify("Switched project to " .. target, vim.log.levels.INFO)
end

function M.pick()
  local projects = ensure_projects_cache()
  if #projects == 0 then
    vim.notify("project_switcher: no projects found", vim.log.levels.WARN)
    return
  end

  local max_name_width, max_path_width = 0, 0
  local display_paths = {}
  for i, project in ipairs(projects) do
    display_paths[i] = vim.fn.fnamemodify(project.path, ":~")
    max_name_width = math.max(max_name_width, vim.fn.strdisplaywidth(project.name))
    max_path_width = math.max(max_path_width, vim.fn.strdisplaywidth(display_paths[i]))
  end

  local separator = "  "
  local chrome_padding = 6
  local content_width = math.max(1, picker_content_width() - chrome_padding)
  local separator_width = vim.fn.strdisplaywidth(separator)
  local name_col_width = math.min(max_name_width, math.max(8, math.floor(content_width * 0.4)))
  local path_col_width = math.min(max_path_width, math.max(0, content_width - name_col_width - separator_width))

  local lines = {}
  for i, project in ipairs(projects) do
    local name = pad_right(truncate(project.name, name_col_width, false), name_col_width)
    local display = "\27[1m" .. name .. "\27[0m"
    if path_col_width > 0 then
      display = display .. separator .. pad_left(truncate(display_paths[i], path_col_width, true), path_col_width)
    end
    table.insert(lines, project.path .. "\t" .. display)
  end

  local picker_opts = vim.tbl_deep_extend("force", {
    prompt = "Projects> ",
    fzf_opts = {
      ["--ansi"] = true,
      ["--delimiter"] = "\t",
      ["--with-nth"] = "2..",
    },
    actions = {
      ["default"] = function(selected)
        if not selected or #selected == 0 then
          return
        end
        local selected_path = vim.split(selected[1], "\t", { plain = true })[1]
        if not selected_path or selected_path == "" then
          return
        end
        M.switch(selected_path)
      end,
    },
  }, config.picker or {})

  require("fzf-lua").fzf_exec(lines, picker_opts)
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
  projects_cache = nil

  vim.api.nvim_create_user_command("ProjectSwitch", function(params)
    if params.args == "" then
      M.pick()
    else
      M.switch(params.args)
    end
  end, {
    nargs = "?",
    complete = function(arglead)
      local items = {}
      local lead = normalize(arglead)
      for _, project in ipairs(ensure_projects_cache()) do
        if arglead == "" or project.path:find(lead, 1, true) or project.name:find(arglead, 1, true) then
          table.insert(items, project.path)
        end
      end
      return items
    end,
  })

  local function discover_command()
    local refreshed = M.refresh_projects()
    vim.notify("project_switcher: refreshed " .. #refreshed .. " projects", vim.log.levels.INFO)
  end
  vim.api.nvim_create_user_command("ProjectDiscover", discover_command, {})
end

return M
