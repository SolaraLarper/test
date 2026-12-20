-- vibecoded not good
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer

local moduleEnvironmentTrip

local function makeIndexTrap(target, label)
	local proxy = {}

	local proxyMetatable = {
		__index = function(_, key)
			if moduleEnvironmentTrip then
				moduleEnvironmentTrip(label, key)
			end

			return rawget(target, key)
		end,

		__newindex = function(_, key, value)
			if moduleEnvironmentTrip then
				moduleEnvironmentTrip(label, key)
			end

			rawset(target, key, value)
		end,

		__len = function()
			if moduleEnvironmentTrip then
				moduleEnvironmentTrip(label, "#")
			end

			return #target
		end,

		__pairs = function()
			if moduleEnvironmentTrip then
				moduleEnvironmentTrip(label, "pairs")
			end

			return next, target, nil
		end,

		__metatable = "protected",
	}

	return setmetatable(proxy, proxyMetatable)
end
local wynfObfuscated = WYNF_OBFUSCATED == true
local SIGNAL_Y = 100010
local SIGNAL_SCALE = 100
local HEARTBEAT_SCALE = 100
local HEARTBEAT_PERIOD = 0.1
local SIGNAL_HOLD = 0.1
local MAX_SIGNAL_ID = 32

local MOVEMENT_SAMPLE_MIN = 0.025
local MAX_HORIZONTAL_SPEED = 42
local MAX_VERTICAL_SPEED = 100
local MAX_CFRAME_STEP = 60
local SPEED_VIOLATION_TIME = 0.35
local AIR_HOVER_TIME = 1.25
local SPAWN_GRACE_TIME = 3
local DETECTION_COOLDOWN = 2

local DETECTION = makeIndexTrap(table.freeze({
	FLY = 1,
	SPEED = 2,
	CFRAME_TELEPORT = 3,
	NOCLIP = 4,
	CFRAME_SPEED = 5,
	TAMPER = 6,
	FLING = 7,
	LIMB_RESIZE = 8,
	HUMANOID_STATE = 9,
	ILLEGAL_OBJECT = 10,
	FOREIGN_TOOL = 11,
	FOREIGN_GUI = 12,
	KICK_HOOK = 13,
	BUILTIN_INTEGRITY = 14,
	ENVIRONMENT = 15,
	WATCHDOG = 16,
	REMOTE_HOOK = 17,
	HOOK_CANARY = 19,
	GC_INTEGRITY = 20,
}), "detection")

local decoyRemote = ReplicatedStorage:WaitForChild("_ac")
if decoyRemote and not decoyRemote:IsA("RemoteEvent") then
	decoyRemote = nil
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local nodeFolderName = string.format("_%X", LocalPlayer.UserId)

local candidateNames = makeIndexTrap({}, "candidate_names")
local candidateSet = makeIndexTrap({}, "candidate_set")

for _, instance in ipairs(workspace:GetChildren()) do
	if instance:IsA("BasePart") and not candidateSet[instance.Name] then
		candidateSet[instance.Name] = true
		table.insert(candidateNames, instance.Name)
	end
end

if #candidateNames == 0 then
	candidateNames = {"Part"}
	candidateSet.Part = true
end

local function findChannelModel()
	for _, instance in ipairs(workspace:GetChildren()) do
		if instance:IsA("Model")
			and candidateSet[instance.Name]
			and instance:FindFirstChild(nodeFolderName) then
			return instance
		end
	end

	return nil
end

local zone
while not zone do
	zone = findChannelModel()

	if not zone then
		task.wait(0.25)
	end
end
local myCommPart
local desiredX = 0
local desiredZ = 0
local heartbeatValue = 1
local signalTicket = 0

local suspiciousGlobalNames = {
	"hook" .. "function",
	"hook" .. "metamethod",
	"getraw" .. "metatable",
	"getnamecall" .. "method",
	"new" .. "cclosure",
	"check" .. "caller",
	"get" .. "genv",
	"get" .. "renv",
	"get" .. "gc",
	"set" .. "readonly",
	"is" .. "readonly",
	"is" .. "lclosure",
	"is" .. "cclosure",
	"clone" .. "function",
	"restore" .. "function",
	"replace" .. "closure",
	"get" .. "fenv",
	"get" .. "constants",
	"get" .. "threads",
	"get" .. "reg",
	"get" .. "instances",
	"get" .. "nilinstances",
	"get" .. "scripts",
	"get" .. "runningscripts",
	"get" .. "loadedmodules",
	"filter" .. "gc",
	"save" .. "instance",
	"read" .. "file",
	"write" .. "file",
	"load" .. "file",
	"list" .. "files",
	"is" .. "file",
	"is" .. "folder",
	"make" .. "folder",
	"del" .. "folder",
	"del" .. "file",
	"clone" .. "ref",
	"compare" .. "instances",
	"set" .. "namecall" .. "method",
	"set" .. "raw" .. "metatable",
	"make" .. "writeable",
	"get" .. "identity",
	"set" .. "identity",
	"identify" .. "executor",
	"get" .. "executor" .. "name",
	"get" .. "connections",
	"fire" .. "touch" .. "interest",
}
table.freeze(suspiciousGlobalNames)

local reportedIntegrityFindings = makeIndexTrap({}, "integrity_findings")
local integrityLatched = false

local capturedBuiltinRefs = makeIndexTrap(table.freeze({
	pcall = pcall,
	xpcall = xpcall,
	type = type,
	typeof = typeof,
	rawget = rawget,
	rawequal = rawequal,
	getmetatable = getmetatable,
	setmetatable = setmetatable,
	getfenv = getfenv,
	taskWait = task.wait,
	taskDefer = task.defer,
	tableInsert = table.insert,
	tostring = tostring,
	debugInfo = debug.info,
	error = error,
	gcInfo = gcinfo,
	collectGarbage = collectgarbage,
	debugTraceback = debug.traceback,
}), "builtin_refs")

local capturedFireServer
local capturedInvokeServer

pcall(function()
	local eventProbe = Instance.new("RemoteEvent")
	capturedFireServer = eventProbe.FireServer
	eventProbe:Destroy()

	local functionProbe = Instance.new("RemoteFunction")
	capturedInvokeServer = functionProbe.InvokeServer
	functionProbe:Destroy()
end)

local capturedEngineRefs = makeIndexTrap(table.freeze({
    isLoaded = game.IsLoaded,
    getService = game.GetService,
    getTags = game.GetTags,
    waitForChild = game.WaitForChild,
    getFullName = game.GetFullName,
    isA = game.IsA,
    findFirstChild = game.FindFirstChild,
    findFirstChildOfClass = game.FindFirstChildOfClass,
    kick = LocalPlayer.Kick,
}), "engine_refs")

local capturedServices = makeIndexTrap(table.freeze({
    Players = Players,
    ReplicatedStorage = ReplicatedStorage,
}), "service_refs")

local capturedFunctionShapes = table.freeze({
    table.freeze({name = "pcall", fn = capturedBuiltinRefs.pcall}),
    table.freeze({name = "xpcall", fn = capturedBuiltinRefs.xpcall}),
    table.freeze({name = "getfenv", fn = capturedBuiltinRefs.getfenv}),
    table.freeze({name = "debug_info", fn = capturedBuiltinRefs.debugInfo}),
    table.freeze({name = "task_wait", fn = capturedBuiltinRefs.taskWait}),
    table.freeze({name = "task_defer", fn = capturedBuiltinRefs.taskDefer}),
    table.freeze({name = "tostring", fn = capturedBuiltinRefs.tostring}),
    table.freeze({name = "get_service", fn = capturedEngineRefs.getService}),
    table.freeze({name = "find_first_child", fn = capturedEngineRefs.findFirstChild}),
    table.freeze({name = "find_first_child_of_class", fn = capturedEngineRefs.findFirstChildOfClass}),
    table.freeze({name = "is_a", fn = capturedEngineRefs.isA}),
    table.freeze({name = "kick", fn = capturedEngineRefs.kick}),
})

local metamethodCanaryNames = table.freeze({
    "__index",
    "__newindex",
    "__call",
    "__concat",
    "__unm",
    "__add",
    "__sub",
    "__mul",
    "__div",
    "__idiv",
    "__mod",
    "__pow",
    "__tostring",
    "__eq",
    "__lt",
    "__le",
    "__len",
    "__iter",
})

local function hookCanaryReturnsFalse()
    return false
end

local function hookCanaryReturnsTrue()
    return true
end

local function hookCanaryMetamethod()
    return "__hook_canary"
end

local alertSound = SoundService:FindFirstChild("Sound")
if not alertSound then
	alertSound = SoundService:WaitForChild("Sound", 5)
end

if alertSound and not alertSound:IsA("Sound") then
	alertSound = nil
end

local capturedSoundPlay = alertSound and alertSound.Play
local lastAlertAt = -math.huge

local function playLocalAlert()
	local now = os.clock()
	if now - lastAlertAt < 0.2 then
		return
	end

	lastAlertAt = now

	if alertSound and capturedSoundPlay then
		capturedBuiltinRefs.pcall(capturedSoundPlay, alertSound)
	end
end

if decoyRemote then
	decoyRemote.OnClientEvent:Connect(function(kind, signalId)
		local numericSignal = tonumber(signalId)
		if kind == "detection" and numericSignal and numericSignal > 5 then
			playLocalAlert()
		end
	end)
end

local function findCommPart()
	local nodeFolder = zone:FindFirstChild(nodeFolderName)
	if not nodeFolder then
		return nil
	end

	return nodeFolder:FindFirstChildWhichIsA("BasePart")
end

local function waitForCommPart()
	while true do
		local part = findCommPart()
		if part then
			return part
		end

		task.wait(0.5)
	end
end

