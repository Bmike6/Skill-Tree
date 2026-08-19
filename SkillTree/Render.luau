--!strict
local Render = {}
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TreeNodeTable = require(game.ReplicatedStorage:WaitForChild("Modules").Data.SkillTreeNodes)
local Input = require(script.Parent.InputController)
local EasingStyles = require(script.Parent.Parent.Parent.Visuals.EasingStyles)

const NODE_SIZE = UDim2.fromScale(0.136, 0.331)
const NODE_INLINE_SHRINK_SIZE = .1 -- percentage
const EXTEND_AMOUNT = 1.07

const NODE_DELAY_TIME = .14
const NODE_GROW_ANIMATION_TIME = .5


Render.skillTreeGui = nil :: (ScreenGui?)
Render.renderingSkillTree = false 
Render.nodesRendered = {}::{
	{
		node:ImageLabel,
		nodeParent:number?,
	}}
Render.treeLoaded = TreeNodeTable[1]

function Render.createFrameBuffer():Frame?
	if Render.renderingSkillTree then return nil end 
	Render.renderingSkillTree = true

	local skillTreeGui = Instance.new("ScreenGui")
	local backdrop = Instance.new("Frame")
	local moveFrame = Instance.new("Frame")

	backdrop.BackgroundColor3 = Color3.fromRGB(0,0,0)
	backdrop.AnchorPoint = Vector2.new(.5,.5)
	backdrop.Position = UDim2.fromScale(.5,.5)
	backdrop.Size = UDim2.fromScale(2,2)
	backdrop.Parent = skillTreeGui

	moveFrame.AnchorPoint = Vector2.new(.5,.5)
	moveFrame.Position = UDim2.fromScale(.5,.5)
	moveFrame.Size = UDim2.fromScale(.3,.3)
	moveFrame.BackgroundTransparency = 1
	moveFrame.Name = "MoveFrame"
	moveFrame.Parent = skillTreeGui

	skillTreeGui.Parent = (game.Players.LocalPlayer::Player).PlayerGui
	skillTreeGui.Name = "SkillTree"
	Render.skillTreeGui = skillTreeGui
	
	return moveFrame
end

function Render.createHexagonNode(data:{color:Color3?, notUnlocked:boolean?, hidden:boolean}):ImageLabel
	local inLineNodeImage = Instance.new("ImageButton")
	local outLineNodeImage = Instance.new("ImageLabel")
	local nodeImageLayer = Instance.new("ImageLabel")
	local nodeTextLayer = Instance.new("TextLabel")
	
	local uiShadow = Instance.new("UIShadow")


	outLineNodeImage.Size = NODE_SIZE
	outLineNodeImage.AnchorPoint = Vector2.new(.5,.5)
	outLineNodeImage.BackgroundTransparency = 1
	outLineNodeImage.Image = "rbxassetid://88829035298158"
	
	inLineNodeImage.Size = UDim2.fromScale(1-(1*NODE_INLINE_SHRINK_SIZE), 1-(1*NODE_INLINE_SHRINK_SIZE) )
	inLineNodeImage.AnchorPoint = Vector2.new(.5,.5)
	inLineNodeImage.Position = UDim2.fromScale(.5,.5)
	inLineNodeImage.Parent = outLineNodeImage
	inLineNodeImage.BackgroundTransparency = 1
	inLineNodeImage.Image = "rbxassetid://97225481101804"
	inLineNodeImage.ImageColor3 = data.color or Color3.fromRGB(5, 255, 122)
	inLineNodeImage.Name = "TreeNode"


	nodeImageLayer.BackgroundTransparency = 1
	nodeImageLayer.Size = UDim2.fromScale(1,1)
	nodeImageLayer.Image = "s    "
	nodeImageLayer.Parent = inLineNodeImage
	
	uiShadow.Parent = inLineNodeImage
	uiShadow.Color = Color3.fromRGB(255,255,255)
	uiShadow.Transparency = .9
	uiShadow.BlurRadius = UDim.new(1,0)
	uiShadow.Spread = UDim2.fromScale(.75,.75)

	if data.hidden then
		outLineNodeImage.ImageTransparency = 1
		inLineNodeImage.ImageTransparency = .8
		inLineNodeImage.ImageColor3 = Color3.fromRGB(120, 120, 120)
		
		nodeImageLayer.Image = "rbxassetid://12905962634"
		nodeImageLayer.ImageColor3 = Color3.fromRGB(56, 56, 56)
		uiShadow.Enabled = false
	elseif data.notUnlocked then
		inLineNodeImage.ImageTransparency = .65
		inLineNodeImage.ImageColor3 = Color3.fromRGB(120, 120, 120)
		
		nodeImageLayer.ImageColor3 = Color3.fromRGB(56, 56, 56)
		uiShadow.Enabled = false
	end

	outLineNodeImage.Parent = (Render.skillTreeGui::ScreenGui):FindFirstChild("MoveFrame")::Frame
	return outLineNodeImage
