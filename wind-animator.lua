local FRAMES = 16
local TAU = 2 * math.pi
local PREVIEW_WIDTH, PREVIEW_HEIGHT = 320, 192
local MAX_ZOOM = 32
local DEFAULT_SPEED, MAX_STRENGTH = 12, 32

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
  local left, top, right, bottom = 0, 0, source.width, source.height
  if selection then
    local box = selection.bounds
    left = math.max(left, box.x - position.x)
    top = math.max(top, box.y - position.y)
    right = math.min(right, box.x + box.width - position.x)
    bottom = math.min(bottom, box.y + box.height - position.y)
  end
  local rows = {}
  for y = top, bottom - 1 do
    local pixels = {}
    for x = left, right - 1 do
      if not selection or selection:contains(x + position.x, y + position.y) then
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

local function fitPreviewFrame(image, scale, centerX, centerY, canvasWidth, canvasHeight)
  local originX = centerX - image.width * scale / 2
  local originY = centerY - image.height * scale / 2
  -- Crop before resizing so a zoomed-in frame stays close to the canvas size.
  local left = math.max(0, math.floor(-originX / scale))
  local top = math.max(0, math.floor(-originY / scale))
  local right = math.min(image.width, math.ceil((canvasWidth - originX) / scale))
  local bottom = math.min(image.height, math.ceil((canvasHeight - originY) / scale))
  local x = math.floor(originX + left * scale)
  local y = math.floor(originY + top * scale)
  local width = math.max(1, math.floor(originX + right * scale) - x)
  local height = math.max(1, math.floor(originY + bottom * scale) - y)
  if left ~= 0 or top ~= 0 or right ~= image.width or bottom ~= image.height then
    image = Image(image, Rectangle(left, top, right - left, bottom - top))
  end
  image:resize(width, height)
  return { image = image, x = x, y = y }
end

local function previewPainter(cel, rows, clear, isTransparent)
  local source = cel.image
  local opacity = math.floor(cel.opacity * cel.layer.opacity / 255)
  local width, height = 0, 0
  local fitScale, scale, centerX, centerY
  local fitted = true
  local dark = Color{ r = 66, g = 69, b = 76 }
  local light = Color{ r = 85, g = 89, b = 97 }
  local frames, base, currentStrength = {}, nil, nil

  local function reset()
    centerX, centerY = width / 2, height / 2
    scale, frames, fitted = fitScale, {}, true
  end

  local function keepInView()
    local halfWidth, halfHeight = source.width * scale / 2, source.height * scale / 2
    local marginX, marginY = math.min(12, width / 2), math.min(12, height / 2)
    centerX = math.max(marginX - halfWidth, math.min(width - marginX + halfWidth, centerX))
    centerY = math.max(marginY - halfHeight, math.min(height - marginY + halfHeight, centerY))
  end

  local function resize(nextWidth, nextHeight)
    local dx, dy = (nextWidth - width) / 2, (nextHeight - height) / 2
    width, height = nextWidth, nextHeight
    fitScale = math.min(math.max(1, width - 16) / (source.width + 2 * MAX_STRENGTH),
      math.max(1, height - 16) / source.height, MAX_ZOOM)
    if fitScale > 1 then fitScale = math.floor(fitScale) end
    if fitted then
      reset()
    else
      centerX, centerY = centerX + dx, centerY + dy
      scale = math.max(scale, fitScale / 4)
      keepInView()
      frames = {}
    end
  end

  local function paint(gc, frameIndex, strength)
    if gc.width < 1 or gc.height < 1 then return end
    if gc.width ~= width or gc.height ~= height then resize(gc.width, gc.height) end
    if strength ~= currentStrength then
      currentStrength = strength
      base = makeBase(source, rows, strength, clear)
      frames = {}
    end
    local frame = frames[frameIndex]
    if not frame then
      local image = sway(base, rows, TAU * frameIndex / FRAMES, strength, isTransparent)
      frame = fitPreviewFrame(image, scale, centerX, centerY, width, height)
      frames[frameIndex] = frame
    end

    gc.color = dark
    gc:fillRect(Rectangle(0, 0, width, height))
    gc.color = light
    for y = 0, height - 1, 12 do
      for x = (y / 12 % 2) * 12, width - 1, 24 do
        gc:fillRect(Rectangle(x, y, 12, 12))
      end
    end
    gc.opacity = opacity
    gc:drawImage(frame.image, frame.x, frame.y)
    gc.opacity = 255
  end

  local function zoom(event)
    if not scale or event.deltaY == 0 then return false end
    local nextScale = math.max(fitScale / 4,
      math.min(MAX_ZOOM, scale * (event.deltaY < 0 and 1.25 or 0.8)))
    if nextScale == scale then return false end
    local ratio = nextScale / scale
    centerX = event.x + (centerX - event.x) * ratio
    centerY = event.y + (centerY - event.y) * ratio
    scale, frames, fitted = nextScale, {}, false
    keepInView()
    return true
  end

  return paint, zoom, reset