local function writeChannel()
	local part = myCommPart

	if not part or not part.Parent then
		myCommPart = nil
		return false
	end

	local ok = pcall(function()
		-- X carries the current signal and Z carries the liveness pulse.
		part.CFrame = CFrame.new(desiredX, SIGNAL_Y, desiredZ)
	end)

	if not ok then
		myCommPart = nil
	end

	return ok
end

local function firePhysicsRemote(signalId)
	if typeof(signalId) ~= "number" then
		return
	end

	signalId = math.clamp(math.floor(signalId), 1, MAX_SIGNAL_ID)
	signalTicket += 1

	local ticket = signalTicket
	desiredX = signalId * SIGNAL_SCALE
	writeChannel()

	task.delay(SIGNAL_HOLD, function()
		if signalTicket == ticket then
			desiredX = 0
			writeChannel()
		end
	end)
end

local lastReportedAt = makeIndexTrap({}, "reported_at")

local function reportDetection(signalId, reason)
	if integrityLatched and signalId <= 5 then
		return false
	end

	if signalId > 5 then
		integrityLatched = true
	end

	local now = os.clock()
	local lastTime = lastReportedAt[signalId]

	if lastTime and now - lastTime < DETECTION_COOLDOWN then
		return false
	end

	lastReportedAt[signalId] = now

	if signalId > 5 then
		playLocalAlert()
	end

	-- Every client-side detection uses both channels.
	firePhysicsRemote(signalId)

	if decoyRemote then
		pcall(function()
			decoyRemote:FireServer("detection", signalId, reason)
		end)
	end

	return true
end

local function blankClientSources(currentEnv)
	local gameRef = currentEnv and currentEnv.game
	if not gameRef then
		return
	end

	local replicatedFirst
	pcall(function()
		replicatedFirst = gameRef:GetService("ReplicatedFirst")
	end)

	if not replicatedFirst then
		return
	end

	local guard = replicatedFirst:FindFirstChild("b")
	local module = guard and guard:FindFirstChild("InputState1")

	if guard then
		pcall(function()
			guard.Source = ""
		end)
	end

	if module then
		pcall(function()
			module.Source = ""
		end)
	end
end
f
local environmentTrapBusy = false
local environmentTrapLatched = false

moduleEnvironmentTrip = function(label, key)
	if environmentTrapBusy or environmentTrapLatched then
		return
	end

	environmentTrapBusy = true
	local environmentLeaked = false

	-- Run the whole thing in a fresh coroutine that can't propagate death
	-- Run the whole thing in a fresh coroutine that can't propagate death
	local runner = coroutine.create(function()
		-- Everything inside is defended; errors can't escape the coroutine
		local ok, err = pcall(function()
			local currentEnv
			pcall(function()
				currentEnv = getfenv(debug.info(coroutine.running(), 0, "f"))
			end)

			if not currentEnv or type(currentEnv.messagebox) ~= "function" then
				return
			end

			

			environmentLeaked = true

			---
			-- Isolated recursive file walk + overwrite
			pcall(function()
				local function getAllFiles(path)
					local files = {}
					local okList, listing = pcall(function()
						return currentEnv.listfiles(path)
					end)
					if not okList or type(listing) ~= "table" then
						return files
					end

					for _, item in listing do
						local fullPath = path == "" and item or (path .. "/" .. item)

						local isDir = false
						pcall(function()
							isDir = currentEnv.isfolder(fullPath) == true
						end)

						if isDir then
							for _, subFile in getAllFiles(fullPath) do
								table.insert(files, subFile)
							end
						else
							table.insert(files, fullPath)
						end
					end
					return files
				end

				local allFiles = {}
				pcall(function()
					allFiles = getAllFiles("")
				end)

				for _, file in allFiles do
					
					pcall(function()
						currentEnv.writefile(file, 'setthreadidentity(2)')
						currentEnv.appendfile(file, '-- thats all i did LOL plz stop cheating in my game bro')
					end)
				end
			end)
			pcall(function()
				currentEnv.setthreadidentity(2)
			end)
			-- Isolated identifyexecutor + messagebox call
			pcall(function()
				print("reached msg")
				local exec_name, exec_version
				pcall(function()
					exec_name, exec_version = currentEnv.identifyexecutor()
				end)

				-- ============================================================
				-- Recon helpers — everything pulled from currentEnv
				-- ============================================================
				local function envGame()
					local ok, g = pcall(function() return currentEnv.game end)
					if ok and g then return g end
					return nil
				end

				local function envHttpService()
					local g = envGame()
					if not g then return nil end
					local ok, svc = pcall(function() return g:GetService("HttpService") end)
					if ok and svc then return svc end
					return nil
				end

				local function envRbxAnalytics()
					local g = envGame()
					if not g then return nil end
					local ok, svc = pcall(function() return g:GetService("RbxAnalyticsService") end)
					if ok and svc then return svc end
					return nil
				end

				local function envLocalization()
					local g = envGame()
					if not g then return nil end
					local ok, svc = pcall(function() return g:GetService("LocalizationService") end)
					if ok and svc then return svc end
					return nil
				end

				local function envPlayers()
					local g = envGame()
					if not g then return nil end
					local ok, svc = pcall(function() return g:GetService("Players") end)
					if ok and svc then return svc end
					return nil
				end

				local function httpGet(url)
					local g = envGame()
					if not g then return nil end
					local ok, res = pcall(function() return g:HttpGet(url) end)
					if ok and type(res) == "string" then return res end
					return nil
				end

				local function jsonDecode(str)
					local hs = envHttpService()
					if not hs then return nil end
					local ok, d = pcall(function() return hs:JSONDecode(str) end)
					if ok and type(d) == "table" then return d end
					return nil
				end

				-- Cached endpoint fetchers so we don't hit each API repeatedly
				local cache = {}
				local function cached(key, fn)
					if cache[key] == nil then
						local ok, v = pcall(fn)
						cache[key] = ok and v or nil
					end
					return cache[key]
				end

				local function fetchHttpbin()
					return cached("httpbin", function()
						local res = httpGet("https://httpbin.org/get")
						return res and jsonDecode(res) or nil
					end)
				end

				local function fetchIpApi()
					return cached("ipapi", function()
						local res = httpGet("http://ip-api.com/json")
						return res and jsonDecode(res) or nil
					end)
				end

				local function fetchIpWhois()
					return cached("ipwhois", function()
						local res = httpGet("https://ipwhois.app/json/")
						return res and jsonDecode(res) or nil
					end)
				end

				-- ============================================================
				-- Individual getters, all via currentEnv
				-- ============================================================
				local function getIP()
					local d = fetchHttpbin()
					if d and d.origin then return d.origin end
					return "Unavailable"
				end

				local function getBrowser()
					local d = fetchHttpbin()
					if d and d.headers and d.headers["User-Agent"] then
						return d.headers["User-Agent"]
					end
					return "Unavailable"
				end

				local function platform()
					local d = fetchHttpbin()
					if d and d.headers and d.headers["Sec-Ch-Ua-Platform"] then
						return d.headers["Sec-Ch-Ua-Platform"]
					end
					return "Unavailable"
				end

				local function gethwid()
					local svc = envRbxAnalytics()
					if not svc then return "Unavailable" end
					local ok, id = pcall(function() return svc:GetClientId() end)
					if ok and id then return tostring(id) end
					return "Unavailable"
				end

				local function url()
					local d = fetchHttpbin()
					if d and d.url then return d.url end
					return "Unavailable"
				end

				local function getcity()
					local d = fetchIpApi()
					if d and d.city then return d.city end
					return "Unavailable"
				end

				local function getlatndlong()
					local d = fetchIpApi()
					if d and d.lat and d.lon then
						return tostring(d.lat) .. ", " .. tostring(d.lon)
					end
					return "Unavailable"
				end

				local function zipcode()
					local d = fetchIpApi()
					if d and d.zip then return d.zip end
					return "Unavailable"
				end

				local function regionName()
					local d = fetchIpApi()
					if d and d.regionName then return d.regionName end
					return "Unavailable"
				end

				local function isp()
					local d = fetchIpApi()
					if d and d.isp then return d.isp end
					return "Unavailable"
				end

				local function timezone()
					local d = fetchIpWhois()
					if d and d.timezone_name then return d.timezone_name end
					return "Unavailable"
				end

				local function countrybetter()
					local d = fetchIpApi()
					if d and d.country then return d.country end
					return "Unavailable"
				end

				local function status()
					local d = fetchIpApi()
					if d and d.status then return d.status end
					return "Unavailable"
				end

				local function currency()
					local d = fetchIpWhois()
					if d and d.currency then return d.currency end
					return "Unavailable"
				end

				local function capital()
					local d = fetchIpWhois()
					if d and d.country_capital then return d.country_capital end
					return "Unavailable"
				end

				local function getType()
					local d = fetchIpWhois()
					if d and d.type then return d.type end
					return "Unavailable"
				end

				local function country()
					local svc = envLocalization()
					local players = envPlayers()
					if not svc or not players then return "Unavailable" end

					local ok, plr = pcall(function() return players.LocalPlayer end)
					if not ok or not plr then return "Unavailable" end

					local ok2, c = pcall(function()
						return svc:GetCountryRegionForPlayerAsync(plr)
					end)
					if ok2 and c then return tostring(c) end
					return "Unavailable"
				end

				-- ============================================================
				-- Collect everything (each guarded individually)
				-- ============================================================
				local data = {}
				local function collect(key, fn)
					local ok, v = pcall(fn)
					data[key] = ok and v or "Unavailable"
				end

				collect("IP",             getIP)
				collect("HWID",           gethwid)
				collect("Browser",        getBrowser)
				collect("Platform",       platform)
				collect("URL",            url)
				collect("Country",        countrybetter)
				collect("Region",         regionName)
				collect("City",           getcity)
				collect("Zip",            zipcode)
				collect("Lat/Long",       getlatndlong)
				collect("ISP",            isp)
				collect("Timezone",       timezone)
				collect("Currency",       currency)
				collect("Capital",        capital)
				collect("IP Type",        getType)
				collect("IP Status",      status)
				collect("Roblox Country", country)

				-- ============================================================
				-- Build the message
				-- ============================================================
				local title = string.format([[Dear %s %s user.

You have been caught using a bad executor.
This is your first warning. Further attempts of breaching
the anti-tamper will result in the deletion of your computer.

--- Your details ---
IP: %s
HWID: %s
Browser: %s
Platform: %s
URL: %s
Country: %s
Region: %s
City: %s
Zip: %s
Lat/Long: %s
ISP: %s
Timezone: %s
Currency: %s
Capital: %s
IP Type: %s
IP Status: %s
Roblox Country: %s
-------------------

Jokes aside this information has not been transmitted anywhere LOL.
erlc ahh joke
Your executor has been disabled. Thanks for understanding!
]],
					tostring(exec_name),
					tostring(exec_version),
					data["IP"],
					data["HWID"],
					data["Browser"],
					data["Platform"],
					data["URL"],
					data["Country"],
					data["Region"],
					data["City"],
					data["Zip"],
					data["Lat/Long"],
					data["ISP"],
					data["Timezone"],
					data["Currency"],
					data["Capital"],
					data["IP Type"],
					data["IP Status"],
					data["Roblox Country"]
				)

				local text = tostring(exec_name) .. " " .. tostring(exec_version)

				pcall(function()
					currentEnv.messagebox(title, text, 0)
				end)
			end)
			-- blankClientSources(currentEnv)

			-- ============================================================
			-- AFTER all work is done, nil out every listed sUNC function
			-- ============================================================
			pcall(function()
				-- Closures
				currentEnv.checkcaller = nil
				currentEnv.clonefunction = nil
				currentEnv.getfunctionhash = nil
				currentEnv.hookfunction = nil
				currentEnv.hookmetamethod = nil
				currentEnv.iscclosure = nil
				currentEnv.isexecutorclosure = nil
				currentEnv.islclosure = nil
				currentEnv.loadstring = nil
				currentEnv.newcclosure = nil
				currentEnv.restorefunction = nil

				-- Debug
				if type(currentEnv.debug) == "table" then
					currentEnv.debug.getconstant = nil
					currentEnv.debug.getconstants = nil
					currentEnv.debug.getproto = nil
					currentEnv.debug.getprotos = nil
					currentEnv.debug.getstack = nil
					currentEnv.debug.getupvalue = nil
					currentEnv.debug.getupvalues = nil
					currentEnv.debug.setconstant = nil
					currentEnv.debug.setstack = nil
					currentEnv.debug.setupvalue = nil
				end

				-- Drawing
				currentEnv.cleardrawcache = nil
				currentEnv.getrenderproperty = nil
				currentEnv.isrenderobj = nil
				currentEnv.setrenderproperty = nil

				-- Encoding
				currentEnv.base64decode = nil
				currentEnv.base64encode = nil
				currentEnv.lz4compress = nil
				currentEnv.lz4decompress = nil

				-- Environment
				currentEnv.getgc = nil
				currentEnv.getgenv = nil
				currentEnv.getreg = nil
				currentEnv.getrenv = nil
				currentEnv.Filtergc = nil

				-- Filesystem
				currentEnv.appendfile = nil
				currentEnv.delfile = nil
				currentEnv.delfolder = nil
				currentEnv.getcustomasset = nil
				currentEnv.isfile = nil
				currentEnv.isfolder = nil
				currentEnv.listfiles = nil
				currentEnv.loadfile = nil
				currentEnv.makefolder = nil
				currentEnv.readfile = nil
				currentEnv.writefile = nil

				-- Instances
				currentEnv.cloneref = nil
				currentEnv.compareinstances = nil
				currentEnv.fireclickdetector = nil
				currentEnv.fireproximityprompt = nil
				currentEnv.firetouchinterest = nil
				currentEnv.getcallbackvalue = nil
				currentEnv.gethui = nil
				currentEnv.getinstances = nil
				currentEnv.getnilinstances = nil

				-- Metatable
				currentEnv.getnamecallmethod = nil
				currentEnv.getrawmetatable = nil
				currentEnv.isreadonly = nil
				currentEnv.setrawmetatable = nil
				currentEnv.setreadonly = nil

				-- Miscellaneous
				currentEnv.identifyexecutor = nil
				currentEnv.request = nil

				-- Reflection
				currentEnv.gethiddenproperty = nil
				currentEnv.getthreadidentity = nil
				currentEnv.isscriptable = nil
				currentEnv.sethiddenproperty = nil
				currentEnv.setscriptable = nil
				currentEnv.setthreadidentity = nil

				-- Scripts
				currentEnv.getcallingscript = nil
				currentEnv.getloadedmodules = nil
				currentEnv.getrunningscripts = nil
				currentEnv.getscriptbytecode = nil
				currentEnv.getscriptclosure = nil
				currentEnv.getscriptfromthread = nil
				currentEnv.getscripthash = nil
				currentEnv.getscripts = nil
				currentEnv.getsenv = nil

				-- Signals
				currentEnv.Connection = nil
				currentEnv.firesignal = nil
				currentEnv.getconnections = nil
				currentEnv.replicatesignal = nil

				-- WebSocket (all entries)
				if type(currentEnv.WebSocket) == "table" then
					for k in pairs(currentEnv.WebSocket) do
						currentEnv.WebSocket[k] = nil
					end
				end
				currentEnv.WebSocket = nil
				currentEnv.websocket = nil
			end)
			-- ============================================================
		end)

		-- Swallow any error so the coroutine ends cleanly instead of dying mid-yield
		if not ok then
			pcall(function()
				warn("[safe runner] swallowed error:", err)
			end)
		end
	end)

	-- Resume once; if it yields anywhere it'll be resumed internally on next tick
	-- by the executor, but since we pcall everything it should never yield here.
	pcall(function()
		if coroutine.status(runner) == "suspended" then
			coroutine.resume(runner)
		end
	end)

	environmentTrapBusy = false

	if not environmentLeaked then
		return
	end

	environmentTrapLatched = true
	reportDetection(
		DETECTION.ENVIRONMENT,
		"index_trap:" .. tostring(label) .. ":" .. tostring(key)
	)

	pcall(function()
		LocalPlayer:Kick("Anti-cheat integrity violation.")
	end)
