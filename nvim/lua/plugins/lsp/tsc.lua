-- TypeScript 7 ships its own language server (`tsc --lsp`). Projects that
-- type-check with TypeScript 7 get that server; older ones keep
-- typescript-tools, which needs the tsserver.js that TypeScript 7 dropped.
local M = {}

local lockfiles = { 'package-lock.json', 'yarn.lock', 'pnpm-lock.yaml', 'bun.lockb', 'bun.lock' }

-- Where a project can keep its TypeScript 7 compiler. The dual install
-- Microsoft recommends aliases it as @typescript/native and leaves the
-- `typescript` name to TypeScript 6 for tools that need the JS API.
local candidates = {
  'node_modules/@typescript/native/bin/tsc',
  'node_modules/.bin/tsc',
  'node_modules/.bin/tsgo',
}

---@type table<string, string|false>
local bin_by_root = {}

---@param bin string
---@return boolean
local function is_typescript_7(bin)
  if vim.fn.executable(bin) ~= 1 then
    return false
  end
  local out = vim.system({ bin, '--version' }, { text = true }):wait()
  local version = vim.version.parse(out.stdout or '')
  return out.code == 0 and version ~= nil and version.major >= 7
end

-- Returns the project's TypeScript 7 compiler and the project root, or nil
-- when the project has no TypeScript 7
---@param bufnr integer
---@return string|nil, string|nil
M.typescript_7_bin = function(bufnr)
  local root = vim.fs.root(bufnr, { lockfiles, { '.git' } })
  if not root then
    return nil, nil
  end

  if bin_by_root[root] == nil then
    bin_by_root[root] = false
    for _, candidate in ipairs(candidates) do
      local bin = vim.fs.joinpath(root, candidate)
      if is_typescript_7(bin) then
        bin_by_root[root] = bin
        break
      end
    end
  end

  return bin_by_root[root] or nil, root
end

---@param kind string
local function apply_source_action(kind)
  vim.lsp.buf.code_action({ context = { only = { kind }, diagnostics = {} }, apply = true })
end

M.setup = function()
  vim.lsp.config('tsc', {
    cmd = function(dispatchers, config)
      return vim.lsp.rpc.start({ bin_by_root[config.root_dir], '--lsp', '--stdio' }, dispatchers)
    end,
    root_dir = function(bufnr, on_dir)
      local bin, root = M.typescript_7_bin(bufnr)
      if bin then
        on_dir(root)
      end
    end,
    -- Same keymaps typescript-tools gives older projects
    on_attach = function(_, bufnr)
      local map = function(keys, func, desc)
        vim.keymap.set('n', keys, func, { buffer = bufnr, desc = 'LSP: ' .. desc })
      end

      map('<leader>oi', function()
        apply_source_action('source.organizeImports')
      end, '[O]rganize [I]mports')
      map('<leader>rf', function()
        Snacks.rename.rename_file()
      end, '[R]ename [F]ile')
      -- TypeScript 7 has no addMissingImports action; its fixAll adds them,
      -- merging into an existing import from the same module
      map('<leader>ai', function()
        apply_source_action('source.fixAll')
      end, '[A]dd [I]mports')
      map('<leader>ru', function()
        apply_source_action('source.removeUnusedImports')
      end, '[R]emove [U]nused')
      map('<leader>fa', function()
        vim.cmd('LspEslintFixAll')
      end, '[F]ix [A]ll (ESLint)')
    end,
  })

  vim.lsp.enable('tsc')
end

return M
