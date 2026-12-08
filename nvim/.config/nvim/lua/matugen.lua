 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#111418',
    base01 = '#1d2024',
    base02 = '#272a2f',
    base03 = '#8d9199',
    base04 = '#c3c6cf',
    base05 = '#e1e2e8',
    base06 = '#e1e2e8',
    base07 = '#e1e2e8',
    base08 = '#ffb4ab',
    base09 = '#d8bde4',
    base0A = '#bbc7db',
    base0B = '#a2c9fd',
    base0C = '#d8bde4',
    base0D = '#a2c9fd',
    base0E = '#bbc7db',
    base0F = '#d7e3f8',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#e1e2e8',          bg = '#111418' })
  hi('TelescopeBorder',         { fg = '#8d9199',             bg = '#111418' })
  hi('TelescopePromptNormal',   { fg = '#e1e2e8',          bg = '#111418' })
  hi('TelescopePromptBorder',   { fg = '#8d9199',             bg = '#111418' })
  hi('TelescopePromptPrefix',   { fg = '#a2c9fd',             bg = '#111418' })
  hi('TelescopePromptCounter',  { fg = '#c3c6cf',  bg = '#111418' })
  hi('TelescopePromptTitle',    { fg = '#111418',             bg = '#a2c9fd' })
  hi('TelescopePreviewTitle',   { fg = '#111418',             bg = '#bbc7db' })
  hi('TelescopeResultsTitle',   { fg = '#111418',             bg = '#d8bde4' })
  hi('TelescopeSelection',      { fg = '#e1e2e8',          bg = '#272a2f' })
  hi('TelescopeSelectionCaret', { fg = '#a2c9fd',             bg = '#272a2f' })
  hi('TelescopeMatching',       { fg = '#a2c9fd',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#e1e2e8',          bg = '#111418' })
  hi('MiniPickBorder',         { fg = '#8d9199',             bg = '#111418' })
  hi('MiniPickPrompt',   { fg = '#e1e2e8',          bg = '#111418' })
  hi('MiniPickPromptPrefix',   { fg = '#a2c9fd',             bg = '#111418' })
  hi('MiniPickBorderText',    { fg = '#111418',             bg = '#a2c9fd' })
  hi('MiniPickMatchCurrent',      { fg = '#e1e2e8',          bg = '#272a2f' })
  hi('MiniPickPromptCaret', { fg = '#a2c9fd',             bg = '#272a2f' })
  hi('MiniPickMatchRanges',       { fg = '#a2c9fd',             bold = true })
end

-- Register a signal handler for SIGUSR1 (matugen updates).
-- The handler re-requires this module, which re-runs the code below, so the
-- previous handle is stopped first; otherwise handlers double on every signal.
if _G.__matugen_signal then
  _G.__matugen_signal:stop()
  _G.__matugen_signal:close()
end

local signal = vim.uv.new_signal()
_G.__matugen_signal = signal
signal:start(
  'sigusr1',
  vim.schedule_wrap(function()
    package.loaded['matugen'] = nil
    require('matugen').setup()
  end)
)

return M
