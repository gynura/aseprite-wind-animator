local FRAMES = 16
local TAU = 2 * math.pi

local function transparency(image)
  if image.colorMode == ColorMode.INDEXED then
    local mask = image.spec.transparentColor
    return mask, function(pixel) return pixel == mask end
  end
  local alpha = image.colorMode == ColorMode.GRAY
    and app.pixelColor.grayaA or app.pixelColor.rgbaA
  return 0, function(pixel) return alpha(pixel) == 0 end
end

local function selectedRows(cel, selection, isTransparent)
  local source, position = cel.image, cel.position
  local box = selection.bounds
  local left = math.max(0, box.x - position.x)
  local top = math.max(0, box.y - position.y)
  local right = math.min(source.width, box.x + box.width - position.x)
  local bottom = math.min(source.height, box.y + box.height - position.y)
  local rows = {}
  for y = top, bottom - 1 do
    local pixels = {}
    for x = left, right - 1 do
      if selection:contains(x + position.x, y + position.y) then
        local pixel = source:getPixel(x, y)
        if not isTransparent(pixel) then pixels[x] = pixel end
      end
    end
    if next(pixels) then rows[#rows + 1] = { y = y, pixels = pixels } end
  end
  return rows
end

local function makeBase(source, rows, strength, clear)
  local base = Image(source, Rectangle(-strength, 0,
    source.width + 2 * strength, source.height))
  for _, row in ipairs(rows) do
    for x in pairs(row.pixels) do
      base:drawPixel(x + strength, row.y, clear)
    end
  end
  return base
end

local function sway(base, rows, phase, strength, isTransparent)
  local image = Image(base)
  local top, bottom = rows[1].y, rows[#rows].y
  for _, row in ipairs(rows) do
    local depth = top == bottom and 1 or (row.y - top) / (bottom - top)
    -- The root stays still while the wave arrives later at the tips.
    local weight = depth * depth * (3 - 2 * depth)
    local wave = math.sin(phase - 1.25 * depth)
    local shift = math.floor(strength * weight * wave + 0.5)
    for x, pixel in pairs(row.pixels) do
      local destination = x + strength + shift
      if isTransparent(base:getPixel(destination, row.y)) then
        image:drawPixel(destination, row.y, pixel)
      end
    end
  end
  return image
end

local function animate(sprite, cel, rows, speed, strength, clear, isTransparent)
  local layer, sourceFrame = cel.layer, cel.frameNumber
  local source = cel.image
  local position = Point(cel.position.x - strength, cel.position.y)
  local opacity, zIndex = cel.opacity, cel.zIndex
  local color, data = cel.color, cel.data
  local base = makeBase(source, rows, strength, clear)
  app.transaction("Wind Animator", function()
    for i = 0, FRAMES - 1 do
      local previousFrame = sourceFrame + i
      sprite:newFrame(previousFrame)
      local frame = sprite.frames[previousFrame + 1]
      frame.duration = 1 / speed
      local image = sway(base, rows, TAU * i / FRAMES, strength, isTransparent)

      -- Replace the copied cel so a continuous layer cannot change the source.
      local copy = sprite:newCel(layer, frame, image, position)
      copy.opacity, copy.zIndex = opacity, zIndex
      copy.color, copy.data = color, data
    end
    sprite:newTag(sourceFrame + 1, sourceFrame + FRAMES).name = "Wind"
  end)
  app.frame = sprite.frames[sourceFrame + 1]
  app.refresh()
end

local function windAnimator()
  local sprite, layer, cel = app.sprite, app.layer, app.cel
  if not sprite or not layer or not cel or not layer.isEditable or
      not layer.isImage or layer.isBackground or layer.isReference or layer.isTilemap then
    app.alert("Select a cel on an editable, transparent image layer.")
    return
  end
  local selection = sprite.selection
  if selection.isEmpty then
    app.alert("Use the Lasso to select the pixels you want to sway.")
    return
  end
  local clear, isTransparent = transparency(cel.image)
  local rows = selectedRows(cel, selection, isTransparent)
  if #rows == 0 then
    app.alert("The selection contains no visible pixels on this cel.")
    return
  end

  local dialog = Dialog{ title = "Wind Animator" }
  local options
  dialog:slider{ id = "speed", label = "Speed (fps)", min = 4, max = 24, value = 12 }
  dialog:slider{ id = "strength", label = "Strength (px)", min = 1, max = 32, value = 6 }
  dialog:button{ text = "Generate", focus = true, onclick = function()
    options = dialog.data
    dialog:close()
  end }
  dialog:button{ id = "cancel", text = "Cancel" }
  dialog:show{ wait = true }
  if options then
    animate(sprite, cel, rows, options.speed, options.strength, clear, isTransparent)
  end
end

function init(plugin)
  if not app.isUIAvailable then return end
  if app.apiVersion < 35 then
    app.alert("Wind Animator requires Aseprite 1.3.15 or later.")
    return
  end
  plugin:newCommand{
    id = "AsepriteWindAnimator",
    title = "Wind Animator...",
    group = "edit_transform",
    onclick = windAnimator,
    onenabled = function() return app.cel ~= nil end,
  }
end
