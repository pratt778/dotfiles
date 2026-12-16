local M = {}
local installed = false

function M.setup()
  if installed then
    return
  end
  installed = true

  -- Nvim 0.13 requires `source` for progress messages; some Flutter Tools
  -- versions still omit it.
  local nvim_echo = vim.api.nvim_echo
  vim.api.nvim_echo = function(chunks, history, opts)
    if opts and opts.kind == 'progress' and opts.source == nil then
      opts = vim.tbl_extend('force', opts, { source = 'flutter-tools' })
    end
    return nvim_echo(chunks, history, opts)
  end

  -- Flutter Tools writes scheduled run output to its scratch log buffer. Retry
  -- only that buffer if it becomes nonmodifiable between the option change
  -- and the API write.
  local nvim_buf_set_lines = vim.api.nvim_buf_set_lines
  vim.api.nvim_buf_set_lines = function(buf, ...)
    local is_flutter_log = vim.api.nvim_buf_is_valid(buf)
      and vim.api.nvim_buf_get_name(buf):find('__FLUTTER_DEV_LOG__', 1, true) ~= nil
    if not is_flutter_log then
      return nvim_buf_set_lines(buf, ...)
    end

    local ok, result = pcall(nvim_buf_set_lines, buf, ...)
    if ok then
      return result
    end
    if not tostring(result):find("Buffer is not 'modifiable'", 1, true) then
      error(result, 0)
    end

    local was_readonly = vim.bo[buf].readonly
    vim.bo[buf].readonly = false
    vim.bo[buf].modifiable = true
    local retry_ok, retry_result = pcall(nvim_buf_set_lines, buf, ...)
    vim.bo[buf].modifiable = false
    vim.bo[buf].readonly = was_readonly
    if not retry_ok then
      error(retry_result, 0)
    end
    return retry_result
  end
end

return M