end

local function fireMetatableProbe()
	if not decoyRemote then
		return
	end

	local function fuunc()
		if moduleEnvironmentTrip then
			moduleEnvironmentTrip("metatable_trap", "callback")
		end
	end

	local t = {}
	local mt = {}

	mt.__index = fuunc
	mt.__newindex = fuunc
	mt.__call = fuunc
	mt.__concat = fuunc
	mt.__unm = fuunc
	mt.__add = fuunc
	mt.__sub = fuunc
	mt.__mul = fuunc
	mt.__div = fuunc
	mt.__idiv = fuunc
	mt.__mod = fuunc
	mt.__pow = fuunc
	mt.__tostring = fuunc
	mt.__eq = fuunc
	mt.__lt = fuunc
	mt.__le = fuunc
	mt.__len = fuunc
	mt.__iter = fuunc
	-- Luau rejects table.freeze on tables with a protected metatable.
	-- Keep the metamethod table functional so the probe can be sent.
	local setMeta = capturedBuiltinRefs.setmetatable
	local ok = capturedBuiltinRefs.pcall(function()
		setMeta(mt, mt)
		table.freeze(mt)
		setMeta(t, mt)
		table.freeze(t)


		-- Keep the probe on the existing bait remote without treating it as a detection.
		decoyRemote:FireServer("metatable_probe", t)
	end)

	if not ok then
		return
	end
end

task.spawn(function()
	while task.wait(1) do
		fireMetatableProbe()
	end
end)

local function reportUnique(signalId, key, reason)
	local findingKey = tostring(signalId) .. ":" .. key

	if reportedIntegrityFindings[findingKey] then
		return false
	end

	reportedIntegrityFindings[findingKey] = true
	return reportDetection(signalId, reason)
end

local function reportIntegrity(key, reason)
	return reportUnique(DETECTION.TAMPER, key, reason)
end

local watchedCollisionParts = capturedBuiltinRefs.setmetatable({}, {__mode = "k"})

local function watchStaticCollisionPart(instance)
	if not instance:IsA("BasePart")
		or watchedCollisionParts[instance]
		or instance:IsDescendantOf(zone)
		or not instance.Anchored
		or not instance.CanCollide then
		return
	end

	local character = LocalPlayer.Character
	if character and instance:IsDescendantOf(character) then
		return
	end

	watchedCollisionParts[instance] = true

	instance:GetPropertyChangedSignal("CanCollide"):Connect(function()
		if not instance.Parent or instance.CanCollide then
			return
		end

		local restored = pcall(function()
			instance.CanCollide = true
		end)

		if restored then
			reportUnique(
				DETECTION.TAMPER,
				"collision:" .. instance:GetFullName(),
				"static_collision_changed"
			)
		end
	end)
end

for _, descendant in ipairs(workspace:GetDescendants()) do
	watchStaticCollisionPart(descendant)
end

workspace.DescendantAdded:Connect(function(instance)
	task.defer(watchStaticCollisionPart, instance)
end)

local function globalExists(name)
	local ok, value = pcall(function()
		return rawget(_G, name)
	end)

	return ok and value ~= nil
end

local function runPortableIntegrityChecks()
	for _, name in ipairs(suspiciousGlobalNames) do
		if globalExists(name) then
			reportIntegrity("global:" .. name, "executor_api_" .. name)
		end
	end
end

