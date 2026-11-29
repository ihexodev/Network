export type Remotes = Folder & {
	RE: RemoteEvent,
	URE: UnreliableRemoteEvent,
	RF: RemoteFunction
}

const NetworkUtils = {
	networkNameAttribute = "networkName"
}

function NetworkUtils.parseMethodName(methodName: string): (string, boolean)
	const prefix = string.sub(methodName, 1, 1)
	if prefix == "." or prefix == ":" then
		return string.sub(methodName, 2), prefix == ":"
	end
	
	return methodName, true
end

function NetworkUtils.destroying(instance: Instance, listener: () -> ()): RBXScriptConnection
	local connection: RBXScriptConnection
	
	const function cleanup()
		if not connection.Connected then
			return
		end
		
		connection:Disconnect()
		listener()
	end
	
	connection = instance.Destroying:Connect(cleanup)
	
	if not instance:IsDescendantOf(game) then
		task.spawn(cleanup)
	end
	
	return connection
end

return NetworkUtils
