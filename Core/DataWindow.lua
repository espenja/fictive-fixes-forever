-- Reuse the Harvest dialog controls even when the tracker is disabled.
local _, ns = ...
local Data, Work, H = ns.Database, ns.Work, ns.Harvest
local UI, S = H.UI, H.Storage
local window
local rowsPerPage, limit = 11, 32 * 1024 * 1024

local function Message(w, text)
  w.status:SetText((tostring(text):gsub("|", "||")))
end

local function Clear(w)
  Work:CancelAll(w)
  w.plan, w.pages, w.parts, w.size, w.repair = nil, nil, nil, 0, nil
  w.apply:Hide()
  w.box:ClearFocus()
  w.box:SetText("")
  w.box:Hide()
  w.append:Hide()
  w.preview:Hide()
  w.previous:Hide()
  w.nextPage:Hide()
  w.page:SetText("")
  w.description:SetText("")
end

local function Page(w, index)
  if not w.pages or not w.pages[index] then return end
  w.index = index
  w.previous:SetShown(index > 1)
  w.nextPage:SetShown(index < #w.pages)
  w.page:SetText(index .. " / " .. #w.pages)
  if w.box:IsShown() then
    w.box:SetText(w.pages[index])
    w.box:SetFocus()
    w.box:HighlightText()
  else
    w.description:SetText(w.pages[index])
  end
end

local function Run(w, message, task, complete)
  Clear(w)
  Message(w, message .. " Pauses in combat. Close to cancel.")
  Work:Run(w, "data", task, complete, function(err) Message(w, err) end)
end

local function Report(w, validate)
  Run(w, validate and "Checking saved records." or "Estimating saved sizes.", validate and Data.Validate or Data.Report, function(lines)
    w.pages = {}
    for first = 1, #lines, rowsPerPage do
      w.pages[#w.pages + 1] = table.concat(lines, "\n", first, math.min(first + rowsPerPage - 1, #lines))
    end
    Page(w, 1)
    Message(w, validate and "Validation finished. Rebuilding indexes does not repair unreadable original data."
      or "Use Retention for Harvest settings. Back up SavedVariables with WoW closed before repairs or imports.")
  end)
end

local function Export(w, kind)
  Run(w, "Preparing export.", function(check)
    local text = Data.Export(kind, check)
    local pages = {}
    for line in text:gmatch("[^\r\n]+") do pages[#pages + 1] = line; check() end
    return pages
  end, function(pages)
    w.pages = pages
    w.description:SetText("Press Ctrl+C to copy the selected chunk. Save every chunk in order, one per line.\nUse Next for the following chunk. Keep personal backups private.")
    w.box:Show()
    Page(w, 1)
    Message(w, "Export: " .. kind .. ". This is not a backup of the entire SavedVariables file.")
  end)
end

local function Append(w)
  local text = w.box:GetText():match("^%s*(.-)%s*$")
  if text == "" then return true end
  if #text > 8192 or text:sub(-1) ~= "." then Message(w, "Paste one complete chunk at a time."); return false end
  if w.size + #text > limit then Message(w, "Import is too large."); return false end
  w.parts[#w.parts+1], w.size = text, w.size + #text
  w.box:SetText("")
  w.box:SetFocus()
  Message(w, #w.parts .. " chunks added. Paste the next chunk or click Preview.")
  return true
end

local function Import(w)
  Clear(w)
  w.parts = {}
  w.box:Show()
  w.box:SetFocus()
  w.append:Show()
  w.preview:Show()
  w.description:SetText("Paste one chunk at a time. Click Add chunk after each paste, in order.\nPreview checks for missing chunks and conflicts before you can apply changes.\nChoose Import again to start over.")
  Message(w, "Only import a trusted export. No data changes until you confirm.")
end

local function Preview(w)
  if not Append(w) or w.size == 0 then return end
  local parts = w.parts
  Run(w, "Checking transfer.", function(check) return Data.Preview(table.concat(parts, "\n"), check) end, function(plan)
    w.plan = plan
    w.description:SetText((plan.harvest or plan).summary)
    w.apply:SetText("Apply import")
    w.apply:Show()
    Message(w, "Review the changes. Close to discard this preview.")
  end)
end

local function Repair(w)
  Clear(w)
  w.repair = true
  w.apply:SetText("Rebuild now")
  w.apply:Show()
  w.description:SetText("Rebuild derived Harvest indexes from the original sessions.\nKeep original pickups, routes and observations. This cannot recreate missing records.\nWait for the job to finish before changing data or reloading.")
  Message(w, "Back up SavedVariables first. Close to cancel.")
end

local function Apply(w)
  if InCombatLockdown() then Message(w, "Wait until combat ends."); return end
  if w.repair then
    Clear(w)
    Message(w, "Rebuilding indexes in the background.")
    S.RebuildIndexes(function(ok, why)
      local text = ok and "Harvest indexes rebuilt." or why
      if w:IsShown() and not w.pages and not w.parts and not w.plan then Message(w, text) else ns.Addon:Print(text) end
    end)
  elseif w.plan then
    local ok, message = Data.Apply(w.plan)
    Clear(w)
    Message(w, message or (ok and "Import complete." or "Import cancelled. Preview again."))
  end
end

local function Create()
  local w = UI.Dialog(780, 428)
  w.title = H.Label(w, "GameFontNormalLarge", "TOPLEFT", 16, -14, "Saved data")
  UI.Window(w)
  local function Button(text, x, y, width, action, style)
    return UI.Button(w, text, x - 780 + width, width, function() action(w) end, y, style)
  end
  Button("Close", 686, -10, 78, function() w:Hide() end)
  Button("Overview", 16, -46, 109, Report)
  Button("Validate", 132, -46, 109, function() Report(w, true) end)
  Button("Rebuild indexes", 248, -46, 133, Repair)
  Button("Retention", 388, -46, 101, function()
    w:Hide()
    Settings.OpenToCategory(H.module.settingsCategoryID)
  end)
  Button("Import", 659, -46, 105, Import)
  Button("Export Harvest", 16, -76, 140, function() Export(w, "harvest") end)
  Button("Export lists", 163, -76, 126, function() Export(w, "lists") end)
  Button("Export settings", 296, -76, 142, function() Export(w, "settings") end)
  Button("Share one route", 445, -76, 140, function()
    if not S.Ready() then Message(w, "Enable Harvest to share routes."); return end
    w:Hide()
    H.Routes.Open()
  end)
  UI.Section(w, -109, 212)
  local function Label(y, height)
    local label = H.Label(w, "GameFontHighlight", "TOPLEFT", 20, y)
    label:SetSize(740, height)
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    return label
  end
  w.description = Label(-118, 195)
  w.status = Label(-369, 52)
  w.box = UI.Input(w, 20, -255, 740, 30)
  w.box:SetMaxLetters(8193)
  w.page = H.Label(w, "GameFontHighlight", "TOPLEFT", 144, -338)
  w.previous = Button("Previous", 16, -330, 108, function() Page(w, w.index - 1) end)
  w.nextPage = Button("Next", 246, -330, 108, function() Page(w, w.index + 1) end)
  w.append = Button("Add chunk", 16, -330, 126, Append)
  w.preview = Button("Preview", 149, -330, 126, Preview)
  w.apply = Button("Apply import", 624, -330, 140, Apply, "primary")
  w:SetScript("OnHide", Clear)
  return w
end

function Data.Open()
  if ns.databaseProblem then ns.Addon:Print(ns.databaseProblem .. " Back up SavedVariables before recovery."); return end
  if not window then window = Create() end
  window:Show()
  Report(window)
  return window
end

ns.Addon:RegisterChatCommand("fffdata", Data.Open)