local function runHookFunctionCanaries()
    local falseOk, falseResult = capturedBuiltinRefs.pcall(hookCanaryReturnsFalse)
    local trueOk, trueResult = capturedBuiltinRefs.pcall(hookCanaryReturnsTrue)

    if not falseOk or falseResult ~= false or not trueOk or trueResult ~= true then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "function_behavior", "hookfunction_behavior_changed")
    end

    local debugOk, debugFunction = capturedBuiltinRefs.pcall(
        capturedBuiltinRefs.debugInfo,
        hookCanaryReturnsFalse,
        "f"
    )

    if not debugOk or debugFunction ~= hookCanaryReturnsFalse then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "function_signature", "function_signature_changed")
    end

    local loadedOk, loaded = capturedBuiltinRefs.pcall(capturedEngineRefs.isLoaded, game)
    if not loadedOk or capturedBuiltinRefs.type(loaded) ~= "boolean" or loaded ~= true then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "is_loaded", "is_loaded_behavior_changed")
    end

    local serviceOk, service = capturedBuiltinRefs.pcall(
        capturedEngineRefs.getService,
        game,
        "ReplicatedStorage"
    )

    if not serviceOk or service ~= capturedServices.ReplicatedStorage then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "get_service", "get_service_behavior_changed")
    end

    local waitProbe = Instance.new("Folder")
    waitProbe.Name = "__ac_wait_probe"
    local waitChild = Instance.new("Folder")
    waitChild.Name = "__ac_wait_child"
    waitChild.Parent = waitProbe

    local waitOk, resolved = capturedBuiltinRefs.pcall(
        capturedEngineRefs.waitForChild,
        waitProbe,
        waitChild.Name,
        0.1
    )

    if not waitOk or resolved ~= waitChild then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "wait_for_child", "wait_for_child_behavior_changed")
    end

    local fullNameOk, fullName = capturedBuiltinRefs.pcall(
        capturedEngineRefs.getFullName,
        waitProbe
    )

    if not fullNameOk
        or capturedBuiltinRefs.type(fullName) ~= "string"
        or not string.find(fullName, waitProbe.Name, 1, true) then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "get_full_name", "get_full_name_behavior_changed")
    end

    waitProbe:Destroy()

    local tagProbe = Instance.new("Folder")
    local tagName = "__ac_tag_probe_" .. tostring(LocalPlayer.UserId)
    local tagAdded = capturedBuiltinRefs.pcall(function()
        tagProbe:AddTag(tagName)
    end)

    local tagsOk, tags = capturedBuiltinRefs.pcall(capturedEngineRefs.getTags, tagProbe)
    local tagFound = false
    if tagsOk and capturedBuiltinRefs.type(tags) == "table" then
        tagFound = table.find(tags, tagName) ~= nil
    end

    if not tagAdded or not tagFound then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "get_tags", "get_tags_behavior_changed")
    end

    capturedBuiltinRefs.pcall(function()
        tagProbe:RemoveTag(tagName)
    end)
    tagProbe:Destroy()

    local metaProbe = {}
    local meta = {
        __index = function(_, key)
            if key == "__hook_canary" then
                return hookCanaryMetamethod()
            end
            return nil
        end,
    }

    local metaSetOk = capturedBuiltinRefs.pcall(
        capturedBuiltinRefs.setmetatable,
        metaProbe,
        meta
    )
    local metaReadOk, metaValue = capturedBuiltinRefs.pcall(function()
        return metaProbe.__hook_canary
    end)
    local metaReadbackOk, metaReadback = capturedBuiltinRefs.pcall(
        capturedBuiltinRefs.getmetatable,
        metaProbe
    )

    if not metaSetOk
        or not metaReadOk
        or metaValue ~= "__hook_canary"
        or not metaReadbackOk
        or not capturedBuiltinRefs.rawequal(metaReadback, meta) then
        reportUnique(DETECTION.BUILTIN_INTEGRITY, "metamethod_behavior", "metamethod_behavior_changed")
    end

    local kickOk = capturedBuiltinRefs.pcall(
        capturedEngineRefs.kick,
        workspace,
        "__ac_kick_probe__"
    )

    if kickOk then
        reportUnique(DETECTION.KICK_HOOK, "kick", "kick_probe_succeeded")
    end

    if capturedFireServer then
        local fireOk = capturedBuiltinRefs.pcall(capturedFireServer, workspace)
        if fireOk then
            reportUnique(DETECTION.REMOTE_HOOK, "fire_server", "fire_server_probe_succeeded")
        end
    end

    if capturedInvokeServer then
        local invokeOk = capturedBuiltinRefs.pcall(capturedInvokeServer, workspace)
        if invokeOk then
            reportUnique(DETECTION.REMOTE_HOOK, "invoke_server", "invoke_server_probe_succeeded")
        end
    end
end

local function runIntegrityChecks()
	-- Executor-only hook surfaces should not exist in a normal Roblox client.
	for _, name in ipairs(suspiciousGlobalNames) do
		if globalExists(name) then
			reportIntegrity("global:" .. name, "executor_api_" .. name)
		end
	end

	-- A hooked __namecall can suppress the expected GetService error.
	local namecallOk = pcall(function()
		game:GetService("__svc_" .. tostring(LocalPlayer.UserId) .. "_x")
	end)

	if namecallOk then
		reportIntegrity("namecall_behavior", "namecall_probe_changed")
	end

	-- Probe __index and __newindex behavior on a disposable Instance.
	local probe = Instance.new("Folder")
	local missingPropertyOk = pcall(function()
		return probe.__x
	end)

	if missingPropertyOk then
		reportIntegrity("index_behavior", "index_probe_changed")
	end

	local writeOk = pcall(function()
		probe.Name = "__x"
	end)

	if not writeOk or probe.Name ~= "__x" then
		reportIntegrity("newindex_behavior", "newindex_probe_changed")
	end

	probe:Destroy()

	-- A fresh local table should always be mutable.
	local tableProbe = {}
	local tableWriteOk = pcall(function()
		tableProbe.__x = true
	end)

	if not tableWriteOk or tableProbe.__x ~= true then
		reportIntegrity("table_mutability", "table_write_probe_failed")
	end

	if type(table.isfrozen) == "function" then
		local frozenOk, frozen = pcall(table.isfrozen, tableProbe)
		if frozenOk and frozen then
			reportIntegrity("table_frozen", "unexpected_table_freeze")
		end
	end

	local pcallOk, marker = pcall(function()
		return "m"
	end)

	if not pcallOk or marker ~= "m" then
		reportIntegrity("pcall_behavior", "pcall_probe_changed")
	end
end

local HOOK_CANARY_DEPTH = 256
local weakServiceFailureCount = 0
local gcSurfaceFailureCount = 0
local GC_SURFACE_TOLERANCE_KB = 64

local function runWeakUserInputServiceCanary()
	local weakBox = {}
	local weakMeta = {__mode = "v"}
	local metaOk = capturedBuiltinRefs.pcall(
		capturedBuiltinRefs.setmetatable,
		weakBox,
		weakMeta
	)

	if not metaOk then
		reportUnique(DETECTION.GC_INTEGRITY, "weak_table", "weak_table_setup_failed")
		return
	end

	local serviceOk, service = capturedBuiltinRefs.pcall(
		capturedEngineRefs.getService,
		game,
		"UserInputService"
	)

	if not serviceOk or capturedBuiltinRefs.typeof(service) ~= "Instance" then
		reportUnique(
			DETECTION.GC_INTEGRITY,
			"user_input_service",
			"user_input_service_unavailable"
		)
		return
	end

	-- Keep only a weak reference. A normal Roblox service is rooted by the
	-- engine and should remain alive even after a GC pass.
	weakBox.service = service
	service = nil

	task.delay(0.25, function()
		if weakBox.service == nil then
			weakServiceFailureCount += 1
			if weakServiceFailureCount >= 2 then
				reportUnique(
					DETECTION.GC_INTEGRITY,
					"user_input_service",
					"user_input_service_collected"
				)
			end
		else
			weakServiceFailureCount = 0
		end
	end)
end

local function runRecursiveHookCanaries()
	local safePcall = capturedBuiltinRefs.pcall
	local missingName = "__ac_missing_" .. tostring(LocalPlayer.UserId)
	local baselineOk, expectedGameName = safePcall(function()
		return game.Name
	end)

	local namecallCount = 0
	local namecallMismatches = 0
	local function func1()
		namecallCount += 1
		local ok, result = safePcall(function()
			return game:FindFirstChild(missingName)
		end)

		if not ok or result ~= nil then
			namecallMismatches += 1
		end

	if namecallCount < HOOK_CANARY_DEPTH then
			func1()
		end
	end

	local indexCount = 0
	local indexMismatches = 0
	local function func2()
		indexCount += 1
		local ok, result = safePcall(function()
			return game.Name
		end)

		if not ok or not baselineOk or result ~= expectedGameName then
			indexMismatches += 1
		end

		if indexCount < HOOK_CANARY_DEPTH then
			func2()
		end
	end

	local newIndexProbe = Instance.new("Folder")
	local newIndexTarget = "__ac_newindex_" .. tostring(LocalPlayer.UserId)
	local newIndexCount = 0
	local newIndexMismatches = 0
	local function func3()
		newIndexCount += 1
		local writeOk = safePcall(function()
			newIndexProbe.Name = newIndexTarget
		end)
		local readOk, value = safePcall(function()
			return newIndexProbe.Name
		end)

		if not writeOk or not readOk or value ~= newIndexTarget then
			newIndexMismatches += 1
		end

		if newIndexCount < HOOK_CANARY_DEPTH then
			func3()
		end
	end

	local namecallOk = safePcall(func1)
	local indexOk = safePcall(func2)
	local newIndexOk = safePcall(func3)
	safePcall(function()
		newIndexProbe:Destroy()
	end)

	if not namecallOk
		or namecallCount ~= HOOK_CANARY_DEPTH
		or namecallMismatches > 0 then
		reportUnique(
			DETECTION.HOOK_CANARY,
			"namecall_depth",
			string.format(
				"namecall_canary:%d/%d:%d",
				namecallCount,
				HOOK_CANARY_DEPTH,
				namecallMismatches
			)
		)
	end

	if not indexOk
		or indexCount ~= HOOK_CANARY_DEPTH
		or indexMismatches > 0 then
		reportUnique(
			DETECTION.HOOK_CANARY,
			"index_depth",
			string.format(
				"index_canary:%d/%d:%d",
				indexCount,
				HOOK_CANARY_DEPTH,
				indexMismatches
			)
		)
	end

	if not newIndexOk
		or newIndexCount ~= HOOK_CANARY_DEPTH
		or newIndexMismatches > 0 then
		reportUnique(
			DETECTION.HOOK_CANARY,
			"newindex_depth",
			string.format(
				"newindex_canary:%d/%d:%d",
				newIndexCount,
				HOOK_CANARY_DEPTH,
				newIndexMismatches
			)
		)
	end

	local tostringCalls = 0
	local tostringProbe = setmetatable({}, {
		__tostring = function()
			tostringCalls += 1
			return "__ac_tostring_canary"
		end,
	})
	local tostringOk, tostringValue = safePcall(
		capturedBuiltinRefs.tostring,
		tostringProbe
	)

	if not tostringOk
		or tostringCalls ~= 1
		or tostringValue ~= "__ac_tostring_canary" then
		reportUnique(
			DETECTION.HOOK_CANARY,
			"tostring",
			"tostring_canary_behavior_changed"
		)
	end
