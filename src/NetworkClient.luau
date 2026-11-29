const RunService = game:GetService("RunService")

const Signal = require("../Signal")
const Garbager = require("../Garbager")

const NetworkUtils = require("./NetworkUtils")

local remotesContainer = script.Parent:WaitForChild("Remotes")

const NetworkClient = {}
NetworkClient.__index = NetworkClient

export type NetworkClient = {
	active: boolean,
	name: string,
	parent: Instance?,
	garbager: Garbager.Garbager,
	signals: { [string]: Signal.Signal<...any> },
	remotes: NetworkUtils.Remotes,
	event: RemoteEvent,
	uEvent: UnreliableRemoteEvent,
	func: RemoteFunction,
	fire: (self: NetworkClient, eventName: string, ...any) -> (),
	uFire: (self: NetworkClient, eventName: string, ...any) -> (),
	fetch: (self: NetworkClient, eventName: string, ...any) -> ...any,
	on: (self: NetworkClient, eventName: string) -> Signal.Signal<...any>,
	connect: (self: NetworkClient, eventName: string, listener: (...any) -> ()) -> Signal.Connection<...any>,
	connectTo: (self: NetworkClient, eventName: string, dictonary: { [any]: any }, methodName: string?) -> Signal.Connection<...any>,
	destroy: (self: NetworkClient) -> ()
}

const function processSignal(self: NetworkClient, eventName: string, ...: any)
	const signal = self.signals[eventName]
	if signal ~= nil then
		signal:fire(...)
	end
end

const function new(name: string, parent: Instance?): NetworkClient
	assert(RunService:IsClient())
	assert(typeof(name) == "string")
	
	const remotes = remotesContainer:WaitForChild(name)
	assert(remotes ~= nil)
	
	const event = remotes:WaitForChild("RE") :: RemoteEvent
	const uEvent = remotes:WaitForChild("URE") :: UnreliableRemoteEvent
	const func = remotes:WaitForChild("RF") :: RemoteFunction
	
	assert(event ~= nil and uEvent ~= nil and func ~= nil)
	
	const self = setmetatable({
		active = true,
		name = name,
		parent = parent,
		garbager = Garbager.new(),
		signals = {},
		remotes = remotes,
		event = event,
		uEvent = uEvent,
		func = func
	}, NetworkClient)
	
	event.OnClientEvent:Connect(function(eventName, ...)
		processSignal(self, eventName, ...)
	end)
	
	uEvent.OnClientEvent:Connect(function(eventName, ...)
		processSignal(self, eventName, ...)
	end)
	
	self.garbager:add(NetworkUtils.destroying(remotes, function()
		self:destroy()
	end))
	
	return self
end

function NetworkClient.new(name: string): NetworkClient
	return new(name)
end

function NetworkClient.fromParent(parent: Instance): NetworkClient
	local name = parent:GetAttribute(NetworkUtils.networkNameAttribute)
	if not name then
		name = parent:GetAttributeChangedSignal(NetworkUtils.networkNameAttribute):Wait()
	end
	
	return new(name, parent)
end

function NetworkClient.fire(self: NetworkClient, eventName: string, ...: any)
	self.event:FireServer(eventName, ...)
end

function NetworkClient.uFire(self: NetworkClient, eventName: string, ...: any)
	self.uEvent:FireServer(eventName, ...)
end

function NetworkClient.fetch(self: NetworkClient, eventName: string, ...: any): ...any
	return self.func:InvokeServer(eventName, ...)
end

function NetworkClient.on(self: NetworkClient, eventName: string): Signal.Signal<...any>
	local signal = self.signals[eventName]
	if not signal then
		signal = self.garbager:add(Signal.new())
		self.signals[eventName] = signal
	end
	
	return signal
end

function NetworkClient.connect(self: NetworkClient, eventName: string, listener: (...any) -> ()): Signal.Connection<...any>
	return self:on(eventName):connect(listener)
end

function NetworkClient.connectTo(self: NetworkClient, eventName: string, dictionary: { [any]: any }, methodName: string?): Signal.Connection<...any>
	const parsedMethodName, includeSelf = NetworkUtils.parseMethodName(if methodName ~= nil then methodName else eventName)

	const methodFn = dictionary[parsedMethodName]
	assert(typeof(methodFn) == "function")

	return self:connect(if methodName ~= nil then eventName else parsedMethodName, function(...)
		if includeSelf then
			methodFn(dictionary, ...)
		else
			methodFn(...)
		end
	end)
end


function NetworkClient.destroy(self: NetworkClient)
	if not self.active then
		return
	end

	self.active = false
	self.garbager:destroy()
end

return NetworkClient
