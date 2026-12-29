local R, manager = ...
local buttons={manager.saved,manager.trash,manager.discoveries,manager.import,manager.calibrate,manager.create}
for i=2,#buttons do
  assert(buttons[i-1].x < buttons[i].x-buttons[i].width,'Overlapping route header buttons')
end
local row=manager.rows[1]
assert(row.tools.x < row.world.x-row.world.width,'Tools overlaps the World toggle')
assert(row.points.x+row.points.width/2==row.width+row.tools.x-row.tools.width/2)
assert(row.edit.x==row.update.x and row.view.x-row.view.width==row.update.x-row.update.width)
assert(row.duplicate.width==row.trash.width and row.duplicate.x==row.trash.x)
assert(row.tools.y==row.manual.y and row.manual.y==row.trash.y)
R.ShowTools(row.route).performance.scripts.OnClick()
assert(manager.shown and R.performance.shown and R.performance:GetFrameLevel()>manager:GetFrameLevel()+4,
  'Performance must cover the manager, list, rows, actions and buttons')
local perf=R.performance
local tools=R.ShowTools(row.route)
local highest=tools:GetFrameLevel()
for i=1,3 do
  assert(tools:GetFrameLevel()>perf:GetFrameLevel()+6 and perf:GetFrameLevel()>manager:GetFrameLevel()+4)
  perf:Hide()
  R.ShowPerformance(row.route)
  assert(perf:GetFrameLevel()==highest and perf:GetFrameLevel()>tools:GetFrameLevel()+6)
  tools.scripts.OnDragStart(tools)
  assert(tools:GetFrameLevel()==highest,'Dragging an older dialog must raise it without growing the stack')
end
local function escape()
  for _, name in ipairs(UISpecialFrames) do
    local frame = _G[name]
    if frame and frame:IsShown() then frame:Hide() end
  end
end
escape()
assert(not tools.shown and perf.shown and manager.shown,'Escape must dismiss only the raised dialog')
escape()
assert(not perf.shown and manager.shown)
manager.discoveries.scripts.OnClick()
escape()
assert(not R.discoveries.shown and manager.shown,'Escape from discoveries returns to Routes')
manager.create.scripts.OnClick()
escape()
assert(not R.builder.shown and manager.shown,'Escape cancels the builder and returns to Routes')
manager.search:SetText('sample'); escape()
assert(not manager.shown and manager.search:GetText()=='','Escape runs normal route cleanup')
R.Open()
local blocked = R.ShowReview({{route=row.route, revision=row.route.revision,
  error="No clear path. Erase part of the blocked area.", zoneMask={}}})
assert(blocked.preview.shown and blocked.preview.text=="Edit zone blocks" and not blocked.apply.shown,
  "Keep an action visible when no safe detour can be previewed")
blocked.preview.scripts.OnClick()
assert(not blocked:IsShown() and R.BlockEditorOpen(), "Open the zone editor from a blocked-route review")
R.CloseBlocks()