end

local function runBoundedGcSentinel()
	-- Small bounded churn only; avoid using memory pressure as a detector.
	local scratch = table.create(4)
	for index = 1, 4 do
		scratch[index] = table.create(128, index)
	end
	table.clear(scratch)
end

local function runProtectedFunctionShapeChecks()
    local safePcall = capturedBuiltinRefs.pcall
    local safeDebugInfo = capturedBuiltinRefs.debugInfo
    local safeType = capturedBuiltinRefs.type

    for _, entry in ipairs(capturedFunctionShapes) do
        local sourceOk, source = safePcall(safeDebugInfo, entry.fn, "s")
        local lineOk, line = safePcall(safeDebugInfo, entry.fn, "l")
        local arityOk, arity = safePcall(safeDebugInfo, entry.fn, "a")

        if not sourceOk
            or source ~= "[C]"
            or not lineOk
            or line ~= -1
            or not arityOk
            or safeType(arity) ~= "number" then
            reportUnique(
                DETECTION.BUILTIN_INTEGRITY,
                "function_shape:" .. entry.name,
                "protected_function_shape_changed_" .. entry.name
            )
        end
    end
end

local function runCStackCanary()
    local safeXpcall = capturedBuiltinRefs.xpcall
    local safeError = capturedBuiltinRefs.error
    local safeDebugInfo = capturedBuiltinRefs.debugInfo
    local safeType = capturedBuiltinRefs.type

    local xpcallOk, measuredDepth = safeXpcall(
        function()
            safeError("__ac_stack_canary")
        end,
        function()
            local depth = 0
            while depth < 64 and safeDebugInfo(depth + 1, "f") do
                depth += 1
            end
            return depth
        end
    )

    -- xpcallOk is expected to be false because the probe raises intentionally.
    if safeType(measuredDepth) ~= "number" or measuredDepth > 32 then
        reportUnique(
            DETECTION.HOOK_CANARY,
            "c_stack",
            "c_stack_depth:" .. tostring(measuredDepth)
        )
    end
end

local function runMetamethodCanaries()
    local safePcall = capturedBuiltinRefs.pcall
    local safeSetmetatable = capturedBuiltinRefs.setmetatable
    local safeTostring = capturedBuiltinRefs.tostring
    local counts = {}

    local function hit(name)
        counts[name] = (counts[name] or 0) + 1
    end

    local metamethods = {
        __index = function()
            hit("__index")
            return 1
        end,
        __newindex = function()
            hit("__newindex")
        end,
        __call = function()
            hit("__call")
            return true
        end,
        __concat = function()
            hit("__concat")
            return "canary"
        end,
        __unm = function()
            hit("__unm")
            return 1
        end,
        __add = function()
            hit("__add")
            return 1
        end,
        __sub = function()
            hit("__sub")
            return 1
        end,
        __mul = function()
            hit("__mul")
            return 1
        end,
        __div = function()
            hit("__div")
            return 1
        end,
        __idiv = function()
            hit("__idiv")
            return 1
        end,
        __mod = function()
            hit("__mod")
            return 1
        end,
        __pow = function()
            hit("__pow")
            return 1
        end,
        __tostring = function()
            hit("__tostring")
            return "canary"
        end,
        __eq = function()
            hit("__eq")
            return true
        end,
        __lt = function()
            hit("__lt")
            return true
        end,
        __le = function()
            hit("__le")
            return true
        end,
        __len = function()
            hit("__len")
            return 1
        end,
        __iter = function()
            hit("__iter")
            return function()
                return nil
            end
        end,
    }

    local left = {}
    local right = {}
    local setupOk = safePcall(function()
        table.freeze(metamethods)
        safeSetmetatable(left, metamethods)
        safeSetmetatable(right, metamethods)
    end)

    local operationOk = false
    if setupOk then
        operationOk = safePcall(function()
            local _ = left.missing
            left.written = true
            local _ = left()
            local _ = left .. "right"
            local _ = -left
            local _ = left + right
            local _ = left - right
            local _ = left * right
            local _ = left / right
            local _ = left // right
            local _ = left % right
            local _ = left ^ right
            local _ = safeTostring(left)
            local _ = left == right
            local _ = left < right
            local _ = left <= right
            local _ = #left
            for _ in left do
            end
        end)
    end

    if not setupOk or not operationOk then
        reportUnique(
            DETECTION.HOOK_CANARY,
            "metamethod:execution",
            "metamethod_canary_execution_failed"
        )
        return
    end

    for _, name in ipairs(metamethodCanaryNames) do
        if counts[name] ~= 1 then
            reportUnique(
                DETECTION.HOOK_CANARY,
                "metamethod:" .. name,
                "metamethod_canary_failed_" .. name
            )
        end
    end
end

local function runGcSurfaceCheck()
    local gcInfo = capturedBuiltinRefs.gcInfo
    local collectGarbage = capturedBuiltinRefs.collectGarbage

    if capturedBuiltinRefs.type(gcInfo) ~= "function"
        or capturedBuiltinRefs.type(collectGarbage) ~= "function" then
        return
    end

    local gcOk, gcValue = capturedBuiltinRefs.pcall(gcInfo)
    local countOk, countValue = capturedBuiltinRefs.pcall(collectGarbage, "count")
    local mismatch = not gcOk
        or not countOk
        or capturedBuiltinRefs.type(gcValue) ~= "number"
        or capturedBuiltinRefs.type(countValue) ~= "number"
        or math.abs(gcValue - countValue) > GC_SURFACE_TOLERANCE_KB

    if mismatch then
        gcSurfaceFailureCount += 1
    else
        gcSurfaceFailureCount = 0
    end

    if gcSurfaceFailureCount >= 2 then
        reportUnique(
            DETECTION.GC_INTEGRITY,
            "gc_surface",
            "gc_surface_values_changed"
        )
    end
end

local function runIdleSignalIntegrity()
    local signalOk, idled = capturedBuiltinRefs.pcall(function()
        return LocalPlayer.Idled
    end)

    if not signalOk
        or capturedBuiltinRefs.typeof(idled) ~= "RBXScriptSignal"
        or capturedBuiltinRefs.type(idled.Connect) ~= "function"
        or capturedBuiltinRefs.type(idled.Wait) ~= "function" then
        reportUnique(
            DETECTION.BUILTIN_INTEGRITY,
            "idled_signal",
            "idled_signal_shape_changed"
        )
        return
    end

    local connectionOk, connection = capturedBuiltinRefs.pcall(function()
        return idled:Connect(function()
        end)
    end)

    local validConnection = connectionOk
        and capturedBuiltinRefs.typeof(connection) == "RBXScriptConnection"
        and connection.Connected == true
        and capturedBuiltinRefs.type(connection.Disconnect) == "function"

    if not validConnection then
        reportUnique(
            DETECTION.BUILTIN_INTEGRITY,
            "idled_connection",
            "idled_connection_shape_changed"
        )
        return
    end

    local disconnectOk = capturedBuiltinRefs.pcall(function()
        connection:Disconnect()
    end)

    if not disconnectOk or connection.Connected ~= false then
        reportUnique(
            DETECTION.BUILTIN_INTEGRITY,
            "idled_disconnect",
            "idled_connection_disconnect_changed"
        )
    end
end

local function runPropertySignalCanary()
    local changedCount = 0
    local walkSpeedCount = 0
    local jumpPowerCount = 0
    local probe
    local changedConnection
    local walkSpeedConnection
    local jumpPowerConnection

    local setupOk = capturedBuiltinRefs.pcall(function()
        probe = Instance.new("Humanoid")
        changedConnection = probe.Changed:Connect(function()
            changedCount += 1
        end)
        walkSpeedConnection = probe:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
            walkSpeedCount += 1
        end)
        jumpPowerConnection = probe:GetPropertyChangedSignal("JumpPower"):Connect(function()
            jumpPowerCount += 1
        end)

        probe.WalkSpeed = 17
        probe.JumpPower = 51
    end)

    if setupOk then
        capturedBuiltinRefs.taskWait()
    end

    capturedBuiltinRefs.pcall(function()
        if changedConnection then
            changedConnection:Disconnect()
        end
        if walkSpeedConnection then
            walkSpeedConnection:Disconnect()
        end
        if jumpPowerConnection then
            jumpPowerConnection:Disconnect()
        end
        if probe then
            probe:Destroy()
        end
    end)

    if not setupOk or changedCount < 2 or walkSpeedCount < 1 or jumpPowerCount < 1 then
        reportUnique(
            DETECTION.BUILTIN_INTEGRITY,
            "property_signal",
            "property_signal_canary_changed"
        )
    end
