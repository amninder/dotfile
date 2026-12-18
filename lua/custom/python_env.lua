-- Resolve the Python interpreter a buffer/workspace should be analysed with,
-- so LSP diagnostics (pyright) see the libraries installed in its virtualenv.
--
-- Order of preference:
--   1. an activated environment ($VIRTUAL_ENV, then $CONDA_PREFIX)
--   2. a project-local venv (.venv / venv / .env), searched upward from the
--      workspace root, so it also works from monorepo subdirectories
--   3. the system python3 / python on $PATH
local M = {}

local venv_dirs = { '.venv', 'venv', '.env' }

local function exe(path)
  return vim.fn.executable(path) == 1
end

--- Interpreter of the active virtualenv/conda env, if any.
---@return string|nil
local function active_env_python()
  for _, var in ipairs { 'VIRTUAL_ENV', 'CONDA_PREFIX' } do
    local prefix = vim.env[var]
    if prefix and prefix ~= '' then
      local py = prefix .. '/bin/python'
      if exe(py) then
        return py
      end
    end
  end
end

--- Interpreter of a project-local venv, searching upward from `start`.
---@param start string directory to start from
---@return string|nil
local function project_venv_python(start)
  local found = vim.fs.find(function(name, path)
    if not vim.tbl_contains(venv_dirs, name) then
      return false
    end
    return exe(vim.fs.joinpath(path, name, 'bin', 'python'))
  end, { path = start, upward = true, type = 'directory' })[1]
  if found then
    return found .. '/bin/python'
  end
end

---@param start string|nil workspace root or any directory (defaults to cwd)
---@return string
function M.python_path(start)
  start = (start and start ~= '') and start or vim.fn.getcwd()
  local py = active_env_python() or project_venv_python(start)
  if py then
    return py
  end
  local system = vim.fn.exepath 'python3'
  if system == '' then
    system = vim.fn.exepath 'python'
  end
  return system ~= '' and system or 'python'
end

return M
