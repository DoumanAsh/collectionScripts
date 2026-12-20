local status, cmp = pcall(require, 'cmp')
local is_win32 = package.config:sub(1,1) == "\\"

local function is_cmp_visible()
    return cmp.visible()
end

vim.api.nvim_create_user_command('LspInfo', ":checkhealth vim.lsp", {
    desc = "Check LSP health"
})
-- Use an on_attach function to only map the following keys
-- after the language server attaches to the current buffer
local on_attach = function(client, bufnr)
  local function buf_set_keymap(...)
    vim.api.nvim_buf_set_keymap(bufnr, ...)
  end

  -- Mappings.
  local opts = { noremap = true, silent = true }

  -- See `:help vim.lsp.*` for documentation on any of the below functions
  buf_set_keymap('n', 'gD', '<cmd>lua vim.lsp.buf.declaration()<CR>', opts)
  buf_set_keymap('n', 'gd', '<cmd>lua vim.lsp.buf.definition()<CR>', opts)
  buf_set_keymap('n', 'gh', '<cmd>lua vim.lsp.buf.hover()<CR>', opts)
  buf_set_keymap('n', 'gi', '<cmd>lua vim.lsp.buf.implementation()<CR>', opts)
  buf_set_keymap('n', 'gH', '<cmd>lua vim.lsp.buf.signature_help()<CR>', opts)
  buf_set_keymap('n', 'gr', '<cmd>lua vim.lsp.buf.rename()<CR>', opts)
  buf_set_keymap('n', 'gR', '<cmd>lua vim.lsp.buf.references()<CR>', opts)
  buf_set_keymap('n', '[d', '<cmd>lua vim.lsp.diagnostic.goto_prev()<CR>', opts)
  buf_set_keymap('n', ']d', '<cmd>lua vim.lsp.diagnostic.goto_next()<CR>', opts)
  buf_set_keymap('n', 'gA', '<cmd>lua vim.lsp.buf.code_action()<CR>', opts)
  buf_set_keymap('n', 'gl', '<cmd>lua vim.diagnostic.open_float()<CR>', opts)
  buf_set_keymap('n', 'gL', '<cmd>lua vim.diagnostic.setloclist()<CR>', opts)
end

-- If cannot import cmp, then most likely deps are not installed
if status then

-- Enable some language servers with the additional completion capabilities offered by nvim-cmp
local capabilities = require('cmp_nvim_lsp').default_capabilities()

-- Dart LSP
if vim.fn.executable('dart') == 1 then
    vim.lsp.config('dartls', {
        capabilities = capabilities,
        on_attach = on_attach,
    })

    vim.lsp.enable('dartls')
end

-- C++ LSP
if vim.fn.executable('clangd') == 1 then
    vim.lsp.config('clangd', {
        capabilities = capabilities,
        on_attach = on_attach,
        filetypes = { "c", "cpp" },
        single_file_support = true,
        cmd = {
            "clangd",
            "--clang-tidy",                -- enable clang-tidy diagnostics
            "--background-index",          -- index project code in the background and persist index on disk
            "--completion-style=detailed", -- granularity of code completion suggestions: bundled, detailed
        }
    })

    vim.lsp.enable('clangd')
end

-- Python lsp
if vim.fn.executable('pyrefly') == 1 then
    vim.lsp.config('pyrefly', {
        capabilities = capabilities,
        on_attach = on_attach,
        single_file_support = true,
        filetypes = { "python" },
    })
    vim.lsp.enable('pyrefly')
end

