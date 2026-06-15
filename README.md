# FFlags

Global runtime flags for Roblox / Luau, synced across every live server.

Flags are **server-owned** and **non-persistent**: each server boots from a
default set, then any runtime `Set` propagates to the other live servers over
[MessagingService](https://create.roblox.com/docs/reference/engine/classes/MessagingService).
Clients get a read-only snapshot plus live updates. Use them for event
toggles, multipliers, maintenance switches — anything you want to flip without
shipping a new build.

Extracted from Goling's Framework as a self-contained package: **no Wally
dependencies** — `Signal`, the cross-server messaging layer, and the remote
layer are all bundled in-tree. Fully `--!strict`; passes `luau-lsp analyze`
with zero warnings.

---

## Install

### Wally

```toml
# wally.toml
[dependencies]
FFlags = "firecrack/fflags@^0.1.0"
```

```lua
local FFlags = require(game:GetService("ReplicatedStorage").Packages.FFlags)
```

### Rojo (manual)

Drop `src/` anywhere under `ReplicatedStorage` (named `FFlags`) and require it.
The repo's `default.project.json` mounts it at `ReplicatedStorage.FFlags` and
the example defaults at `ReplicatedStorage.Shared` for development.

### Distribution build

```bash
rojo build package.project.json -o FFlags.rbxm
```

---

## Defaults

Define your starting flags once. A starter lives in
[`example/FFlags.luau`](example/FFlags.luau). Every server boots from this
table; values stay JSON-simple (`boolean`, `number`, `string`).

```lua
-- ReplicatedStorage/Shared/FFlags.luau
return {
    DoubleXP = false,
    MaintenanceMode = false,
    EventMultiplier = 1,
    MessageOfTheDay = "",
}
```

---

## Server

`CreateFFlagsService` boots the cross-server messaging layer for you, so a
single `:Init()` is all the setup needed.

```lua
-- ServerScriptService/Server/FFlagsService.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FFlags = require(ReplicatedStorage.FFlags)
local Defaults = require(ReplicatedStorage.Shared.FFlags)

local FFlagsService = FFlags.CreateFFlagsService({
    Defaults = Defaults,
    -- TopicPrefix = "MyGame_",   -- optional; default G_<gameId>_
})

FFlagsService:Init()

return FFlagsService
```

```lua
if FFlagsService:Get("DoubleXP") == true then
    -- award double XP
end

FFlagsService:Observe("MaintenanceMode", function(value, oldValue, source)
    print("Maintenance:", oldValue, "->", value, source)   -- source: "default" | "local" | "remote"
end)

FFlagsService:Set("EventMultiplier", 2)   -- local immediately, then all live servers
FFlagsService:Remove("MessageOfTheDay")   -- removes across live servers
FFlagsService:SetLocal("DoubleXP", true)  -- this server only; no broadcast
```

---

## Client (read-only)

```lua
-- StarterPlayer/StarterPlayerScripts/Client/FFlagsController.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FFlags = require(ReplicatedStorage.FFlags)

local FFlagsController = FFlags.CreateFFlagsController()

FFlagsController:Init()
FFlagsController:Start()

return FFlagsController
```

```lua
FFlagsController:WaitForReady()

if FFlagsController:Get("MaintenanceMode") == true then
    -- update UI
end

FFlagsController:Observe("EventMultiplier", function(value, oldValue, source)
    print("Multiplier:", oldValue, "->", value, source)
end)
```

Client methods are read-only: `Get`, `GetAll`, `Observe`, `WaitForReady`,
`IsReady`, plus the `Changed` signal. Writes must go through the server.

---

## Raw API

The factories wrap a raw `{ server, client }` package (camelCase methods) you
can reach directly. The server still needs the messaging layer booted first:

```lua
local FFlags = require(ReplicatedStorage.FFlags)

-- Server
FFlags.server:init({ Defaults = { DoubleXP = false } })
FFlags.server:set("DoubleXP", true)
FFlags.server:observe("DoubleXP", function(value) ... end)

-- Client
FFlags.client:init()
FFlags.client:get("DoubleXP")
```

> Change signals are bundled `Signal`s — listeners use the lowercase
> `:connect` / `:once` / `:disconnect` / `:wait` API.

---

## API overview

| Category | Functions / fields |
| --- | --- |
| **Factories** | `CreateFFlagsService`, `CreateFFlagsController` |
| **Service** | `Init`, `Stop`, `Server`, `Get`, `GetAll`, `Set`, `SetLocal`, `Remove`, `RemoveLocal`, `Observe`, `Changed` |
| **Controller** | `Init`, `Start`, `Stop`, `Client`, `WaitForReady`, `IsReady`, `Get`, `GetAll`, `Observe`, `Changed` |
| **Raw** | `server`, `client` |

---

## How sync works

`Set` / `Remove` apply locally, fire change signals, push an update to this
server's clients, then publish to a `GlobalMessaging` topic (`FFlags_Changed`).
Other servers receive it, apply it with source `"remote"`, and notify their own
clients. Messages tagged with the originating `JobId` are ignored on the sender
so a change is never applied twice. Delivery is best-effort
(MessagingService), so treat flags as eventually-consistent, not transactional.

---

## Layout

```
src/
├── init.luau          ← package entry (factories + raw surface)
├── Adapter.luau       ← CreateFFlagsService / CreateFFlagsController (no loader dep)
├── Server.luau        ← flag store + writes + cross-server publish
├── Client.luau        ← read-only client cache
├── Remotes.luau       ← snapshot Request + update Event (server → client)
├── Types.luau         ← shared types
├── Signal.luau        ← bundled type-safe signal
├── GlobalMessaging/   ← bundled cross-server MessagingService layer
└── Networking/        ← bundled typed remote layer
example/
└── FFlags.luau        ← starter defaults (copy & edit)
```

---

## Development

```bash
aftman install
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json --platform=roblox src example
```

---

## License

MIT — see [LICENSE](LICENSE).