end 



function Render.purchasedNodeAnimation(node:ImageLabel)
	
	local function bfsAnimation()
		local function tweenNodes(nodes:{ {nodeNumber:number,
			nodeParent:number, nodeImage:ImageLabel} })
			local alpha = 0
			local totalTime = 0
			local tweenTime = .15
			local growthFactor = 1.3
			local startSize = NODE_SIZE
			local connection = nil :: (RBXScriptConnection?)
			
			connection = RunService.Heartbeat:Connect(function(delta)
				totalTime += delta
				alpha = math.clamp(totalTime/tweenTime, 0, 1)
				if alpha >= 1 and connection then 
					connection:Disconnect() 
				end
				for _, v in nodes do
					if v.nodeImage and v.nodeImage:GetAttribute("Interactable") then
						v.nodeImage.Size = startSize:Lerp(UDim2.fromScale(startSize.X.Scale*growthFactor, startSize.Y.Scale*growthFactor), EasingStyles.Quad.Out(alpha))
					end
				end
			end)
			task.wait(tweenTime)
			connection:Disconnect()
			totalTime = 0
			alpha = 0
			connection = RunService.Heartbeat:Connect(function(delta)
				totalTime += delta
				alpha = math.clamp(totalTime/tweenTime, 0, 1)
				if alpha >= 1 and connection then 
					connection:Disconnect() 
				end
				for _, v in nodes do
					if v.nodeImage and v.nodeImage:GetAttribute("Interactable") then
						v.nodeImage.Size = UDim2.fromScale(startSize.X.Scale*growthFactor, startSize.Y.Scale*growthFactor):Lerp(startSize, EasingStyles.Quad.Out(alpha))
					end
				end
			end)
		end
		local visitedNodes = {}::{number}
		
		
		local renderingNodes = {{
			nodeNumber = node:GetAttribute("NodeNumber"),
			nodeImage = node,
		}}::{
			{
				nodeNumber:number,
				nodeParent:number,
				nodeImage:ImageLabel,
			}
		}
		local pushedNodes = {}::{
			{
				nodeNumber:number,
				nodeParent:number,
				nodeImage:ImageLabel,
			}
		}	
		while #visitedNodes ~= #Render.treeLoaded.nodes do

			for _, node in renderingNodes do
				
				if Render.treeLoaded.nodes[node.nodeNumber].unlockables then
					--[[
					if Render.nodesRendered[node.nodeParent] and not visitedNodes[node.nodeParent] then
						visitedNodes[node.nodeParent] = 1 
						pushedNodes[node.nodeParent] = {
							nodeNumber = node.nodeParent,
							nodeImage = Render.nodesRendered[node.nodeParent].node,
							nodeParent = Render.nodesRendered[node.nodeParent].nodeParent::number
						}
					end
					--]]
					for _, v in Render.treeLoaded.nodes[node.nodeNumber].unlockables :: {number} do
						if not Render.nodesRendered[v] or visitedNodes[v] or #visitedNodes == 1  then continue end
						visitedNodes[v] = 1 
						pushedNodes[v] = {
							nodeNumber = v,
							nodeImage = Render.nodesRendered[v].node,
							nodeParent = node.nodeNumber
						}
					end
					
				end
			end
			task.spawn(function()
				tweenNodes(renderingNodes)
			end)
			renderingNodes = pushedNodes
			pushedNodes = {}
			task.wait(.1)
		end
	end
	
	local alpha = 0
	local totalTime = 0
	local tweenTime = .4
	local growthFactor = 1.25
	local startSize = node.Size
	local connection = nil :: (RBXScriptConnection?)

	(node.Parent::ImageLabel).ZIndex = 99999
	node:SetAttribute("Interactable", false)
	connection = RunService.Heartbeat:Connect(function(delta)
		totalTime += delta
		alpha = math.clamp(totalTime/tweenTime, 0, 1)
		if alpha>=1 and connection then connection:Disconnect() end
		node.Size = startSize:Lerp(UDim2.fromScale(startSize.X.Scale*growthFactor, startSize.Y.Scale*growthFactor), EasingStyles.Quad.Out(alpha))
	end)
	task.wait(tweenTime)
	connection:Disconnect()
	totalTime = 0
	alpha = 0
	tweenTime = .4
	startSize = node.Size
	--task.spawn(function()
	--	bfsAnimation()
	--end)
	connection = RunService.Heartbeat:Connect(function(delta)
		totalTime += delta
		alpha = math.clamp(totalTime/tweenTime, 0, 1)
		if alpha>=1 and connection then connection:Disconnect() end
		node.Size = startSize:Lerp(NODE_SIZE, EasingStyles.Back.Out(alpha))
	end)
	task.wait(tweenTime);
	(node.Parent::ImageLabel).ZIndex = 1
	node:SetAttribute("Interactable", true)