-- Rust LSP
if vim.fn.executable('rust-analyzer') == 1 then
    local default_rust_analyzer_cfg = vim.lsp.config['rust_analyzer']

    vim.lsp.config('rust_analyzer', {
        capabilities = capabilities,
        on_attach = on_attach,
        before_init = function(init_params, config)
            -- Access root
            local root_dir = nil
            if init_params.workspaceFolders and #init_params.workspaceFolders > 0 then
                root_dir = vim.uri_to_fname(init_params.workspaceFolders[1].uri)
            elseif init_params.rootUri then
                root_dir = vim.uri_to_fname(init_params.rootUri)
            elseif init_params.rootPath then
                root_dir = init_params.rootPath
            end

            -- Check for presence of my own local config
            local addon_config = vim.fs.joinpath(root_dir, '.rust-analyzer.json')
            local addon_config_fs = io.open(addon_config, "r")
            if addon_config_fs then
                vim.lsp.log.info("Found project's rust-analyzer config")
                local addon_config_content = addon_config_fs:read("*a")
                addon_config_fs:close()
                local ok, addon_config_content_table = pcall(vim.json.decode, addon_config_content, {
                    luanil = { object = true, array = true },  -- use lua nils, why the fuck would I want vim's NULL?
                    skip_comments = true,
                })

                if ok then
                    -- Good, merge config
                    vim.lsp.log.info("Merge local rust-analyzer.json with default")
                    -- First check if we have root `rust-analyzer` otherwise assume we have direct settings
                    local addon_config_rust_analyzer = addon_config_content_table['rust-analyzer']
                    if addon_config_rust_analyzer then
                        config.settings['rust-analyzer'] = vim.tbl_deep_extend('force', config.settings['rust-analyzer'], addon_config_rust_analyzer)
                    else
                        config.settings['rust-analyzer'] = vim.tbl_deep_extend('force', config.settings['rust-analyzer'], addon_config_content_table)
                    end
                else
                    vim.lsp.log.warn(addon_config .. ": is not valid json: " .. addon_config_content_table)
                end
            end

            default_rust_analyzer_cfg.before_init(init_params, config)
        end,
        settings = {
            ["rust-analyzer"] = {
                diagnostics = {
                    enable = true,
                    refreshSupport = false,
                    disabled = { "inactive-code" }
                },
                imports = {
                    merge = {
                        glob = false,
                    },
                },
                cachePriming = {
                    numThreads = 1,
                    enable = false,
                },
                completion = {
                    autoimport = {
                        enable = false
                    },
                },
                checkOnSave = {
                    enable = false
                },
                cargo = {
                    buildScripts = {
                        enable = false
                    },
                },
            }
        },
    })

    vim.lsp.enable('rust_analyzer')
end

--- Zig LSP
if vim.fn.executable('zls') == 1 then
    vim.lsp.config('zls', {
      -- There are two ways to set config options:
      --   - edit your `zls.json` that applies to any editor that uses ZLS
      --   - set in-editor config options with the `settings` field below.
      --
      -- Further information on how to configure ZLS:
      -- https://zigtools.org/zls/configure/
      settings = {
        zls = {
        }
      }
    })
    vim.lsp.enable('zls')
end

---General TS
if vim.fn.executable('npm') == 1 then
    ---Cannot even have proper default config...
    vim.lsp.config('tsc', {
        on_attach = on_attach,
        cmd = { 'npx', 'tsc', '--lsp', '--stdio' },
        filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
        settings = {
            ['js/ts'] = {
                inlayHints = {
                    parameterNames = {
                        enabled = 'literals',
                        suppressWhenArgumentMatchesName = true,
                    },
                    parameterTypes = { enabled = true },
                    variableTypes = { enabled = true },
                    propertyDeclarationTypes = { enabled = true },
                    functionLikeReturnTypes = { enabled = true },
                    enumMemberValues = { enabled = true },
                },
                referencesCodeLens = {
                    enabled = true,
                    showOnAllFunctions = true,
                },
                implementationsCodeLens = {
                    enabled = true,
                    showOnInterfaceMethods = true,
                    showOnAllClassMethods = true,
                },
            },
        },
        root_dir = function(bufnr, on_dir)
          -- The project root is where the LSP can be started from
          -- As stated in the documentation above, this LSP supports monorepos and simple projects.
          -- We select then from the project root, which is identified by the presence of a package
          -- manager lock file.
          local root_markers = { 'package-lock.json', 'yarn.lock', 'pnpm-lock.yaml', 'bun.lockb', 'bun.lock' }
          -- Give the root markers equal priority by wrapping them in a table
          root_markers = vim.fn.has('nvim-0.11.3') == 1 and { root_markers, { '.git' } } or vim.list_extend(root_markers, { '.git' })
          local project_root = vim.fs.root(bufnr, root_markers)
          -- We fallback to the current working directory if no project root is found
          local root = project_root or vim.fn.getcwd()

          if vim.fn.executable(vim.fs.joinpath(root, 'node_modules/.bin', 'tsc')) == 1 then
              return on_dir(root)
          end

          vim.notify('tsc: no binary supporting `--lsp` found (requires TypeScript 7.0+)', vim.log.levels.WARN)
        end,
    })
    vim.lsp.enable('tsc')
