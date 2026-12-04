--!strict
-- Things in the world you can use: market stalls open their menu, the old
-- fisherman gives tips, and trampolines bounce you high.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TextChatService = game:GetService("TextChatService")

local Ui = require(script.Parent.Ui)
local Sounds = require(script.Parent.Sounds)

local BOUNCE_SPEED = 95

local TIPS = {
	"Klicka inte när flötet bara nafsar. Vänta tills ! syns!",
	"Varje ny art i indexet ger en rejäl bonus.",
	"Var 20:e minut kommer Gyllene timmen. Då nappar de sällsynta fiskarna oftare.",
	"Fiska med vänner så får alla mer mynt.",
	"Skattkistor dyker upp på öarna ibland. Håll utkik efter glittret!",
	"Ute på bryggan når du djupare vatten.",
	"Beten ger fler mynt per fisk. Testa Betekistan!",
	"Kom tillbaka i morgon, din dagliga belöning växer för varje dag i rad.",
}

local player = Players.LocalPlayer
local rng = Random.new()

local Interact = {}

function Interact.start(panels: { [string]: Frame })
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local panel = prompt:GetAttribute("Panel")
		if typeof(panel) == "string" and panels[panel] then
			Ui.open(panels[panel])
		elseif prompt.Name == "Talk" then
			local tip = TIPS[rng:NextInteger(1, #TIPS)]
			local head = prompt.Parent
			-- A speech bubble where the chat allows it, and always as text on screen.
			pcall(function()
				TextChatService:DisplayBubble(head :: BasePart, tip)
			end)
			Ui.toast(`Gamle Gösta: {tip}`, Ui.Colors.Gold, 5)
		end
	end)

	local lastBounce = 0
	local function hookBounce(part: Instance)
		if not part:IsA("BasePart") then
			return
		end
		part.Touched:Connect(function(hit)
			local character = player.Character
			if not character or not hit:IsDescendantOf(character) or os.clock() - lastBounce < 0.4 then
				return
			end
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				lastBounce = os.clock()
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, BOUNCE_SPEED, v.Z)
				Sounds.play("Bounce")
			end
		end)
	end
	for _, part in CollectionService:GetTagged("Bounce") do
		hookBounce(part)
	end
	CollectionService:GetInstanceAddedSignal("Bounce"):Connect(hookBounce)
end

return Interact
