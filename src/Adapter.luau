--!strict
--[=[
	Ergonomic factories that wrap the raw { server, client } package into
	ready-to-use objects with PascalCase methods.

		CreateService(options)    - server object. :Init() once on the server.
		                            It boots GlobalMessaging too, so flags sync
		                            across live servers without extra setup.
		CreateController(options) - client object. :Init() then :Start(); the
		                            client is read-only.

	No loader dependency - the returned tables are plain objects you drive
	yourself. Name / Dependencies stay on the table only as metadata for
	loaders that look for them.
]=]

local RunService = game:GetService("RunService")

local Server = require(script.Parent.Server)
local Client = require(script.Parent.Client)
local GlobalMessaging = require(script.Parent.GlobalMessaging)
local Types = require(script.Parent.Types)

local Adapter = {}

export type ServerOptions = {
	Name: string?,
	Dependencies: { string }?,
	Defaults: { [string]: Types.FlagValue }?,
	-- Topic prefix for the cross-server sync (defaults to `G_<gameId>_`).
	TopicPrefix: string?,
}

export type ClientOptions = {
	Name: string?,
	Dependencies: { string }?,
}

export type ServiceClass = {
	Name: string,
	Dependencies: { string },
	Init: (self: ServiceClass) -> (),
	Stop: (self: ServiceClass) -> (),
	Server: (self: ServiceClass) -> Types.ServerClass,
	Get: (self: ServiceClass, name: string, defaultValue: Types.FlagValue?) -> Types.FlagValue?,
	GetAll: (self: ServiceClass) -> { [string]: Types.FlagValue },
	Set: (self: ServiceClass, name: string, value: Types.FlagValue) -> boolean,
	SetLocal: (self: ServiceClass, name: string, value: Types.FlagValue) -> (),
	Remove: (self: ServiceClass, name: string) -> boolean,
	RemoveLocal: (self: ServiceClass, name: string) -> (),
	Observe: (self: ServiceClass, name: string, handler: Types.ChangeHandler) -> () -> (),
	Changed: any,
}

export type ControllerClass = {
	Name: string,
	Dependencies: { string },
	Init: (self: ControllerClass) -> (),
	Start: (self: ControllerClass) -> (),
	Stop: (self: ControllerClass) -> (),
	Client: (self: ControllerClass) -> Types.ClientClass,
	WaitForReady: (self: ControllerClass) -> (),
	IsReady: (self: ControllerClass) -> boolean,
	Get: (self: ControllerClass, name: string, defaultValue: Types.FlagValue?) -> Types.FlagValue?,
	GetAll: (self: ControllerClass) -> { [string]: Types.FlagValue },
	Observe: (self: ControllerClass, name: string, handler: Types.ChangeHandler) -> () -> (),
	Changed: any,
}

function Adapter.CreateService(options: ServerOptions?): ServiceClass
	local opts: ServerOptions = options or {}

	-- Plain object, no loader identity stamping. `any` view so the methods
	-- and private fields stay strict-clean.
	local def: any = {
		Name = opts.Name or "FFlagsService",
		Dependencies = opts.Dependencies or {},
		_server = nil,
	}

	function def:Init()
		if not RunService:IsServer() then
			return
		end

		-- FFlags rides on GlobalMessaging for cross-server sync, so make sure
		-- it has a topic prefix before the first publish.
		GlobalMessaging.server:init({ TopicPrefix = opts.TopicPrefix })

		local server = Server
		server:init({ Defaults = opts.Defaults })
		self._server = server
		self.Changed = server.Changed
	end

	function def:Stop()
		if self._server then
			self._server:destroy()
			self._server = nil
		end
	end

	function def:Server(): Types.ServerClass
		return self._server
	end

	function def:Get(name: string, defaultValue: Types.FlagValue?): Types.FlagValue?
		return self._server:get(name, defaultValue)
	end

	function def:GetAll(): { [string]: Types.FlagValue }
		return self._server:getAll()
	end

	function def:Set(name: string, value: Types.FlagValue): boolean
		return self._server:set(name, value)
	end

	function def:SetLocal(name: string, value: Types.FlagValue)
		return self._server:setLocal(name, value, "local")
	end

	function def:Remove(name: string): boolean
		return self._server:remove(name)
	end

	function def:RemoveLocal(name: string)
		return self._server:removeLocal(name, "local")
	end

	function def:Observe(name: string, handler: Types.ChangeHandler): () -> ()
		return self._server:observe(name, handler)
	end

	return def :: ServiceClass
end

function Adapter.CreateController(options: ClientOptions?): ControllerClass
	local opts: ClientOptions = options or {}

	local def: any = {
		Name = opts.Name or "FFlagsController",
		Dependencies = opts.Dependencies or {},
		_client = nil,
	}

	function def:Init()
		if not RunService:IsClient() then
			return
		end
		self._client = Client
		self.Changed = self._client.Changed
	end

	function def:Start()
		if not RunService:IsClient() then
			return
		end
		self._client:init()
	end

	function def:Stop()
		if self._client then
			self._client:destroy()
			self._client = nil
		end
	end

	function def:Client(): Types.ClientClass
		return self._client
	end

	function def:WaitForReady()
		return self._client:waitForReady()
	end

	function def:IsReady(): boolean
		return self._client:isReady()
	end

	function def:Get(name: string, defaultValue: Types.FlagValue?): Types.FlagValue?
		return self._client:get(name, defaultValue)
	end

	function def:GetAll(): { [string]: Types.FlagValue }
		return self._client:getAll()
	end

	function def:Observe(name: string, handler: Types.ChangeHandler): () -> ()
		return self._client:observe(name, handler)
	end

	return def :: ControllerClass
end

return Adapter
