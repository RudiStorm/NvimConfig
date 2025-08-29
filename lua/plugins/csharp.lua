-- lua/plugins/csharp.lua
return {
  -- 1) Roslyn LSP (no OmniSharp)
  {
    "seblyng/roslyn.nvim",
    ft = { "cs" },
    dependencies = { "williamboman/mason.nvim" },
    opts = {
      filewatching = "roslyn", -- faster file watching
      broad_search = true,     -- find .sln even if you open a subfolder
      lock_target = false,
      silent = false,
    },
    config = function(_, opts)
      require("roslyn").setup(opts)

      -- Integrate with AstroNvim LSP without requiring cmp_nvim_lsp
      local ok_astrolsp, astrolsp = pcall(require, "astrolsp")
      local capabilities = vim.lsp.protocol.make_client_capabilities()
      if ok_astrolsp and astrolsp.config and astrolsp.config.capabilities then
        capabilities = vim.tbl_deep_extend("force", capabilities, astrolsp.config.capabilities)
      end

      local function on_attach(client, bufnr)
        if ok_astrolsp and astrolsp.on_attach then
          astrolsp.on_attach(client, bufnr)
        end
        -- Nice-to-haves
        pcall(vim.lsp.inlay_hint.enable, true, { bufnr = bufnr })
        vim.api.nvim_create_autocmd({ "BufEnter", "CursorHold", "InsertLeave" }, {
          buffer = bufnr,
          callback = function() pcall(vim.lsp.codelens.refresh) end,
        })
      end

      local server_opts = {
        capabilities = capabilities,
        on_attach = on_attach,
        settings = {
          ["csharp|inlay_hints"] = {
            csharp_enable_inlay_hints_for_implicit_variable_types = true,
            csharp_enable_inlay_hints_for_lambda_parameter_types = true,
            dotnet_enable_inlay_hints_for_parameters = true,
          },
          ["csharp|code_lens"] = {
            dotnet_enable_references_code_lens = true,
            dotnet_enable_tests_code_lens = true,
          },
          ["csharp|formatting"] = { dotnet_organize_imports_on_format = true },
        },
      }

      -- Neovim 0.11+: use vim.lsp.config; 0.10 fallback to lspconfig
      if type(vim.lsp.config) == "function" then
        vim.lsp.config("roslyn", server_opts)
      else
        require("lspconfig").roslyn.setup(server_opts)
      end
    end,
  },

  -- 2) Add Mason’s custom registries so "roslyn" appears in :Mason
  {
    "williamboman/mason.nvim",
    opts = function(_, opts)
      opts = opts or {}
      opts.registries = opts.registries or {}
      -- keep core registry and add Crashdummyy (roslyn/rzls)
      if not vim.tbl_contains(opts.registries, "github:mason-org/mason-registry") then
        table.insert(opts.registries, "github:mason-org/mason-registry")
      end
      if not vim.tbl_contains(opts.registries, "github:Crashdummyy/mason-registry") then
        table.insert(opts.registries, "github:Crashdummyy/mason-registry")
      end
      return opts
    end,
  },

  -- 3) Ensure OmniSharp won't auto-start (if any community pack enabled it)
  {
    "AstroNvim/astrolsp",
    opts = function(_, opts)
      opts = opts or {}
      opts.handlers = opts.handlers or {}
      opts.handlers.omnisharp = false
      return opts
    end,
  },

  -- 4) Treesitter for C#
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts = opts or {}
      opts.ensure_installed = opts.ensure_installed or {}
      if not vim.tbl_contains(opts.ensure_installed, "c_sharp") then
        table.insert(opts.ensure_installed, "c_sharp")
      end
      return opts
    end,
  },

  -- 5) Formatting: CSharpier via conform.nvim
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts = opts or {}
      opts.formatters_by_ft = opts.formatters_by_ft or {}
      opts.formatters_by_ft.cs = { "csharpier" }
      return opts

