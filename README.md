# Network

# Server

```lua
const network = Network.server.new("Example")
const coins = { 1, 2, 3 }

network:connect("collectCoin", function(player: Player, coinId: number)
	print(`{player.Name} collect coin {coinId}`)
end)

network:bind("getCoins", function(player: Player)
	return coins
end)

network:fire("updateCoins", player, coins)
network:fireAll("updateCoins", coins)
```

# Client

```lua
const network = Network.client.new("Example")

network:connect("updateCoins", function(coins: { number })
	...
end)

network:fire("collectCoin", 1)
const coins = network:fetch("getCoins")
```

# Dictonary
## connect/bind events to dictonary

```lua
const ClickService = {
	clicks = 0
}

type ClickService = typeof(ClickService)

function ClickService.addGlobalClick(self: ClickService, player: Player)
	self.clicks += 1
end

function ClickService.getGlobalClicks(self: ClickService, player: Player)
	return self.clicks
end

network:connectTo("add", ClickService, "addGlobalClick")
network:bindTo("get", ClickService, "getGlobalClicks")
```