end

---nushell
if vim.fn.executable('nu') == 1 then
    vim.lsp.config('nushell', {
        cmd = { 'nu', '--lsp' },
        filetypes = { 'nu' },
        root_dir = vim.fs.root(0, {'.git'}),
        single_file_support = true,
    })

    vim.lsp.enable('nushell')
end

---Yaml
if vim.fn.executable('yayamlls') == 1 then
    --- yayamlls single binary
    --- https://github.com/home-operations/yayamlls
    vim.lsp.config('yayamlls', {
      on_attach = on_attach,
      cmd = { "yayamlls" },
      single_file_support = true,
      silent = true,
      filetypes = { "yaml" },
      root_markers = { ".yayamlls.yaml", ".git" },
      settings = {
          init_options = {
              kubernetes = false,
              schemas = {
                  ["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
                  ["https://raw.githubusercontent.com/compose-spec/compose-spec/master/schema/compose-spec.json"] = "*compose.y*ml",
                  ["https://raw.githubusercontent.com/ansible/ansible-lint/main/src/ansiblelint/schemas/ansible.json#/$defs/playbook"] = "playbook*/*.y*ml",
                  ["https://raw.githubusercontent.com/ansible/ansible-lint/main/src/ansiblelint/schemas/inventory.json"] = "inventory/*.y*ml",
              },
          },
      },
    })
    vim.lsp.enable('yayamlls')
elseif vim.fn.executable('yaml-language-server') == 1 then
    --- Install node with npm and then:
    --- npm install -g yaml-language-server
    --- Starting from nvim 0.13 it is pretty slow so prefer yamlls
    vim.lsp.config('yamlls', {
      on_attach = on_attach,
      single_file_support = true,
      silent = true,
      settings = {
          yaml = {
              format = {
                  enable = false
              },
              schemas = {
                  ["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
                  ["https://raw.githubusercontent.com/compose-spec/compose-spec/master/schema/compose-spec.json"] = "*compose.y*ml",
                  ["https://raw.githubusercontent.com/ansible/ansible-lint/main/src/ansiblelint/schemas/ansible.json#/$defs/playbook"] = "playbook*/*.y*ml",
                  ["https://raw.githubusercontent.com/ansible/ansible-lint/main/src/ansiblelint/schemas/inventory.json"] = "inventory/*.y*ml",
              },
          },
          redhat = {
              telemetry = {
                  enabled = false
              }
          },
      },
    })
    vim.lsp.enable('yamlls')
end

---Lua
-- Refer to https://github.com/neovim/nvim-lspconfig/blob/master/doc/configs.md#lua_ls
local lua_cmd
if is_win32 then
    lua_cmd = { 'lua-language-server' }
else
    lua_cmd = { 'lua-language-server', '--logpath=/tmp/lua-ls-logs', '--metapath=/tmp/lua-ls-meta' }
end
vim.lsp.config('lua_ls', {
  on_attach = on_attach,
  silent = true,
  cmd = lua_cmd,
  single_file_support = true,
  on_init = function(client)
    if client.workspace_folders then
      local path = client.workspace_folders[1].name
      if path ~= vim.fn.stdpath('config') and (vim.uv.fs_stat(path..'/.luarc.json') or vim.uv.fs_stat(path..'/.luarc.jsonc')) then
        return
      end
    end

    client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
      runtime = {
        -- Tell the language server which version of Lua you're using
        -- (most likely LuaJIT in the case of Neovim)
        version = 'LuaJIT'
      },
      -- Make the server aware of Neovim runtime files
      workspace = {
        checkThirdParty = false,
        library = {
          vim.env.VIMRUNTIME
          -- Depending on the usage, you might want to add additional paths here.
          -- "${3rd}/luv/library"
          -- "${3rd}/busted/library",
        }
      }
    })
  end,
  settings = {
    Lua = {}
  }
})
vim.lsp.enable('lua_ls')

