-- theme-hook.lua: run one command each time a Rex pane changes owner.
--
-- A Rex client (the iOS app, wyrm, Rex for Mac) that takes a pane also sends
-- its colours, and the server makes them the pane's default colours. This
-- script hears every block_owner_changed in every session and hands the
-- pane's colours to a command of your own. It never changes a colour itself.
--
-- Run by rex-theme-hook.service as: rex do --all ~/.config/rex/theme-hook.lua
-- (rex.on works only in a script run with rex do, never in init.lua.)
--
-- The command
--   REX_THEME_HOOK names it: one program path, no arguments (write a wrapper
--   if you need some). The unit sets it to ~/.local/bin/rex-theme-hook.
--   Unset, empty, or missing on disk: nothing runs and nothing is logged.
--   It gets one JSON object on stdin, gets 30 seconds, and its output is
--   dropped. A failing exit is logged.
--
-- What it gets on stdin, for example:
--   {
--     "session_id": "session:...", "block_id": "block:...",
--     "owner": "client:...", "previous": "client:...", "reason": "take",
--     "client": { "kind": "app", "platform": "ios", "name": "Rex", "label": "phone" },
--     "palette": ["#1d1f21", "#cc6666", ..., "#ffffff"],
--     "foreground": null, "background": null, "cursor": null
--   }
--   owner, previous: client IDs. Each is left out when there's none (owner
--     is gone for reason lost, disconnect or disown).
--   reason: create, take, request, disown, lost, disconnect or restore.
--   client: the new owner's info from client.list. Left out with no owner;
--     fields the client didn't report are left out too.
--   palette: ANSI colours 0-15 the pane has now, as #rrggbb.
--   foreground, background, cursor: always null. Rex has no call that reads
--     them: terminal.format's palette is the 256 colours only, and nothing
--     else in the API returns a client's theme. They exist only in a pane's
--     data stream, which would need a second attached client to read.

local TERMINAL = "com.superlogical.terminal"
-- A client may send set_theme just after it takes a pane, so read the
-- colours a moment later. A burst of owner changes on one pane runs once.
local SETTLE = 0.3

local function command()
  local cmd = os.getenv("REX_THEME_HOOK")
  if not cmd or cmd == "" then return nil end
  local f = io.open(cmd, "r")
  if not f then return nil end
  f:close()
  return cmd
end

-- OSC 4 writes each colour as rgb:R/G/B with 1-4 hex digits a channel.
local function hex(channel)
  local n = tonumber(channel, 16)
  local max = 16 ^ #channel - 1
  return string.format("%02x", math.floor(n * 255 / max + 0.5))
end

local function palette(session_id, block_id)
  local r = rex.call(TERMINAL .. ".format", {
    session_id = session_id,
    block_id = block_id,
    args = { format = "vt", extra_palette = true },
  })
  if not r then return nil end
  local colours = {}
  for i, red, green, blue in r.content:gmatch("\27%]4;(%d+);rgb:(%x+)/(%x+)/(%x+)") do
    local index = tonumber(i)
    if index < 16 then colours[index + 1] = "#" .. hex(red) .. hex(green) .. hex(blue) end
  end
  if #colours ~= 16 then return nil end
  return colours
end

local function client_info(client_id)
  if not client_id then return nil end
  local r = rex.call("client.list", {})
  for _, c in ipairs(r and r.clients or {}) do
    if c.client_id == client_id then
      local info = c.info or {}
      return { kind = info.kind, platform = info.platform, name = info.name, label = info.label }
    end
  end
  return nil
end

local function run(session_id, ev)
  local cmd = command()
  if not cmd then return end
  local colours = palette(session_id, ev.block_id)
  if not colours then return end
  local payload = rex.json.encode({
    session_id = session_id,
    block_id = ev.block_id,
    owner = ev.owner,
    previous = ev.previous,
    reason = ev.reason,
    client = client_info(ev.owner),
    palette = colours,
  })
  -- rex.json.encode drops nil keys, so write these nulls by hand.
  payload = '{"foreground":null,"background":null,"cursor":null,' .. payload:sub(2)
  local r, err = rex.exec({ cmd }, { stdin = payload, timeout = 30, stdout = false })
  if not r then
    rex.log("warn", "theme hook: " .. cmd .. ": " .. tostring(err))
  elseif not r.ok then
    rex.log("warn", string.format("theme hook: %s exited %d: %s", cmd, r.code, r.stderr))
  end
end

local pending = {}

rex.on("block_owner_changed", function(ctx, ev)
  if pending[ev.block_id] then pending[ev.block_id]:cancel() end
  local session_id = ctx.session_id
  pending[ev.block_id] = rex.after(SETTLE, function()
    pending[ev.block_id] = nil
    run(session_id, ev)
  end)
end)
