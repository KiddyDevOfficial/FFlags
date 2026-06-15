--!strict
--[=[
	FFlags - global runtime flags that sync across live servers.

	Flags are server-owned and non-persistent: set a default set on boot,
	then flip them at runtime and every other live server hears about it
	through MessagingService. Clients get a read-only snapshot plus live
	updates. Use them for event toggles, multipliers, maintenance switches -
	anything you want to change without shipping a new build.

	Self-contained: Signal, GlobalMessaging and the remote layer are all
	bundled in-tree. No Wally deps.

	Server:
	```lua
	local FFlags = require(ReplicatedStorage.FFlags)
	local Service = FFlags.CreateFFlagsService({
	    Defaults = { DoubleXP = false, EventMultiplier = 1 },
	})
	Service:Init()

	if Service:Get("DoubleXP") then ... end
	Service:Set("EventMultiplier", 2)   -- local now, then all live servers
	```

	Client (read-only):
	```lua
	local Controller = FFlags.CreateFFlagsController()
	Controller:Init()
	Controller:Start()
	Controller:WaitForReady()
	Controller:Observe("DoubleXP", function(value) ... end)
	```

	The raw { server, client } API (camelCase) is exposed for advanced use.
]=]

local Server = require(script.Server)
local Client = require(script.Client)
local Types = require(script.Types)
local Adapter = require(script.Adapter)

export type Server = Types.ServerClass
export type Client = Types.ClientClass
export type ServerClass = Types.ServerClass
export type ClientClass = Types.ClientClass
export type FlagValue = Types.FlagValue
export type ChangeSource = Types.ChangeSource
export type ChangeHandler = Types.ChangeHandler
export type InitOptions = Types.InitOptions

export type FFlagsServiceClass = Adapter.ServiceClass
export type FFlagsControllerClass = Adapter.ControllerClass
export type FFlagsServiceOptions = Adapter.ServerOptions
export type FFlagsControllerOptions = Adapter.ClientOptions

return {
	-- Ergonomic factories.
	CreateFFlagsService = Adapter.CreateService,
	CreateFFlagsController = Adapter.CreateController,

	-- Raw package surface.
	server = Server :: Types.ServerClass,
	client = Client :: Types.ClientClass,
}