---TOML validation
--- Install from https://github.com/tamasfe/taplo/releases/latest (go for FULL version)
if vim.fn.executable('taplo') == 1 then
    vim.lsp.config('taplo', {
      on_attach = on_attach,
      single_file_support = true,
      silent = true,
      settings = {
          eventBetterToml = {
              schema = {
                  enabled = true,
                  catalogs = {
                      -- This index is much smaller than default one and contains all you need for Rust
                      "https://taplo.tamasfe.dev/schema_index.json"
                  }
              }
          }
      }
    })

    vim.lsp.enable('taplo')
end

---Opentofu LSP
if vim.fn.executable('tofu-ls') == 1 then
    vim.lsp.config('tofu_ls', {
      on_attach = on_attach,
      filetypes = { 'terraform', 'terraform-vars' },
    })
    vim.lsp.enable('tofu_ls')
---Terraform LSP as fallback
elseif vim.fn.executable('terraform-ls') == 1 then
    vim.lsp.config('terraformls', {
        on_attach = on_attach,
    })
    vim.lsp.enable('terraformls')
end

---Nil LSP
if vim.fn.executable('nil') == 1 then
    vim.lsp.config('nil_ls', {
      on_attach = on_attach,
      cmd = { 'nil' },
      filetypes = { 'nix' },
      root_markers = { 'flake.nix', '.git' }
    })

    vim.lsp.enable('nil_ls')
end

-- nvim-cmp setup
cmp.setup {
    snippet = {
      expand = function(args)
        vim.fn["vsnip#anonymous"](args.body) -- For `vsnip` users.
      end,
    },
  mapping = cmp.mapping.preset.insert({
    ['<C-d>'] = cmp.mapping.scroll_docs(-4),
    ['<C-f>'] = cmp.mapping.scroll_docs(4),
    ['<C-Space>'] = cmp.mapping.complete(),
    ['<CR>'] = cmp.mapping.confirm {
      behavior = cmp.ConfirmBehavior.Replace,
      select = true,
    },
    ['<Tab>'] = cmp.mapping(function(fallback)
      if is_cmp_visible() then
        cmp.select_next_item()
      else
        fallback()
      end
    end, { 'i', 's' }),
    ['<S-Tab>'] = cmp.mapping(function(fallback)
      if is_cmp_visible() then
        cmp.select_prev_item()
      else
        fallback()
      end
    end, { 'i', 's' }),
  }),
  sources = {
    { name = 'nvim_lsp' },
    { name = 'nvim_lsp_signature_help' },
    { name = 'vsnip' },
    { name = 'tags' },
    { name = 'buffer' },
    { name = 'path', trigger_characters = { '/' } },
    { name = 'dictionary', keyword_length = 3, max_item_count = 5 },
  },
  formatting = {
    format = function(entry, vim_item)
      -- Tag main sources
      vim_item.menu = ({
        nvim_lsp   = '[L]',
        path       = '[P]',
        tags       = '[T]',
        dictionary = '[D]',
        buffer     = '[B]',
      })[entry.source.name] or ''
      -- Clean all duplicates except lsp
      -- Generally if I use LSP, then tags would unused anyway
      vim_item.dup = ({
        nvim_lsp = 1,
      })[entry.source.name] or 0
      return vim_item
    end
  },
}

cmp.setup.cmdline(':', {
  sources = cmp.config.sources({
    { name = 'path' },
  }, {
    { name = 'cmdline' },
  }),
})

-- Function to check if a floating dialog exists and if not
-- then check for diagnostics under the cursor
function OpenDiagnosticIfNoFloat()
  for _, winid in pairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(winid).zindex then
      return
    end
  end
  -- Nothing is opened, show diagnostic window
  vim.diagnostic.open_float(0, {
    scope = "cursor",
    focusable = false,
    close_events = {
      "CursorMoved",
      "CursorMovedI",
      "BufHidden",
      "InsertCharPre",
      "WinLeave",
    },
  })
end

-- Show diagnostics under the cursor when holding position
vim.o.updatetime = 750
vim.api.nvim_create_augroup("lsp_diagnostics_hold", { clear = true })
vim.api.nvim_create_autocmd({ "CursorHold" }, {
  pattern = "*",
  command = "lua OpenDiagnosticIfNoFloat()",
  group = "lsp_diagnostics_hold",
})

vim.diagnostic.config({
    virtual_text = false,
    signs = true,
    update_in_insert = false,
    underline = true,
    wrap = true,
})

end