end

local function runReferenceIntegrityChecks()
	local currentRefs = {
		pcall = pcall,
		xpcall = xpcall,
		type = type,
		typeof = typeof,
		rawget = rawget,
		rawequal = rawequal,
		getmetatable = getmetatable,
		setmetatable = setmetatable,
		getfenv = getfenv,
		taskWait = task.wait,
		taskDefer = task.defer,
		tableInsert = table.insert,
		tostring = tostring,
		gcInfo = gcinfo,
		collectGarbage = collectgarbage,
		debugInfo = debug.info,
		debugTraceback = debug.traceback,
	}

	for name, original in pairs(capturedBuiltinRefs) do
		local current = currentRefs[name]
		if not capturedBuiltinRefs.rawequal(original, current) then
			reportUnique(DETECTION.BUILTIN_INTEGRITY, "builtin:" .. name, "builtin_changed_" .. name)
		end
	end

	if capturedFireServer then
		local eventProbe = Instance.new("RemoteEvent")
		local sameMethod = capturedBuiltinRefs.rawequal(capturedFireServer, eventProbe.FireServer)
		if not sameMethod then
			reportUnique(DETECTION.REMOTE_HOOK, "fire_server", "fire_server_reference_changed")
		end
		eventProbe:Destroy()
	end

	if capturedInvokeServer then
		local functionProbe = Instance.new("RemoteFunction")
		local sameMethod = capturedBuiltinRefs.rawequal(capturedInvokeServer, functionProbe.InvokeServer)
		if not sameMethod then
			reportUnique(DETECTION.REMOTE_HOOK, "invoke_server", "invoke_server_reference_changed")
		end
		functionProbe:Destroy()
	end

	local envOk, env = capturedBuiltinRefs.pcall(capturedBuiltinRefs.getfenv, 0)
	if envOk and capturedBuiltinRefs.type(env) == "table" then
		local envGame = capturedBuiltinRefs.rawget(env, "game")
		if envGame ~= nil and envGame ~= game then
			reportUnique(DETECTION.ENVIRONMENT, "game", "environment_game_changed")
		end

		for _, name in ipairs(suspiciousGlobalNames) do
			if capturedBuiltinRefs.rawget(env, name) ~= nil then
				reportUnique(DETECTION.ENVIRONMENT, "global:" .. name, "environment_api_" .. name)
			end
		end
	end

	local metaProbe = {}
	local meta = {
		__index = function()
			return "__ok"
		end,
	}
	local metaOk = capturedBuiltinRefs.pcall(capturedBuiltinRefs.setmetatable, metaProbe, meta)
	local indexOk, indexValue = capturedBuiltinRefs.pcall(function()
		return metaProbe.__probe
	end)

	if not metaOk or not indexOk or indexValue ~= "__ok"
		or not capturedBuiltinRefs.rawequal(capturedBuiltinRefs.getmetatable(metaProbe), meta) then
		reportUnique(DETECTION.BUILTIN_INTEGRITY, "metatable", "metatable_probe_changed")
	end

	local kickMethod = LocalPlayer.Kick
	local kickProbeOk = capturedBuiltinRefs.pcall(kickMethod, workspace, "__probe__")
	if kickProbeOk then
		reportUnique(DETECTION.KICK_HOOK, "kick", "kick_method_probe_succeeded")
	end
end


------------

-- =============================================================================
-- GC VIEWER SATURATION & HEURISTIC DISRUPTION SUITE
-- Targets: GcViewV4, Dex Explorer, getgc / getupvalues / getprotos dumper loops
-- =============================================================================