end

function Render.generateTreeMap(tree:typeof(TreeNodeTable[1]), treeFrame:Frame, unlockedNodes:{number})
	local function lerp(a:number, b:number, t:number)
		return a + (b - a) * t
	end
	local function tweenNodes(nodes:{ImageLabel})
		local start = UDim2.fromScale(0,0)
		local alpha = 0
		local totalTime = 0
		local startRotation = 65
		
		local rs : (RBXScriptConnection?); rs = RunService.Heartbeat:Connect(function(delta)
			totalTime += delta
			alpha = math.clamp(totalTime/NODE_GROW_ANIMATION_TIME, 0, 1)
			if alpha >= 1 then (rs::RBXScriptConnection):Disconnect() end
			for _, v in nodes do
				v.Size = start:Lerp(NODE_SIZE, EasingStyles.Back.Out(alpha))
				v.Rotation = lerp(65, 0, EasingStyles.Back.Out(alpha))
			end
		end)		
	end
	local visitedNodes = 0
	local renderingNodes = {{
		nodeNumber = 1,
	}}::{
		{
			nodeNumber:number,
			nodeParent:number,
		}
	}
	local pushedNodes = {}::{
		{
			nodeNumber:number,
			nodeParent:number,
		}
	}	
	Render.treeLoaded = tree
	Render.nodesRendered = {}typeof(Render.nodesRendered)
	while visitedNodes~=#tree.nodes do
		local imageNodesTweening = {}::{[number]:ImageLabel}
		for _, node in renderingNodes do
			Render.nodesRendered[node.nodeNumber] = {node = Render.generateNodeObject(Render.nodesRendered[node.nodeParent] and Render.nodesRendered[node.nodeParent].node, tree.nodes[node.nodeNumber].positionSide,{
				notUnlocked = not unlockedNodes[node.nodeNumber],
				hidden = node.nodeNumber ~= 1 and not unlockedNodes[node.nodeParent]
			}), nodeParent = node.nodeParent}
			Render.nodesRendered[node.nodeNumber].node.Rotation = 65
			Render.nodesRendered[node.nodeNumber].node:SetAttribute("NodeNumber",node.nodeNumber)
			Render.nodesRendered[node.nodeNumber].node:SetAttribute("Purchased", unlockedNodes[node.nodeNumber])
			Render.nodesRendered[node.nodeNumber].node:SetAttribute("Interactable", true)
			
			
			imageNodesTweening[node.nodeNumber] = Render.nodesRendered[node.nodeNumber].node
			visitedNodes += 1
			if not unlockedNodes[node.nodeParent] and node.nodeNumber~=1 then Render.nodesRendered[node.nodeNumber].node.Size = UDim2.fromScale(0,0) continue end
			Input.setNodeInteractable(Render.nodesRendered[node.nodeNumber].node, Render.loadAdjacentNodes)
			Render.nodesRendered[node.nodeNumber].node.Size = UDim2.fromScale(0,0)
			if tree.nodes[node.nodeNumber].unlockables  then
				
				for _, unlockable in tree.nodes[node.nodeNumber].unlockables::{number} do
					pushedNodes[#pushedNodes+1] = {
						nodeNumber = unlockable,
						nodeParent = node.nodeNumber
					}
				end
			end
		end
		tweenNodes(imageNodesTweening)
		task.wait(NODE_DELAY_TIME)
		imageNodesTweening = {}
		renderingNodes = pushedNodes
		pushedNodes = {}
	end
end


