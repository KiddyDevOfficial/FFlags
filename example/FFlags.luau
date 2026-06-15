--!strict
--[=[
	Starter flag defaults - copy this into your game and edit. Every server
	boots from this table; runtime changes sync across live servers. Pass it
	as the `Defaults` option to CreateFFlagsService.
]=]

local FFlags = {
	DoubleXP = false,
	MaintenanceMode = false,
	EventMultiplier = 1,
	MessageOfTheDay = "",
}

export type FFlags = typeof(FFlags)

return FFlags
