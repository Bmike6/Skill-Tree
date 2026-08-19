--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local service = require(game.ReplicatedStorage.Modules.Shared.Service)
local render = require(script.Render)
local parser = require(script.Parser)
local input = require(script.InputController)
local skillTreeData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Data"):WaitForChild("SkillTreeNodes"))


export type SkillTreeService = {
	openSkillTree:()->()
}

local SkillTreeService = service.implmentation({}::SkillTreeService, {})




function SkillTreeService.openSkillTree()
	local f = render.createFrameBuffer()
	if not f then return end
	input.setFrameControllerInputs(f)
	render.generateTreeMap(skillTreeData[1], f,
		(function()
			local t = {} 
			for i=1, 2 do
				t[i] = i				
			end
			return t
		end)()
	)
end



-- internal methods --



return SkillTreeService