end

local function findLoop(sprite, frameNumber)
  local following
  for _, tag in ipairs(sprite.tags) do
    if tag.name == "Wind" and tag.frames == FRAMES then
      local first = tag.fromFrame.frameNumber
      if first <= frameNumber and frameNumber <= tag.toFrame.frameNumber then return first end
      if first == frameNumber + 1 then following = first end
    end
  end
  return following
end

local function animate(sprite, cel, rows, speed, strength, clear, isTransparent, loopStart)
  local layer = cel.layer
  local first = loopStart or cel.frameNumber + 1
  local last = first + FRAMES - 1
  local source = cel.image
  local position = Point(cel.position.x - strength, cel.position.y)
  local opacity, zIndex = cel.opacity, cel.zIndex
  local color, data = cel.color, cel.data
  local base = makeBase(source, rows, strength, clear)
  app.transaction("Wind Animator", function()
    if not loopStart then
      for number = first, last do sprite:newFrame(number - 1) end
    end
    local frames = sprite.frames
    for i = 0, FRAMES - 1 do
      local frame = frames[first + i]
      if not loopStart then frame.duration = 1 / speed end
      local image = sway(base, rows, TAU * i / FRAMES, strength, isTransparent)

      -- Replace this cel without modifying any linked cels.
      local copy = sprite:newCel(layer, frame, image, position)
      copy.opacity, copy.zIndex = opacity, zIndex
      copy.color, copy.data = color, data
    end
    if not loopStart then sprite:newTag(first, last).name = "Wind" end
  end)
  app.frame = sprite.frames[first]
  app.refresh()
end

local function windAnimator()
  local sprite, layer, cel = app.sprite, app.layer, app.cel
  if not sprite or not layer or not cel or not layer.isEditable or
      not layer.isImage or layer.isBackground or layer.isReference or layer.isTilemap then
    app.alert("Select a cel on an editable, transparent image layer.")
    return
  end
  local loopStart = findLoop(sprite, cel.frameNumber)
  local durations
  if loopStart then
    if loopStart > 1 then cel = layer:cel(loopStart - 1) or cel end
    durations = {}
    local frames = sprite.frames
    for i = 1, FRAMES do durations[i] = frames[loopStart + i - 1].duration end
  end
  local selection = sprite.selection
  if selection.isEmpty then selection = nil end
  local clear, isTransparent = transparency(cel.image)
  local rows = selectedRows(cel, selection, isTransparent)
  if #rows == 0 then
    app.alert(selection and "The selection contains no visible pixels on this cel."
      or "This cel contains no visible pixels.")
    return
  end

  local dialog = Dialog{ title = "Wind Animator", resizeable = true }
  local paint, zoom, reset = previewPainter(cel, rows, clear, isTransparent)
  local frameIndex, options = 0, nil
  local timer
  timer = Timer{ interval = durations and durations[1] or 1 / DEFAULT_SPEED, ontick = function()
    frameIndex = (frameIndex + 1) % FRAMES
    if durations then timer.interval = durations[frameIndex + 1] end
    dialog:repaint()
  end }
  dialog:label{ text = "Active cel preview" }
  dialog:canvas{ width = PREVIEW_WIDTH, height = PREVIEW_HEIGHT, hexpand = true, vexpand = true,
    onpaint = function(event) paint(event.context, frameIndex, dialog.data.strength) end,
    onwheel = function(event)
      if zoom(event) then dialog:repaint() end
    end,
    ondblclick = function()
      reset()
      dialog:repaint()
    end }
  dialog:label{ text = "Scroll to zoom. Double-click to reset." }
  if durations then
    dialog:label{ text = "Using the existing Wind loop's timing." }
  else
    dialog:slider{ id = "speed", label = "Speed (fps)", min = 4, max = 24,
      value = DEFAULT_SPEED, onchange = function()
        timer.interval = 1 / dialog.data.speed
      end }
  end
  dialog:slider{ id = "strength", label = "Strength (px)", min = 1, max = MAX_STRENGTH,
    value = 6, onchange = function() dialog:repaint() end }
  dialog:button{ text = "Generate", focus = true, onclick = function()
    options = dialog.data
    dialog:close()
  end }
  dialog:button{ id = "cancel", text = "Cancel" }
  timer:start()
  dialog:show{ wait = true }
  timer:stop()
  if options then
    animate(sprite, cel, rows, options.speed, options.strength, clear, isTransparent, loopStart)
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
