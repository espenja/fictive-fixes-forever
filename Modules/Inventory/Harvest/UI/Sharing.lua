-- Preview an anonymous route before saving it on this character.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local UI = H.UI
local dialog

local function ClearPreview(frame)
  if frame.preview and frame.preview.route == frame.draft then frame.preview:Hide() end
  frame.preview, frame.draft, frame.rows, frame.merge = nil, nil, nil, false
  frame.sites:Hide()
  frame.save:Hide()
  frame.status:SetText("")
end

local function SelectText(frame)
  frame.box:SetFocus()
  frame.box:HighlightText()
end

local function Summary(route, count)
  return H.modeNames[route.profession or "herbs"] .. "  ·  " .. count .. " site reports  ·  "
end

local function Mode(frame, exporting)
  ClearPreview(frame)
  frame.exporting = exporting
  frame.switch:SetShown(frame.route ~= nil)
  frame.switch:SetText(exporting and "Import" or "Export")
  frame.select:SetShown(exporting)
  frame.check:SetShown(not exporting)
  frame.title:SetText(exporting and "Export route" or "Import route")
  if exporting then
    frame.help:SetText("Press Ctrl+C to copy. Share the text or paste it on another character.")
    frame.note:SetText("Shares the map, path, planning mode, range and resources. No names, history or amounts.")
    local text, count = R.ExportRoute(frame.route)
    frame.box:SetText(text or "")
    frame.select:SetShown(text ~= nil)
    frame.status:SetText(text and (Summary(frame.route, count) .. #frame.route.points .. " points") or count)
    if text then SelectText(frame) end
  else
    frame.help:SetText("Paste the full export with Ctrl+V. Preview the map, then close the preview to save.")
    frame.note:SetText("Merging adds new resource locations, not visits or quantities. It keeps your own discoveries.")
    frame.box:SetText("")
    frame.box:SetFocus()
  end
end

local function UpdateSave(frame)
  local duplicate = R.FindSharedRoute(frame.draft)
  local info = Summary(frame.draft, #frame.rows)
  if duplicate then
    info = info .. (duplicate.trashed and "Same path in Trash. Restore it instead." or "This path is already saved.")
  else
    info = info .. "This route will be saved inactive."
  end
  frame.status:SetText(info)
  frame.sites:SetShown(#frame.rows > 0)
  frame.sites:SetText(frame.merge and "Merge sites: Yes" or "Merge sites: No")
  frame.save:SetText(duplicate and "Merge only" or "Save route")
  frame.save:SetShown(not duplicate or frame.merge)
end

local function Check(frame)
  ClearPreview(frame)
  frame.box:ClearFocus()
  local draft, rows = R.DecodeRoute(frame.box:GetText())
  if not draft then frame.status:SetText(rows); return end
  frame.draft, frame.rows = draft, rows
  frame.preview = R.Preview(draft, false, nil, true)
  UpdateSave(frame)
end

local function Save(frame)
  local _, message = R.ImportRoute(frame.draft, frame.rows, frame.merge)
  ClearPreview(frame)
  frame.status:SetText(message)
end

local function Create()
  local frame = UI.Dialog(560, 214)
  frame.title = H.Label(frame, "GameFontNormalLarge", "TOPLEFT", 18, -16)
  UI.Window(frame)
  frame.help = H.Label(frame, "GameFontHighlight", "TOPLEFT", 18, -48)
  frame.note = H.Label(frame, "GameFontHighlightSmall", "TOPLEFT", 18, -111)
  frame.status = H.Label(frame, "GameFontNormal", "TOPLEFT", 18, -136)
  for _, label in ipairs({frame.help, frame.note, frame.status}) do
    label:SetWidth(524)
    label:SetJustifyH("LEFT")
  end
  frame.box = UI.Input(frame, 18, -73, 524, 28)
  frame.box:SetMaxLetters(R.shareLimit + 1)
  frame.box:SetScript("OnTextChanged", function(_, user)
    if user then
      ClearPreview(frame)
      if frame.exporting then frame.status:SetText("Text changed. Reopen Export to copy the original.") end
    end
  end)
  frame.switch = UI.Button(frame, "Import", -96, 80, function() Mode(frame, not frame.exporting) end, -11)
  UI.Button(frame, "Close", -18, 70, function() frame:Hide() end, -11)
  frame.select = UI.Button(frame, "Select all", -18, 112, function() SelectText(frame) end, -172, "primary")
  frame.check = UI.Button(frame, "Preview map", -408, 134, function() Check(frame) end, -172, "primary")
  frame.sites = UI.Button(frame, "", -234, 162, function()
    frame.merge = not frame.merge
    UpdateSave(frame)
  end, -172)
  frame.save = UI.Button(frame, "", -18, 126, function() Save(frame) end, -172, "primary")
  frame:SetScript("OnHide", function()
    ClearPreview(frame)
    frame.box:ClearFocus()
    frame.box:SetText("")
    frame.route = nil
  end)
  return frame
end

function R.CloseShare()
  if dialog then dialog:Hide() end
end

function R.Share(route)
  if not dialog then dialog = Create() end
  dialog.route = route
  dialog:Show()
  Mode(dialog, route ~= nil)
  return dialog
end