function Render.loadAdjacentNodes(nodePosition:number)
	local function lerp(a:number, b:number, t:number)
		return a + (b - a) * t
	end
	local nodeObject = (Render.treeLoaded::typeof(TreeNodeTable[1])).nodes[nodePosition]
	if not nodeObject or not nodeObject.unlockables then return end
	local nodeGuiObject = (Render.nodesRendered[nodePosition].node:FindFirstChild("TreeNode") :: ImageLabel)
	local alpha = 0
	local totalTime = 0
	

	local queuedTweeningNodes = {}::{ImageLabel}
	
	
	nodeGuiObject.ImageColor3 = Render.treeLoaded.nodes[nodePosition].color or Color3.fromRGB(5, 255, 122) -- defualt color
	nodeGuiObject.ImageTransparency = 0


	for _, node in nodeObject.unlockables do
		Render.nodesRendered[node].node.ImageTransparency = 0
		(Render.nodesRendered[node].node:FindFirstChild("TreeNode"):: ImageLabel).ImageTransparency = .65;
		((Render.nodesRendered[node].node:FindFirstChild("TreeNode")::ImageLabel):FindFirstChildWhichIsA("ImageLabel")::ImageLabel).Image = "s  "
		Input.setNodeInteractable(Render.nodesRendered[node].node, Render.loadAdjacentNodes)
		if Render.treeLoaded.nodes[node].unlockables then
			for _, v in Render.treeLoaded.nodes[node].unlockables :: {number} do
				
				Render.nodesRendered[v] = {node = Render.generateNodeObject(Render.nodesRendered[node].node, Render.treeLoaded.nodes[v].positionSide, {
					notUnlocked = false,
					hidden = true,
					color = Render.treeLoaded.nodes[v].color
				}), nodeParent = node} -- could be problem check
				
				Render.nodesRendered[v].node.Rotation = 65
				
				
				Render.nodesRendered[v].node:SetAttribute("NodeNumber", v)
				Render.nodesRendered[v].node:SetAttribute("Purchased", false)
				Render.nodesRendered[v].node:SetAttribute("Interactable", true)
				Render.nodesRendered[v].node.Size = UDim2.fromScale(0,0)
				queuedTweeningNodes[#queuedTweeningNodes+1] = Render.nodesRendered[v] .node
			end
		end
	end
	task.spawn(function()
		Render.purchasedNodeAnimation(nodeGuiObject.Parent::ImageLabel)
	end)
	if #queuedTweeningNodes < 1 then return end
	local rs : (RBXScriptConnection?); rs = RunService.Heartbeat:Connect(function(delta)
		totalTime += delta
		alpha = math.clamp(totalTime/NODE_GROW_ANIMATION_TIME, 0, 1)
		if alpha >= 1 then (rs::RBXScriptConnection):Disconnect() end
		for _, v in queuedTweeningNodes do
			v.Size = UDim2.fromScale(0,0):Lerp(NODE_SIZE, EasingStyles.Back.Out(alpha))
			v.Rotation = lerp(65, 0, EasingStyles.Back.Out(alpha))
		end
	end)
end

function Render.generateNodeObject(previousNode: ImageLabel?, side: number?, data:{notUnlocked:boolean?, color:Color3?, hidden:boolean}): ImageLabel
	side = side and side or 1
	local HexagonObject = Render.createHexagonNode(data)
	local extendMult = EXTEND_AMOUNT
	local parent = (Render.skillTreeGui::ScreenGui):FindFirstChild("MoveFrame")::Frame
	local currentPos = (previousNode and previousNode.Position) or UDim2.fromScale(.4,.7)
	local absSize = HexagonObject.AbsoluteSize
	local parentAbsSize = parent.AbsoluteSize
	local width = absSize.X 
	local height = absSize.Y
	local offsets = {
		[1] = Vector2.new(width / 2, -height * 0.75),
		[2] = Vector2.new(width, 0),
		[3] = Vector2.new(width / 2, height * 0.75),
		[4] = Vector2.new(-width / 2, height * 0.75),
		[5] = Vector2.new(-width, 0),
		[6] = Vector2.new(-width / 2, -height * 0.75),
	}
	local offset = offsets[side] * extendMult
	local xOffsetScale = offset.X / parentAbsSize.X
	local yOffsetScale = offset.Y / parentAbsSize.Y

	HexagonObject.Position = UDim2.new(
		currentPos.X.Scale + xOffsetScale,
		currentPos.X.Offset,
		currentPos.Y.Scale + yOffsetScale,
		currentPos.Y.Offset
	)
	
	return HexagonObject
end


function Render.clearCurrenFrameBuffer()
	table.clear(Render.nodesRendered)
end



return Render
