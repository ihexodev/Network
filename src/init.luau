const NetworkServer = require("@self/NetworkServer")
const NetworkClient = require("@self/NetworkClient")

export type NetworkServer = NetworkServer.NetworkServer
export type NetworkClient = NetworkClient.NetworkClient

return {
	server = NetworkServer,
	client = NetworkClient
}
