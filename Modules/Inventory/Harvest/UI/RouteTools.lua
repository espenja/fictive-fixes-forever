-- Review changes against saved geometry before committing any route updates.
local _, addonTable = ...
local H = addonTable.Harvest
local R, UI = H.Routes, H.UI
local tools, offer, exclusions

local function Text(frame, y, width, font)
  local text = H.Label(frame, font or "GameFontHighlight", "TOPLEFT", 18, y)
  text:SetWidth(width)
  text:SetJustifyH("LEFT")
  text:SetWordWrap(false)
  return text
end

local function Window(title, width, height)
  local frame = UI.Dialog(width, height)
  frame.title = Text(frame, -15, width - 108, "GameFontNormalLarge")
  frame.title:SetText(title)
  UI.Window(frame)
  frame.close = UI.Button(frame, "Close", -12, 68, function() frame:Hide() end, -10)
  return frame
end

local function Metrics(route)
  local yards, coverage, seconds = R.Metrics(route)
  if not yards then return "Zone size unavailable" end
  return ("%.2f km  ·  %s travel"):format(yards * 0.0009144, H.Clock(seconds))
    .. (coverage and ("  ·  %.1f%% coverage"):format(coverage) or "")
end

local function Describe(route)
  local sites = H.Storage.Count(route, route.recorded and "trailSites" or "spawns")
  return ("%d locations  ·  %d points  ·  "):format(sites, #route.points) .. Metrics(route)
end

local function ShowProposal(delta)
  local frame = R.review
  local list = frame.proposals
  frame.index = (frame.index - 1 + delta) % #list + 1
  local item = list[frame.index]
  frame.name:SetText(("%d / %d   ·   %s   ·   %s"):format(frame.index, #list, R.ProfessionName(item.route.profession), item.route.name))
  frame.before:SetText("Saved:  " .. Describe(item.route))
  frame.after:SetText(item.draft and "Proposed:  " .. Describe(item.draft) or "Skipped: " .. item.error)
  frame.preview:SetText(item.zoneMask and not item.draft and "Edit zone blocks" or "Preview")
  frame.preview:SetShown(item.draft ~= nil or item.zoneMask ~= nil)
  if item.zoneMask then
    frame.apply:SetShown(item.draft ~= nil)
    frame.note:SetText(item.draft and "Blocked routes stay hidden until you apply a clear detour."
      or "No safe detour exists yet. Edit zone blocks, then recalculate.")
  end
  frame.next:SetShown(#list > 1)
  frame.previous:SetShown(#list > 1)
end

function R.ReviewUpdate(route, origin)
  local entry
  if route.needsDetour then
    entry = R.BlockReview(route)
  else
    local draft, err = R.UpdateDraft(route)
    if not draft then return nil, err end
    entry = R.ReviewEntry(route, R.Master(route), draft)
  end
  if not entry then return nil, "No changes to review." end
  if origin then origin:Hide() end
  return R.ShowReview({entry}, origin and route)
end

function R.ShowReview(list, returnRoute)
  local review = R.review
  if not review then
    review = Window("Review updates", 620, 238)
    R.review = review
    local frame = review
    frame.name = Text(frame, -55, 580, "GameFontNormal")
    frame.before = Text(frame, -85, 580)
    frame.after = Text(frame, -113, 580)
    frame.note = Text(frame, -154, 580, "GameFontHighlightSmall")
    frame.previous = UI.Button(frame, "Previous", -508, 98, function() ShowProposal(-1) end, -193)
    frame.next = UI.Button(frame, "Next", -410, 88, function() ShowProposal(1) end, -193)
    frame.preview = UI.Button(frame, "Preview", -274, 115, function()
      local item = frame.proposals[frame.index]
      if item.zoneMask and not item.draft then
        frame:Hide()
        R.EditBlocks(item.route.map, nil, false, function() end)
      elseif item.draft then
        R.Preview(item.draft, false, nil, true)
      end
    end, -193)
    frame.apply = UI.Button(frame, "Apply all proposed updates", -16, 244, function()
      local entry = frame.proposals[frame.index]
      if entry.zoneMask then
        local ok, err = R.ApplyDetour(entry)
        if not ok then frame.note:SetText(err); return end
        table.remove(frame.proposals, frame.index)
        if #frame.proposals == 0 then frame:Hide() else ShowProposal(0) end
        return
      end
      local n, skipped = R.ApplyProposals(frame.proposals)
      frame:Hide()
      addonTable.Addon:Print(("Routes updated: %d. Skipped: %d."):format(n, skipped))
    end, -193, "primary")
    frame:SetScript("OnHide", function()
      local route = frame.returnRoute
      frame.proposals, frame.returnRoute = nil, nil
      if route and not route.trashed then R.Preview(route) end
    end)
  end
  local valid = 0
  for _, entry in ipairs(list) do if entry.draft then valid = valid + 1 end end
  if review:IsShown() then review:Hide() end
  review.title:SetText(list[1].zoneMask and "Review routes crossing zone blocks" or "Review updates")
  review.apply:SetText(list[1].zoneMask and "Recalculate this route" or "Apply all proposed updates")
  review.proposals, review.index, review.returnRoute = list, 1, returnRoute
  review.apply:SetShown(valid > 0)
  review.note:SetText(("%d ready. Manual waypoints stay in place during updates. Skipped routes stay unchanged."):format(valid))
  ShowProposal(0)
  review:Show()
  return review
end

function R.OfferUpdates(routes, new, revisited)
  if not offer then
    offer = Window("Route improvements available", 486, 164)
    offer.info = Text(offer, -52, 450)
    offer.info:SetWordWrap(true)
    offer.info:SetHeight(60)
    offer.review = UI.Button(offer, "Review changes", -248, 218, function()
      local plans, seen = {}, {}
      for _, route in ipairs(offer.routes) do
        local master = R.Master(route)
        if not seen[master] and not master.trashed then
          seen[master] = true
          for _, item in ipairs(R.ReviewPlans(master, true, true)) do plans[#plans + 1] = item end
        end
      end
      offer:Hide()
      if #plans > 0 then R.ShowReview(plans) end
    end, -119, "primary")
    offer.later = UI.Button(offer, "Later", -18, 210, function() offer:Hide() end, -119)
    offer:SetScript("OnHide", function() offer.routes = nil end)
  end
  offer.routes = routes
  offer.info:SetText(("%d new locations  ·  %d revisits  ·  %d affected routes\nReview paths based on the latest zone nodes before saving."):format(new, revisited, #routes))
  offer:Show()
  return offer
end

local reasons = {"Inaccessible", "Cave", "Underwater", "Dangerous", "Wrong side of cliff", "Long detour", "Incorrect location"}
local scopes = {"Route", "Family", "Zone"}
local function ShowExclusion()
  local frame = exclusions
  local scope = scopes[frame.scope]
  local list = R.ExclusionList(frame.route, scope) or {}
  local p = frame.point or list[frame.index]
  frame.scopeButton:SetText("Scope: " .. scope)
  frame.reasonButton:SetShown(frame.point ~= nil)
  frame.reasonButton:SetText(reasons[frame.reason])
  frame.apply:SetShown(p ~= nil)
  frame.apply:SetText(frame.point and "Exclude location" or "Remove exclusion")
  frame.next:SetShown(not frame.point and #list > 1)
  frame.detail:SetText(p and ("%s  ·  %.1f, %.1f"):format(R.ZoneName(p.map), 100*p.x, 100*p.y)
    .. (frame.point and "" or ("  ·  %s (%d/%d)"):format(p.reason, frame.index, #list))
    or "No exclusions at this scope. Right-click a saved resource site in View.")
  frame.note:SetText("Applies within 15 yards when you rebuild. Current waypoints stay in place.")
end

function R.EditExclusion(route, point)
  if not exclusions then
    exclusions = Window("Location exclusions", 530, 202)
    local frame = exclusions
    frame.detail = Text(frame, -51, 494)
    frame.note = Text(frame, -125, 494, "GameFontHighlightSmall")
    frame.scopeButton = UI.Button(frame, "", -282, 230, function()
      frame.scope, frame.index = frame.scope % #scopes + 1, 1
      ShowExclusion()
    end, -82)
    frame.reasonButton = UI.Button(frame, "", -18, 250, function()
      frame.reason = frame.reason % #reasons + 1
      ShowExclusion()
    end, -82)
    frame.next = UI.Button(frame, "Next location", -18, 250, function()
      frame.index = frame.index % #R.ExclusionList(frame.route, scopes[frame.scope]) + 1
      ShowExclusion()
    end, -82)
    frame.apply = UI.Button(frame, "", -18, 208, function()
      local scope = scopes[frame.scope]
      local p = frame.point or R.ExclusionList(frame.route, scope)[frame.index]
      local ok, err = R.Exclude(frame.route, scope, p, frame.point and reasons[frame.reason])
      if not ok then frame.note:SetText(err); return end
      frame:Hide()
    end, -158, "primary")
  end
  exclusions.route, exclusions.point = route, point
  exclusions.scope, exclusions.index, exclusions.reason = 1, 1, 1
  ShowExclusion()
  exclusions:Show()
  return exclusions
end

local function Button(frame, text, x, y, action)
  return UI.Button(frame, text, x, 184, function()
    local route = frame.route
    frame:Hide()
    action(route)
  end, y)
end

local function CreateTools()
  local w = Window("Route details", 620, 432)
  w.source = Text(w, -54, 580)
  w.herbs = Text(w, -83, 580)
  w.herbs:SetHeight(48)
  w.herbs:SetWordWrap(true)
  w.settings = Text(w, -139, 580)
  w.geometry = Text(w, -167, 580, "GameFontNormal")
  w.discovery = Text(w, -195, 580, "GameFontHighlightSmall")
  w.note = Text(w, -227, 580, "GameFontHighlightSmall")
  w.note:SetWordWrap(true)
  w.note:SetHeight(32)
  UI.Section(w, -263, 148)
  w.link = Button(w, "Create linked copy", -418, -276, function(route)
    if route.needsDetour then R.ShowReview({R.BlockReview(route)}); return end
    local child = R.LinkedCopy(route)
    R.ShowTools(child)
  end)
  w.update = Button(w, "Review rebuild", -218, -276, function(route) R.ShowReview(R.ReviewPlans(route)) end)
  w.family = Button(w, "Review linked updates", -18, -276, function(route) R.ShowReview(R.ReviewPlans(route, true)) end)
  w.versions = Button(w, "Version history", -418, -319, R.ShowRevisions)
  w.exclusions = Button(w, "Exclusions", -218, -319, function(route) R.EditExclusion(route) end)
  w.performance = Button(w, "Performance", -18, -319, R.ShowPerformance)
  w.share = Button(w, "Export", -418, -362, R.Share)
  w.view = Button(w, "Preview", -218, -362, function(route) R.Preview(route) end)
  w.expand = Button(w, "Review whole family", -18, -362, function(route)
    R.ShowReview(R.ReviewPlans(route, true, true))
  end)
  return w
end

local function RuleText(rule)
  if not rule then return "" end
  local text = {}
  if rule.minUnit then text[#text+1] = "unit ≥ " .. H.Money(rule.minUnit) end
  if rule.minNode then text[#text+1] = "node ≥ " .. H.Money(rule.minNode) end
  if rule.top then text[#text+1] = "top " .. rule.top end
  if rule.plan then text[#text+1] = "Alchemy plan" end
  if rule.low then text[#text+1] = "stock < " .. rule.low end
  return table.concat(text, ", ")
end

function R.ShowTools(route)
  if not tools then tools = CreateTools() end
  local w, master = tools, R.Master(route)
  local linked = 0
  for _, child in ipairs(R.items) do
    if child.parentID == master.id and not child.trashed then linked = linked + 1 end
  end
  local herbs, err = R.ResolveRule(route.map, route.herbs, route.rule, route)
  local names, seen, first, last, quantity = {}, {}, nil, nil, 0
  local function Include(e, point, log)
    if (herbs and not herbs[e.id]) or R.IsExcluded(route, point) then return end
    if not seen[e.id] then names[#names+1], seen[e.id] = e.name or tostring(e.id), true end
    if not log.imported then
      local at = e.at or log.start
      first, last = math.min(first or at, at), math.max(last or at, at)
      quantity = quantity + e.count
    end
  end
  if not err then local _, problem = R.EachHerb(route.map, Include, R.Profession(route)); err = problem end
  table.sort(names)
  w.route = route
  w.title:SetText(route.name .. "  ·  v" .. (route.revision or 1))
  w.source:SetText((route.parentID and "Master: " .. master.name or R.ZoneName(route.map))
    .. (route.recorded and "  ·  Recorded trail" or "  ·  Zone nodes") .. ("  ·  %d linked copies"):format(linked))
  w.herbs:SetText(R.ProfessionName(route.profession) .. "  ·  " .. (err or ("Observed yields: "
    .. (#names > 0 and table.concat(names, ", ") or "No matching discoveries"))))
  w.settings:SetText(("Minimum visits: %d  ·  Path: %s"):format(route.minVisits or 1, route.mode or "Recorded")
    .. (route.mode and route.mode ~= "Exact" and ("  ·  Detection: %d yd"):format(route.radius or 0) or "")
    .. (route.adaptive and "  ·  Skip low-yield nodes" or ""))
  w.geometry:SetText(Describe(route))
  w.discovery:SetText((first and (quantity .. " gathered  ·  " .. date("%d %b %Y", first) .. " – " .. date("%d %b %Y", last)) or "No source dates")
    .. (route.updated and date("  ·  Saved %d %b %Y %H:%M", route.updated) or ""))
  w.note:SetText((route.pendingUpdate and "Update available. " or "") .. RuleText(route.rule)
    .. (route.recorded and " Rebuilding converts a recorded trail to a loop." or " Travel assumes 14 yd/s without stops."))
  w.family:SetShown(linked > 0)
  w.expand:SetShown(not route.parentID and linked > 0)
  w:Show()
  return w
end

function R.DismissOffer()
  if offer then offer:Hide() end
end

function R.CloseTools()
  R.CloseShare()
  R.CloseRevisions()
  if tools then tools:Hide() end
  if R.review then R.review.returnRoute = nil; R.review:Hide() end
  if offer then offer:Hide() end
  if exclusions then exclusions:Hide() end
end
