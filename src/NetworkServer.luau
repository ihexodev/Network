const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const HttpService = game:GetService("HttpService")

const Signal = require("../Signal")
const Garbager = require("../Garbager")

const NetworkUtils = require("./NetworkUtils")

local remotesContainer = script.Parent:FindFirstChild("Remotes") :: Folder
if not remotesContainer and RunService:IsServer() then
	remotesContainer = Instance.new("Folder")
	remotesContainer.Name = "Remotes"
	remotesContainer.Parent = script.Parent
end

const NetworkServer = {}
NetworkServer.__index = NetworkServer

export type NetworkServer = {
	active: boolean,
	name: string,
	parent: Instance?,
	garbager: Garbager.Garbager,
	signals: { [string]: Signal.Signal<(Player, ...any)> },
	callbacks: { [string]: (player: Player, ...any) -> ...any },
	remotes: NetworkUtils.Remotes,
	event: RemoteEvent,
	uEvent: UnreliableRemoteEvent,
	func: RemoteFunction,
	fire: (self: NetworkServer, eventName: string, player: Player, ...any) -> (),
	fireList: (self: NetworkServer, eventName: string, players: { Player }, ...any) -> (),
	fireFilter: (self: NetworkServer, eventName: string, predicate: (player: Player) -> boolean, ...any) -> (),
	fireAll: (self: NetworkServer, eventName: string, ...any) -> (),
	uFire: (self: NetworkServer, eventName: string, player: Player, ...any) -> (),
	uFireList: (self: NetworkServer, eventName: string, players: { Player }, ...any) -> (),
	uFireFilter: (self: NetworkServer, eventName: string, predicate: (player: Player) -> boolean, ...any) -> (),
	uFireAll: (self: NetworkServer, eventName: string, ...any) -> (),
	on: (self: NetworkServer, eventName: string) -> Signal.Signal<(Player, ...any)>,
	connect: (self: NetworkServer, eventName: string, listener: (player: Player, ...any) -> ()) -> Signal.Connection<(Player, ...any)>,
	bind: (self: NetworkServer, eventName: string, callback: (player: Player, ...any) -> ...any) -> (),
	connectTo: (self: NetworkServer, eventName: string, dictonary: { [any]: any }, methodName: string?) -> Signal.Connection<(Player, ...any)>,
	bindTo: (self: NetworkServer, eventName: string, dictonary: { [any]: any }, methodName: string?) -> (),
	destroy: (self: NetworkServer) -> ()
}

const function processSignal(self: NetworkServer, eventName: string, player: Player, ...: any)
	const signal = self.signals[eventName]
	if signal ~= nil then
		signal:fire(player, ...)
	end
end

const function processCallback(self: NetworkServer, eventName: string, player: Player, ...: any)
	const callback = self.callbacks[eventName]
	if callback ~= nil then
		return callback(player, ...)
	end
	
	return nil
end

const function new(name: string, parent: Instance?): NetworkServer
	assert(RunService:IsServer())
	assert(typeof(name) == "string")
	
	assert(remotesContainer:FindFirstChild(name) == nil)
	
	const remotes = Instance.new("Folder")
	remotes.Name = name
	
	const event = Instance.new("RemoteEvent")
	event.Name = "RE"
	event.Parent = remotes
	
	const uEvent = Instance.new("UnreliableRemoteEvent")
	uEvent.Name = "URE"
	uEvent.Parent = remotes
	
	const func = Instance.new("RemoteFunction")
	func.Name = "RF"
	func.Parent = remotes
	
	const self = setmetatable({
		active = true,
		name = name,
		parent = parent,
		garbager = Garbager.new(),
		signals = {},
		callbacks = {},
		remotes = remotes,
		event = event,
		uEvent = uEvent,
		func = func
	}, NetworkServer)
	
	event.OnServerEvent:Connect(function(player, eventName, ...)
		processSignal(self, eventName, player, ...)
	end)
	
	uEvent.OnServerEvent:Connect(function(player, eventName, ...)
		processSignal(self, eventName, player, ...)
	end)
	
	func.OnServerInvoke = function(player, eventName, ...)
		return processCallback(self, eventName, player, ...)
	end
	
	self.garbager:add(remotes)
	remotes.Parent = remotesContainer
	
	if parent ~= nil then
		self.garbager:add(NetworkUtils.destroying(parent, function()
			self:destroy()
		end))
	end
	
	return self