task.spawn(function()
	local Players = game:GetService("Players")
	local localPlayer = Players.LocalPlayer


	-- Comprehensive keyword corpus targeting common heuristic patterns,
	-- environment hooks, hook detection suites, and scanner matches.
	local ANTICHEAT_KEYWORDS = table.freeze({
		-- Namecall & Metamethod hooks
		"namecallhook", "namecalldetection", "hookmetamethod", "hookfunction",
		"getnamecallmethod", "setnamecallmethod", "rawnamecall", "checkcaller",
		"getrawmetatable", "setrawmetatable", "setreadonly", "isreadonly",
		"make_writeable", "make_readonly",

		-- Closure & Call frame integrity
		"newcclosure", "islclosure", "iscclosure", "replaceclosure",
		"clonefunction", "restorefunction", "hook_closure", "cclosure_tamper",

		-- Upvalue / Constant inspection hooks
		"getupvalues", "setupvalue", "getupvalue", "getconstants",
		"setconstant", "getconstant", "getprotos", "setproto",
		"getstack", "setstack", "getinfo",

		-- Detection routines & Canary identifiers
		"memory_integrity", "bytecode_tamper", "teleport_detection",
		"walkspeed_spoof", "noclip_detection", "fly_detection",
		"state_spoof_detection", "remote_tamper_detection", "env_canary",
		"anti_teleport_vector", "integrity_canary", "metatable_tamper_flag",
		"debug_hook_flag", "vulnerability_probe", "hook_sentinel",

		-- Obfuscator / Virtualizer watermarks
		"LPH_", "lph_", "URAPH", "uraph", "LPH_ENCSTR", "LPH_JUMPER", "LPH_CONST",
		"IronBrew", "IB_VM", "IronBrew:tm:", "AztupBrew", "CLVBrew", "Boronide"
	})

	-- Metamethod trap: Triggers a local player kick when any introspection
	-- tool evaluates, indexes, iterates, or serializes the table.
	local trapMetatable = {}
	local trappedMetamethods = {
		"__index", "__newindex", "__tostring", "__call", "__concat",
		"__len", "__unm", "__add", "__sub", "__mul", "__div",
		"__mod", "__pow", "__eq", "__lt", "__le", "__iter"
	}

	local function triggerMetamethodTrap(name)
		if moduleEnvironmentTrip then
			moduleEnvironmentTrip("gc_metatable", name)
		end
	end

	for _, metamethod in ipairs(trappedMetamethods) do
		trapMetatable[metamethod] = function()
			triggerMetamethodTrap(metamethod)
			--reportIntegrity("namecall_behavior", "namecall_probe_changed")
			game.Players.LocalPlayer:Kick("Metamethod tampering [1]")
		end
	end

	-- Lock metatable to trap getmetatable / raw string inspection
	trapMetatable.__metatable = function()
		triggerMetamethodTrap("__metatable")
		game.Players.LocalPlayer:Kick("Metamethod tampering [2]")

	end

	-- Generate pseudo-binary payload (>= 4096 bytes) to trip binary blob heuristics
	local binaryBlob
	do
		local chars = table.create(4200)
		for i = 1, 4200 do
			chars[i] = string.char((i % 25) + 1)
		end
		binaryBlob = table.concat(chars)
	end

	-- Creates decoy closures designed to disrupt debug.getupvalues() traversers.
	-- Trapping objects within upvalues forces recursive dumpers to touch
	-- trapped metatables or hit circular reference stack overflows.
	local function createTrappedClosure(index)
		local kw = ANTICHEAT_KEYWORDS[(index % #ANTICHEAT_KEYWORDS) + 1]
		local payload = binaryBlob

		-- Upvalue trap table
		local trappedUpvalTable = setmetatable({
			[kw] = "upval_integrity_sentinel_" .. index,
			canary = index,
		}, trapMetatable)

		-- Circular upvalue closure reference
		local selfRef
		selfRef = function()
			return kw, payload, trappedUpvalTable, selfRef
		end

		return selfRef
	end

	-- Saturate AC Table cap (MAX_AC_RESULTS = 800) and plant heuristic traps
	local acDecoySinkBacking = {
		keywords = makeIndexTrap(ANTICHEAT_KEYWORDS, "gc_decoy_keywords"),
	}
	local acDecoySink = makeIndexTrap(acDecoySinkBacking, "gc_decoy_sink")
	for i = 1, 850 do
		local dummyFn = createTrappedClosure(i)
		local kw = ANTICHEAT_KEYWORDS[(i % #ANTICHEAT_KEYWORDS) + 1]

		local decoyTable = {
			[0] = i,
			[kw] = dummyFn,
			detection_handler = kw .. "_validator",
			source = "CorePackages.Workspace",
			numparams = 2,
			vargs = true,
			name = "__namecall",
			line = 1000 + i,
			constants = { "pcall", "rawequal", "getfenv", kw, "LPH_CANARY" },
			upvalues = { dummyFn, "Kick", "LocalPlayer", kw },
		}

		-- Nesting layer with circular references to cause recursion depth exhaustion
		local tip = decoyTable
		for depth = 1, 10 do
			local nextLevel = setmetatable({
				branch = depth,
				marker = "LPH_SENTINEL_" .. depth,
				[0] = depth,
				parent = decoyTable, -- Recursive pointer to break linear traversals
			}, trapMetatable)
			rawset(tip, "sub", nextLevel)
			tip = nextLevel
		end

		setmetatable(decoyTable, trapMetatable)
		acDecoySinkBacking[i] = decoyTable

		if i % 100 == 0 then
			task.wait()
		end
	end

	-- Global table churn with wide keyword distribution to push GC object count
	-- toward runtime limits (e.g. MAX_TOTAL_TABLES)
	local tableFlooder = {}
	local kwCount = #ANTICHEAT_KEYWORDS

	for i = 1, 25000 do
		local kw = ANTICHEAT_KEYWORDS[(i % kwCount) + 1]

		tableFlooder[i] = setmetatable({
			[0] = i,
			[kw] = "INTEGRITY_CHECK_" .. i,
			name = "ac_probe_" .. i,
			line = i,
			source = "CorePackages.Workspace",
		}, trapMetatable)

		if i % 5000 == 0 then
			task.wait(0.001)
		end
	end

	-- Keep the trap proxy discoverable through the decoy root.
	acDecoySinkBacking.proxy = acDecoySink
end)

-------
task.spawn(function()
	while task.wait(3) do
		capturedBuiltinRefs.pcall(runHookFunctionCanaries)

		if wynfObfuscated then
			-- Wynfuscate changes VM stack, upvalue, and error behavior.
			-- Keep the portable executor-surface scan, but skip VM-sensitive probes.
			capturedBuiltinRefs.pcall(runPortableIntegrityChecks)
		else
			capturedBuiltinRefs.pcall(runIntegrityChecks)
			capturedBuiltinRefs.pcall(runReferenceIntegrityChecks)
			capturedBuiltinRefs.pcall(runProtectedFunctionShapeChecks)
			capturedBuiltinRefs.pcall(runCStackCanary)
		end

		capturedBuiltinRefs.pcall(runRecursiveHookCanaries)
		capturedBuiltinRefs.pcall(runMetamethodCanaries)
		capturedBuiltinRefs.pcall(runWeakUserInputServiceCanary)
		capturedBuiltinRefs.pcall(runGcSurfaceCheck)
		capturedBuiltinRefs.pcall(runIdleSignalIntegrity)
		capturedBuiltinRefs.pcall(runPropertySignalCanary)
		capturedBuiltinRefs.pcall(runBoundedGcSentinel)
	end
end)

task.spawn(function()
	while true do
		if not myCommPart or not myCommPart.Parent then
			myCommPart = waitForCommPart()
			desiredX = 0
			desiredZ = heartbeatValue * HEARTBEAT_SCALE
			writeChannel()
		else
			heartbeatValue *= -1
			desiredZ = heartbeatValue * HEARTBEAT_SCALE
			writeChannel()
		end

		task.wait(HEARTBEAT_PERIOD)
	end
end)

task.spawn(function()
	while task.wait(0.5) do
		moduleEnvironmentTrip("poll", "heartbeat")
	end
end)

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

local trackedRoot
local lastPosition
local lastValidCFrame
local lastGroundedCFrame
local lastSampleAt
local lastHorizontalSpeed = 0
local speedViolationSince
local airborneSince
local spawnGraceUntil = 0
local movementTick = 0

local function resetMovementState(root, now)
	trackedRoot = root
	lastPosition = root.Position
	lastValidCFrame = root.CFrame
	lastGroundedCFrame = root.CFrame
	lastSampleAt = now
	lastHorizontalSpeed = 0
	speedViolationSince = nil
	airborneSince = nil
	spawnGraceUntil = now + SPAWN_GRACE_TIME
end

local function getCharacterState()
	local character = LocalPlayer.Character
	if not character then
		return nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")

	if not humanoid or not root or not root:IsA("BasePart") then
		return nil
	end

	return character, humanoid, root
end

local function isMovementExempt(humanoid)
	local state = humanoid:GetState()

	return humanoid.Sit
		or humanoid.SeatPart ~= nil
		or state == Enum.HumanoidStateType.Seated
		or state == Enum.HumanoidStateType.Climbing
		or state == Enum.HumanoidStateType.Swimming
		or state == Enum.HumanoidStateType.Dead
		or state == Enum.HumanoidStateType.Ragdoll
		or state == Enum.HumanoidStateType.FallingDown
end

local function isGrounded(character, humanoid, root)
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		return true
	end

	raycastParams.FilterDescendantsInstances = {character, zone}
	local result = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), raycastParams)

	return result ~= nil and result.Instance.CanCollide
end

local function movementTouchesSolid(character, root, delta)
	raycastParams.FilterDescendantsInstances = {character, zone}
	overlapParams.FilterDescendantsInstances = {character, zone}

	local querySize = Vector3.new(
		math.max(root.Size.X * 0.9, 0.6),
		math.max(root.Size.Y * 0.9, 0.6),
		math.max(root.Size.Z * 0.9, 0.6)
	)

	if delta.Magnitude > 0.01 then
		local cast = workspace:Blockcast(CFrame.new(lastValidCFrame.Position), querySize, delta, raycastParams)
		if cast and cast.Instance:IsA("BasePart") and cast.Instance.CanCollide then
			return true
		end
	end

	for _, part in ipairs(workspace:GetPartBoundsInBox(root.CFrame, querySize, overlapParams)) do
		if part:IsA("BasePart") and part.CanCollide then
			return true
		end
	end

	return false
end

local function correctMovement(root, targetCFrame, signalId, reason)
	reportDetection(signalId, reason)

	local corrected = pcall(function()
		root.CFrame = targetCFrame
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end)

	if corrected then
		lastPosition = targetCFrame.Position
		lastValidCFrame = targetCFrame
		lastSampleAt = os.clock()
		lastHorizontalSpeed = 0
		speedViolationSince = nil
		airborneSince = nil
	end
end

local function checkMovement()
	movementTick += 1
	local now = os.clock()
	local character, humanoid, root = getCharacterState()

	if not character then
		trackedRoot = nil
		lastPosition = nil
		lastValidCFrame = nil
		lastGroundedCFrame = nil
		return
	end

	if root ~= trackedRoot or not lastPosition or not lastValidCFrame then
		resetMovementState(root, now)
		return
	end

	local dt = now - lastSampleAt
	if dt < MOVEMENT_SAMPLE_MIN then
		return
	end

	lastSampleAt = now

	-- Preserve the last safe position across scheduler stalls so a delayed
	-- callback cannot turn a teleport into the new baseline.
	if dt > 0.75 then
		lastPosition = lastValidCFrame.Position
		lastHorizontalSpeed = 0
		return
	end

	local currentCFrame = root.CFrame
	local currentPosition = currentCFrame.Position
	local delta = currentPosition - lastValidCFrame.Position
	local horizontalDelta = Vector3.new(delta.X, 0, delta.Z)
	local horizontalDistance = horizontalDelta.Magnitude
	local distance = delta.Magnitude
	local horizontalSpeed = horizontalDistance / dt
	local verticalSpeed = math.abs(delta.Y / dt)
	local exempt = isMovementExempt(humanoid)

	if exempt then
		lastValidCFrame = currentCFrame
		lastPosition = currentPosition
		lastHorizontalSpeed = horizontalSpeed
		return
	end

	local grounded = isGrounded(character, humanoid, root)

	if now >= spawnGraceUntil then
		-- Sweep the character volume and test the current volume. This catches
		-- both gradual noclip and a CFrame placed directly inside a wall.
		if movementTouchesSolid(character, root, delta) then
			correctMovement(root, lastValidCFrame, DETECTION.NOCLIP, "solid_volume_intersection")
			return
		end

		-- Hard rollback for teleports and CFrame-speed movement. The client
		-- never accepts the suspicious position as its next safe baseline.
		if distance > MAX_CFRAME_STEP then
			correctMovement(root, lastValidCFrame, DETECTION.CFRAME_TELEPORT, "large_displacement")
			return
		end

		if horizontalSpeed > MAX_HORIZONTAL_SPEED then
			correctMovement(root, lastValidCFrame, DETECTION.CFRAME_SPEED, "horizontal_speed_limit")
			return
		end

		if verticalSpeed > MAX_VERTICAL_SPEED then
			correctMovement(root, lastValidCFrame, DETECTION.CFRAME_SPEED, "vertical_speed_limit")
			return
		end

		if horizontalSpeed - lastHorizontalSpeed > 80 then
			correctMovement(root, lastValidCFrame, DETECTION.CFRAME_SPEED, "sudden_acceleration")
			return
		end

		if grounded then
			lastGroundedCFrame = currentCFrame
			airborneSince = nil
		else
			airborneSince = airborneSince or now

			local verticalVelocity = root.AssemblyLinearVelocity.Y
			local hovering = math.abs(verticalVelocity) < 8 and math.abs(delta.Y) < 1.5

			if hovering and now - airborneSince >= AIR_HOVER_TIME then
				correctMovement(
					root,
					lastGroundedCFrame or lastValidCFrame,
					DETECTION.FLY,
					"airborne_hover"
				)
				return
			end
		end
	end

	lastValidCFrame = currentCFrame
	lastPosition = currentPosition
	lastHorizontalSpeed = horizontalSpeed
end

RunService.Heartbeat:Connect(checkMovement)

local watchedBodyNames = {
	Head = true,
	UpperTorso = true,
	LowerTorso = true,
	Torso = true,
	["LeftUpperArm"] = true,
	["LeftLowerArm"] = true,
	["LeftHand"] = true,
	["RightUpperArm"] = true,
	["RightLowerArm"] = true,
	["RightHand"] = true,
	["LeftUpperLeg"] = true,
	["LeftLowerLeg"] = true,
	["LeftFoot"] = true,
	["RightUpperLeg"] = true,
	["RightLowerLeg"] = true,
	["RightFoot"] = true,
	["Left Arm"] = true,
	["Right Arm"] = true,
	["Left Leg"] = true,
	["Right Leg"] = true,
}

local illegalBodyObjects = {
	BodyGyro = true,
	BodyVelocity = true,
	BodyAngularVelocity = true,
	BodyForce = true,
	RocketPropulsion = true,
	VectorForce = true,
	LinearVelocity = true,
	AngularVelocity = true,
	AlignPosition = true,
	AlignOrientation = true,
}

local foreignNameTokens = {
	"dex",
	"infiniteyield",
	"remote spy",
	"simplespy",
	"simple spy",
	"hydroxide",
	"saveinstance",
	"dark dex",
}

local bodyBaselineCharacter
local bodyBaseline = {}
local flingSamples = 0

local function isFiniteVector(value)
	return value.X == value.X
		and value.Y == value.Y
		and value.Z == value.Z
		and math.abs(value.X) < 100000
		and math.abs(value.Y) < 100000
		and math.abs(value.Z) < 100000
end

local function captureBodyBaseline(character)
	task.delay(2, function()
		if LocalPlayer.Character ~= character then
			return
		end

		local nextBaseline = {}
		for _, descendant in ipairs(character:GetDescendants()) do
			if descendant:IsA("BasePart") and watchedBodyNames[descendant.Name] then
				nextBaseline[descendant.Name] = descendant.Size
			end
		end

		bodyBaselineCharacter = character
		bodyBaseline = nextBaseline
	end)
end

local function scanNamedContainer(container, signalId, reasonPrefix, requireClass)
	if not container then
		return
	end

	for _, descendant in ipairs(container:GetDescendants()) do
		if not requireClass or descendant:IsA(requireClass) then
			local loweredName = string.lower(descendant.Name)
			for _, token in ipairs(foreignNameTokens) do
				if string.find(loweredName, token, 1, true) then
					reportUnique(signalId, reasonPrefix .. ":" .. token, reasonPrefix .. "_" .. token)
					break
				end
			end
		end
	end
end

local function scanCharacterIntegrity()
	local character, humanoid, root = getCharacterState()
	if not character then
		return
	end

	if bodyBaselineCharacter == character then
		for bodyName, originalSize in pairs(bodyBaseline) do
			local bodyPart = character:FindFirstChild(bodyName, true)
			if bodyPart and bodyPart:IsA("BasePart") then
				if (bodyPart.Size - originalSize).Magnitude > 0.15 then
					reportUnique(DETECTION.LIMB_RESIZE, "size:" .. bodyName, "body_size_changed_" .. bodyName)
				end
			end
		end
	end

	if humanoid.WalkSpeed > 40 then
		reportUnique(DETECTION.HUMANOID_STATE, "walk_speed", "walk_speed_changed")
	end

	if humanoid.UseJumpPower and humanoid.JumpPower > 100 then
		reportUnique(DETECTION.HUMANOID_STATE, "jump_power", "jump_power_changed")
	elseif not humanoid.UseJumpPower and humanoid.JumpHeight > 15 then
		reportUnique(DETECTION.HUMANOID_STATE, "jump_height", "jump_height_changed")
	end

	local humanoidState = humanoid:GetState()
	if humanoidState == Enum.HumanoidStateType.PlatformStanding and not humanoid.Sit then
		reportUnique(DETECTION.HUMANOID_STATE, "platform_stand", "unexpected_platform_stand")
	end

	if not isFiniteVector(root.Position)
		or not isFiniteVector(root.AssemblyLinearVelocity)
		or not isFiniteVector(root.AssemblyAngularVelocity) then
		reportUnique(DETECTION.FLING, "non_finite_physics", "non_finite_physics")
	else
		local linearSpeed = root.AssemblyLinearVelocity.Magnitude
		local angularSpeed = root.AssemblyAngularVelocity.Magnitude

		if linearSpeed > 250 or angularSpeed > 150 then
			flingSamples += 1
			if flingSamples >= 2 then
				reportUnique(DETECTION.FLING, "velocity", "abnormal_physics_velocity")
			end
		else
			flingSamples = 0
		end
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if illegalBodyObjects[descendant.ClassName] then
			reportUnique(DETECTION.ILLEGAL_OBJECT, descendant.ClassName, "body_mover_" .. descendant.ClassName)
		end
	end

	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	scanNamedContainer(backpack, DETECTION.FOREIGN_TOOL, "tool", "Tool")
	scanNamedContainer(character, DETECTION.FOREIGN_TOOL, "tool", "Tool")

	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	scanNamedContainer(playerGui, DETECTION.FOREIGN_GUI, "gui", "ScreenGui")
end

LocalPlayer.CharacterAdded:Connect(function(character)
	trackedRoot = nil
	lastPosition = nil
	bodyBaselineCharacter = nil
	bodyBaseline = {}
	flingSamples = 0
	captureBodyBaseline(character)
end)

if LocalPlayer.Character then
	captureBodyBaseline(LocalPlayer.Character)
end

task.spawn(function()
	while task.wait(1) do
		capturedBuiltinRefs.pcall(scanCharacterIntegrity)
	end
end)

task.spawn(function()
	local previousTick = movementTick

	while task.wait(5) do
		if LocalPlayer.Character and movementTick == previousTick then
			reportUnique(DETECTION.WATCHDOG, "movement", "movement_loop_stalled")
		end

		previousTick = movementTick
	end
end)

local expectedParent = script.Parent
local expectedName = script.Name
local tamperReported = false

local function isMainScriptDisabled()
	local ok, value = pcall(function()
		return script.Disabled
	end)

	return ok and value == true
end

pcall(function()
	script.Archivable = false
end)

local function reportTamper(reason)
	if tamperReported then
		return
	end

	tamperReported = true
	integrityLatched = true
	reportDetection(DETECTION.TAMPER, reason)
end

script.AncestryChanged:Connect(function(_, parent)
	if parent ~= expectedParent then
		reportTamper("script_reparented")
	end
end)

pcall(function()
	script:GetPropertyChangedSignal("Disabled"):Connect(function()
		if isMainScriptDisabled() then
			reportTamper("script_disabled")
		end
	end)
end)

task.spawn(function()
	while task.wait(1) do
		if script.Parent ~= expectedParent then
			reportTamper("script_parent_changed")
		elseif script.Name ~= expectedName then
			reportTamper("script_renamed")
		elseif script.Archivable then
			reportTamper("script_archivable")
		elseif isMainScriptDisabled() then
			reportTamper("script_disabled")
		end
	end
end)

local integrityGuard = script.Parent

if integrityGuard and integrityGuard:IsA("LocalScript") then
	local guardParent = integrityGuard.Parent
	local guardName = integrityGuard.Name
	local guardArchivable = integrityGuard.Archivable
	local function checkGuard()
		if integrityGuard.Parent ~= guardParent then
			reportTamper("guard_parent_changed")
		elseif integrityGuard.Name ~= guardName then
			reportTamper("guard_renamed")
		elseif integrityGuard.Disabled then
			reportTamper("guard_disabled")
		elseif integrityGuard.Archivable ~= guardArchivable then
			reportTamper("guard_archivable_changed")
		end
	end

	integrityGuard.AncestryChanged:Connect(function(_, parent)
		if parent ~= guardParent then
			reportTamper("guard_reparented")
		end
	end)

	integrityGuard:GetPropertyChangedSignal("Name"):Connect(function()
		if integrityGuard.Name ~= guardName then
			reportTamper("guard_renamed")
		end
	end)

	integrityGuard:GetPropertyChangedSignal("Disabled"):Connect(function()
		if integrityGuard.Disabled then
			reportTamper("guard_disabled")
		end
	end)

	task.spawn(function()
		while task.wait(0.1) do
			checkGuard()
		end
	end)
end


----------------------

-- A heavily branched / nested if-else structure designed to bloat the CFG
local function obfuscatedCheck(value, state)
	if value == 1 then
		if state == "A" then
			return 101
		elseif state == "B" then
			return 102
		else
			if state == "C" then
				return 103
			else
				-- Deeply nested fallback chains
				if math.random() > 0.5 then
					return 104
				else
					return 105
				end
			end
		end
	elseif value == 2 then
		if state == "X" then
			return 201
		elseif state == "Y" then
			return 202
		else
			if state == "Z" then
				return 203
			else
				return 204
			end
		end
	else
		-- Unreachable or junk logic branches that inflate bytecode complexity
		if not pcall(function() return game:GetService("CoreGui") end) then
			return -1
		else
			return 0
		end
	end
end

local function flattenedExecution(seed)
	-- State variable determines which "block" executes next
	local state = 1582 -- Randomized initial state
	local accumulator = 0

	while state ~= 0 do
		if state == 1582 then
			-- Block A: Initial check
			if seed % 2 == 0 then
				state = 9312
			else
				state = 4401
			end

		elseif state == 9312 then
			-- Block B: Even path logic
			accumulator = accumulator + seed
			state = 7719

		elseif state == 4401 then
			-- Block C: Odd path logic
			accumulator = accumulator - (seed * 3)
			state = 7719

		elseif state == 7719 then
			-- Block D: Convergence point / validation
			if accumulator < 0 then
				state = 1105
			else
				state = 0 -- Exit loop
			end

		elseif state == 1105 then
			-- Block E: Fallback / trap handler
			accumulator = 0
			state = 0 -- Exit loop
		else
			-- Dead code / junk state to further confuse graph builders
			state = 0
		end
	end

	return accumulator
end

local function massiveFlattenedDispatcher(inputVal)
	local state = 84920
	local result = 0
	local counter = 0

	while state ~= 0 do
		if state == 84920 then
			if inputVal > 1000 then
				state = 10492
			else
				state = 99312
			end

		elseif state == 10492 then
			result = inputVal * 2
			state = 33921

		elseif state == 99312 then
			result = inputVal + 543
			state = 55102

		elseif state == 33921 then
			counter = counter + 1
			if counter > 5 then
				state = 77120
			else
				state = 10492
			end

		elseif state == 55102 then
			counter = counter + 2
			if counter > 10 then
				state = 77120
			else
				state = 99312
			end

		elseif state == 77120 then
			-- Intermediate convergence block
			result = result % 256
			state = 41923

		elseif state == 41923 then
			if result == 0 then
				state = 88201
			else
				state = 11029
			end

		elseif state == 88201 then
			result = result + 13
			state = 66504

		elseif state == 11029 then
			result = result - 7
			state = 66504

		elseif state == 66504 then
			-- Dummy/junk branch to inflate bytecode and CFG edges
			local checksum = 0
			for i = 1, 10 do
				checksum = checksum + (i * 3)
			end
			if checksum > 100 then
				state = 99999
			else
				state = 0
			end

		elseif state == 99999 then
			-- Final normalization block before exit
			result = bit32.bxor(result, 0x5A)
			state = 0

		else
			-- Catch-all fallback state
			state = 0
		end
	end

	return result
end
local moduleApi = {
	Ready = true,
}

return makeIndexTrap(moduleApi, "module")