end

function NetworkServer.new(name: string): NetworkServer
	return new(name)
end

function NetworkServer.fromParent(parent: Instance): NetworkServer
	assert(parent:GetAttribute(NetworkUtils.networkNameAttribute) == nil)
	
	const name = HttpService:GenerateGUID(false)
	parent:SetAttribute(NetworkUtils.networkNameAttribute, name)
	
	return new(name, parent)
end

function NetworkServer.fire(self: NetworkServer, eventName: string, player: Player, ...: any)
	self.event:FireClient(player, eventName, ...)
end

function NetworkServer.fireList(self: NetworkServer, eventName: string, players: { Player }, ...: any)
	for _, player in players do
		self:fire(eventName, player, ...)
	end
end

function NetworkServer.fireFilter(self: NetworkServer, eventName: string, predicate: (player: Player) -> boolean, ...: any)
	const players = {}
	
	for _, player in Players:GetPlayers() do
		if predicate(player) then
			table.insert(players, player)
		end
	end
	
	self:fireList(eventName, players, ...)
end

function NetworkServer.fireAll(self: NetworkServer, eventName: string, ...: any)
	const players = Players:GetPlayers()
	self:fireList(eventName, players, ...)
end

function NetworkServer.uFire(self: NetworkServer, eventName: string, player: Player, ...: any)
	self.uEvent:FireClient(player, eventName, ...)
end

function NetworkServer.uFireList(self: NetworkServer, eventName: string, players: { Player }, ...: any)
	for _, player in players do
		self:uFire(eventName, player, ...)
	end
end

function NetworkServer.uFireFilter(self: NetworkServer, eventName: string, predicate: (player: Player) -> boolean, ...: any)
	const players = {}
	
	for _, player in Players:GetPlayers() do
		if predicate(player) then
			table.insert(players, player)
		end
	end
	
	self:uFireList(eventName, players, ...)
end

function NetworkServer.uFireAll(self: NetworkServer, eventName: string, ...: any)
	const players = Players:GetPlayers()
	self:uFireList(eventName, players, ...)
end

function NetworkServer.on(self: NetworkServer, eventName: string): Signal.Signal<(Player, ...any)>
	local signal = self.signals[eventName]
	if not signal then
		signal = self.garbager:add(Signal.new())
		self.signals[eventName] = signal
	end
	
	return signal
end

function NetworkServer.connect(self: NetworkServer, eventName: string, listener: (player: Player, ...any) -> ()): Signal.Connection<(Player, ...any)>
	return self:on(eventName):connect(listener)
end

function NetworkServer.bind(self: NetworkServer, eventName: string, callback: (player: Player, ...any) -> ...any)
	self.callbacks[eventName] = callback
end

function NetworkServer.connectTo(self: NetworkServer, eventName: string, dictionary: { [any]: any }, methodName: string?): Signal.Connection<(Player, ...any)>
	const parsedMethodName, includeSelf = NetworkUtils.parseMethodName(if methodName ~= nil then methodName else eventName)
	
	const methodFn = dictionary[parsedMethodName]
	assert(typeof(methodFn) == "function")
	
	return self:connect(if methodName ~= nil then eventName else parsedMethodName, function(player, ...)
		if includeSelf then
			methodFn(dictionary, player, ...)
		else
			methodFn(player, ...)
		end
	end)
end

function NetworkServer.bindTo(self: NetworkServer, eventName: string, dictionary: { [any]: any }, methodName: string?)
	const parsedMethodName, includeSelf = NetworkUtils.parseMethodName(if methodName ~= nil then methodName else eventName)
	
	const methodFn = dictionary[parsedMethodName]
	assert(typeof(methodFn) == "function")
	
	self:bind(if methodName ~= nil then eventName else parsedMethodName, function(player, ...)
		if includeSelf then
			return methodFn(dictionary, player, ...)
		else
			return methodFn(player, ...)
		end
	end)
end

function NetworkServer.destroy(self: NetworkServer)
	if not self.active then
		return
	end
	
	self.active = false
	
	if self.parent ~= nil then
		self.parent:SetAttribute(NetworkUtils.networkNameAttribute, nil)
	end
	
	self.garbager:destroy()
end

return NetworkServer
