import "xs/core" for Render, File, Json
import "xs/ec"for Component, Entity
import "xs/math"for Vec2

/// Component that stores position and rotation for an entity
class Transform is Component {
    /// Creates a new Transform at the given position with zero rotation
    construct new(position: Vec2) {
         super()
        _position = position
        _rotation = 0.0
    }

    /// Gets the position as a Vec2
    #!inspect(type = "vec2")
    position -> Vec2 { _position }
    /// Sets the position
    #!inspect
    position=(p: Vec2) { _position = p }

    /// Gets the rotation in radians
    #!inspect(type = "angle")
    rotation -> Num { _rotation }
    /// Sets the rotation in radians
    #!inspect
    rotation=(r: Num) { _rotation = r }

    toString -> String { "[Transform position:%(_position) rotation:%(_rotation)]" }
}

/// Component that provides size and velocity for physics-based movement
class Body is Component {
    /// Creates a new Body with the given size and velocity
    construct new(size: Vec2, velocity: Vec2) {
        super()
        _scale = size
        _velocity = velocity
    }

    /// Gets the size of the body
    #!inspect(type = "vec2")
    size -> Vec2 { _scale }
    /// Gets the velocity as a Vec2
    #!inspect(type = "vec2")
    velocity -> Vec2 { _velocity }

    /// Sets the size of the body
    #!inspect
    size=(s: Vec2) { _scale = s }
    /// Sets the velocity
    #!inspect
    velocity=(v: Vec2) { _velocity = v }

    /// Updates the position based on velocity and delta time
    update(dt: Num) {
        var t = owner.get(Transform)
        t.position = t.position + _velocity * dt
    }

    toString -> String { "[Body velocity:%(_velocity) size:%(_scale)]" }
}

/// Base class for all renderable components with layer-based sorting
class Renderable is Component {
    /// Creates a new Renderable with default layer 0
    construct new() {
        super()
        _layer = 0.0
    }

    /// Override this method in subclasses to implement rendering
    render() {}

    /// Comparison operator for sorting by layer
    <(other: Renderable) -> Bool {
        layer  < other.layer
    }

    /// Gets the rendering layer (higher values render on top)
    #!inspect(type = "number")
    layer -> Num { _layer }
    /// Sets the rendering layer
    #!inspect
    layer=(l: Num) { _layer = l }

    /// Renders all Renderable components in all entities
    static render() {
        for(e in Entity.entities) {
            var s = e.get(Renderable)
            if(s != null && s.enabled) {
                s.render()
            }
        }
    }

    toString -> String { "[Renderable layer:%(_layer)]" }
}

/// Renders a sprite from an image or texture atlas
class Sprite is Renderable {
    /// Creates a sprite from a full image (path or image ID)
    construct new(image) {
        super()
        if(image is String) {
            image = Render.loadImage(image)
        }
        _sprite = Render.createSprite(image, 0, 0, 1, 1)
        _rotation = 0.0
        _scale = 1.0
        _mul = 0xFFFFFFFF        
        _add = 0x00000000
        _flags = 0
    }

    /// Creates a sprite from a section of an image using normalized texture coordinates
    construct new(image, s0, t0, s1, t1) {
        super()
        if(image is String) {
            image = Render.loadImage(image)
        }
        _sprite = Render.createSprite(image, s0, t0, s1, t1)
        _rotation = 0.0
        _scale = 1.0
        _mul = 0xFFFFFFFF
        _add = 0x00000000
        _flags = 0
    }

    /// Creates a sprite from a spritesheet file (.xssprite) by sprite name
    /// The spritesheet file contains Json with an "image" path and "sprites" definitions
    /// Each sprite has x, y, width, and height in pixels
    construct new(sheetPath, spriteName) {
        super()

        // Read and parse the spritesheet file (with caching)
        var data = Json.load(sheetPath)

        // Load the image
        var imagePath = data["image"]
        var imageId = Render.loadImage(imagePath)

        // Get the sprite definition
        var sprites = data["sprites"]
        var spriteData = sprites[spriteName]

        // Get image dimensions for normalizing coordinates
        var imageWidth = Render.getImageWidth(imageId)
        var imageHeight = Render.getImageHeight(imageId)

        // Convert pixel coordinates to normalized texture coordinates (0.0 to 1.0)
        var x = spriteData["x"]
        var y = spriteData["y"]
        var width = spriteData["width"]
        var height = spriteData["height"]

        var s0 = x / imageWidth
        var t0 = y / imageHeight
        var s1 = (x + width) / imageWidth
        var t1 = (y + height) / imageHeight
        
        _sprite = Render.createSprite(imageId, s0, t0, s1, t1)
        _rotation = 0.0
        _scale = 1.0
        _mul = 0xFFFFFFFF
        _add = 0x00000000
        _flags = 0
    }

    /// Initializes by caching reference to Transform component
    initialize() {
        _transform = owner.get(Transform)
    }

    /// Renders the sprite at the Transform's position and rotation
    render() {        
        Render.sprite(
            _sprite,
            _transform.position.x,
            _transform.position.y,
            layer,
            _scale,            
            _transform.rotation,
            _mul,
            _add,
            _flags)
    }

    /// Gets the additive color (0xRRGGBBAA format)
    #!inspect(type = "color")
    add -> Num { _add }
    /// Sets the additive color
    #!inspect
    add=(a: Num) { _add = a }

    /// Gets the multiply color (0xRRGGBBAA format)
    #!inspect(type = "color")
    mul -> Num { _mul }
    /// Sets the multiply color
    #!inspect
    mul=(m: Num) { _mul = m }

    /// Gets the sprite flags (flipping, centering, etc.)
    #!inspect(type = "number")
    flags -> Num { _flags }
    /// Sets the sprite flags
    #!inspect
    flags=(f: Num) { _flags = f }

    /// Gets the sprite scale
    #!inspect(type = "number")
    scale -> Num { _scale }
    /// Sets the sprite scale
    #!inspect
    scale=(s: Num) { _scale = s }

    /// Sets the sprite ID
    sprite_=(s: Num) { _sprite = s }
    /// Gets the sprite ID
    #!inspect(type = "number")
    sprite -> Num { _sprite }

    toString -> String { "[Sprite sprite:%(_sprite)] -> " + super.toString }
}

/// Renders a shape (SVG or custom mesh)
class Shape is Renderable {
    /// Creates a Shape component with the given shape ID
    construct new(shape: Num) {
        super()
        _shape = shape
        _rotation = 0.0
        _scale = 1.0
        _mul = 0xFFFFFFFF
        _add = 0x00000000
        _flags = 0
    }

    /// Renders the shape at the Transform's position and rotation
    render() {
        var t = owner.get(Transform)
        Render.sprite(
            _shape,
            t.position.x,
            t.position.y,
            layer,
            _scale,
            t.rotation,
            _mul,
            _add,
            _flags)
    }

    /// Gets the additive color (0xRRGGBBAA format)
    add -> Num { _add }
    /// Sets the additive color
    add=(a: Num) { _add = a }

    /// Gets the multiply color (0xRRGGBBAA format)
    mul -> Num { _mul }
    /// Sets the multiply color
    mul=(m: Num) { _mul = m }

    /// Gets the shape flags
    flags -> Num { _flags }
    /// Sets the shape flags
    flags=(f: Num) { _flags = f }

    /// Gets the shape scale
    scale -> Num { _scale }
    /// Sets the shape scale
    scale=(s: Num) { _scale = s }

    /// Sets the shape ID
    shape=(s: Num) { _shape = s }
    /// Gets the shape ID
    shape -> Num { _shape }

    toString -> String { "[Shape shape:%(_shape)] -> " + super.toString }
}

/// Renders text using a loaded font
class Label is Sprite {
    /// Creates a Label with the given font (path or font ID), text content, and size
    construct new(font, text: String, size: Num) {
        super()
        if(font is String) {
            font = Render.loadFont(font, size)
        }
        _font = font
        _text = text
        sprite_ = null
        scale = 1.0
        mul = 0xFFFFFFFF
        add = 0x00000000
        flags = 0
    }

    /// Renders the text at the Transform's position
    render() {
        var t = owner.get(Transform)
        Render.text(_font, _text, t.position.x, t.position.y, layer, mul, add, flags)
    }

    /// Gets the text content
    text -> String { _text }
    /// Sets the text content
    text=(t: String) { _text = t }
}

/// Sprite that can display frames from a sprite sheet grid
class GridSprite is Sprite {
    /// Creates a GridSprite from an image divided into columns and rows
    construct new(image, columns: Num, rows: Num) {
        super(image, 0.0, 0.0, 1.0, 1.0)
        if(image is String) {
            image = Render.loadImage(image)
        }

        // assert columns or rows should be above one

        _image = image
        _columns = columns
        _rows = rows
        _sprites = []
        var ds = 1 / columns
        var dt = 1 / rows
        for(j in 0...rows) {
            for(i in 0...columns) {
                var s = i * ds
                var t = j * dt
                _sprites.add(Render.createSprite(image, s, t, s + ds, t + dt))
            }
        }

        _idx = 0
        sprite_ = _sprites[_idx]
    }

    /// Gets the image ID of the sheet
    image -> Num { _image }
    /// Gets the number of columns in the sheet
    columns -> Num { _columns }
    /// Gets the number of rows in the sheet
    rows -> Num { _rows }

    /// Sets the current frame index
    idx=(i: Num) {
        _idx = i
        sprite_ = _sprites[_idx]
    }

    /// Gets the current frame index
    idx -> Num { _idx }

    /// Gets the sprite ID at the given frame index
    [i: Num] -> Num { _sprites[i] }

    toString -> String { "[GridSprite _idx:%(_idx) from:%(_sprites.count) ] -> " + super.toString }
}

/// Sprite with animation support for playing frame sequences from a sprite sheet
/// Use addAnimation() to define named animations, then playAnimation() to start them
/// Call update(dt) each frame to advance the animation
class AnimatedSprite is GridSprite {
    /// Creates an AnimatedSprite with the given frame rate (frames per second)
    /// fps determines how fast animations play - higher values = faster animations
    construct new(image, columns: Num, rows: Num, fps: Num) {
        super(image, columns, rows)
        init_(fps)
    }

    /// Creates an AnimatedSprite from an animation sheet file (.xsanim)
    /// The file contains image path, columns, rows, fps, and animation definitions
    /// An image path without a [wildcard] is relative to the .xsanim file
    construct new(sheetPath) {
        // Read and parse the animation sheet file
        var data = Json.load(sheetPath)
        
        // Extract grid parameters
        var imagePath = AnimatedSprite.resolvePath_(sheetPath, data["image"])
        var columns = data["columns"]
        var rows = data["rows"]
        var fps = data["fps"]
        
        // Initialize as GridSprite with the specified parameters
        super(imagePath, columns, rows)
        init_(fps)
        
        // Load all animations from the file
        var animations = data["animations"]
        for(entry in animations) {
            addAnimation(entry.key, entry.value)
        }
    }

    init_(fps) {
        _animations = {}
        _frameTime = 0.0
        _currentName = ""
        _currentFrame = 0
        _done = false
        _speed = 1.0
        _mode = AnimatedSprite.loop
        this.fps = fps
    }

    // Resolves a path from inside a sheet file relative to the sheet's folder
    static resolvePath_(sheetPath, path) {
        if(path.startsWith("[") || path.startsWith("/") || path.contains(":")) return path
        var slash = -1
        for(i in 0...sheetPath.count) {
            if(sheetPath[i] == "/" || sheetPath[i] == "\\") slash = i
        }
        if(slash < 0) return path
        return sheetPath[0..slash] + path
    }

    /// Updates the animation frame based on delta time (scaled by speed)
    update(dt: Num) {
        if(_currentName == "" || _done) {
            return
        }

        var currentAnimation = _animations[_currentName]
        _frameTime = _frameTime + dt * _speed

        // Carry over the leftover time so the playback rate stays exact,
        // and catch up on multiple frames if dt is large
        while(_frameTime >= _frameDuration) {
            _frameTime = _frameTime - _frameDuration
            if(_mode == AnimatedSprite.loop) {
                _currentFrame = (_currentFrame + 1) % currentAnimation.count
            } else if(_currentFrame < currentAnimation.count - 1) {
                _currentFrame = _currentFrame + 1
            } else {
                // The last frame has been shown for its full duration
                _done = true
                _frameTime = 0.0
                if(_mode == AnimatedSprite.destroy) {
                    owner.delete()
                    return
                }
                break
            }
        }

        idx = currentAnimation[_currentFrame]
    }

    /// Adds a named animation with a list of frame indices
    /// Frame indices correspond to positions in the sprite sheet (0-indexed, left to right, top to bottom)
    /// Example: addAnimation("walk", [0, 1, 2, 3])
    addAnimation(name: String, frames: List) {
        // TODO: assert name is string
        // TODO: assert frames is list
        _animations[name] = frames
    }

    /// Plays the animation with the given name, restarting from the first frame
    /// Does nothing if the animation name doesn't exist
    playAnimation(name: String) {
        if(_animations.containsKey(name)) {
            _currentFrame = 0
            _currentName = name
            _frameTime = 0.0
            _done = false
            idx = _animations[name][0]
        }
    }

    /// Sets the mode and plays the animation with the given name from the first frame
    /// Example: playAnimation("jump", AnimatedSprite.once)
    playAnimation(name: String, mode: Num) {
        _mode = mode
        playAnimation(name)
    }

    /// Randomizes the current frame within the current animation
    randomizeFrame(random: Random) {
        _currentFrame = random.int(0, _animations[_currentName].count)
    }

    /// Checks if an animation with the given name exists
    hasAnimation(name: String) -> Bool { _animations.containsKey(name) }
    /// Gets the names of all the animations
    animations -> List { _animations.keys.toList }
    /// Gets the frame (sheet) indices of the animation with the given name
    frames(name: String) -> List { _animations[name] }

    /// Gets the name of the playing animation (empty if none)
    animation -> String { _currentName }
    /// Gets the current frame within the playing animation (0 is the first frame)
    frame -> Num { _currentFrame }
    /// Gets the number of frames in the playing animation
    frameCount -> Num { _currentName == "" ? 0 : _animations[_currentName].count }

    /// Gets the frame rate (frames per second)
    #!inspect(type = "number")
    fps -> Num { _fps }
    /// Sets the frame rate (frames per second)
    #!inspect
    fps=(f: Num) {
        _fps = f
        _frameDuration = f > 0 ? 1.0 / f : Num.infinity
    }

    /// Gets the playback speed multiplier (1 is normal speed, 2 is twice as fast)
    #!inspect(type = "number")
    speed -> Num { _speed }
    /// Sets the playback speed multiplier
    /// Useful for matching an animation to movement speed or fitting it to a duration
    #!inspect
    speed=(s: Num) { _speed = s }

    /// Gets the animation mode
    mode -> Num { _mode }
    /// Sets the animation mode (once, loop, or destroy)
    mode=(m: Num) { _mode = m }
    /// Checks if a non-looping animation has finished (its last frame has been shown)
    isDone -> Bool { _done }

    /// Play animation once and stop on the last frame
    static once -> Num { 0 }
    /// Loop animation continuously (default behavior)
    static loop -> Num { 1 }
    /// Delete the owning entity when animation completes (useful for effects)
    static destroy -> Num { 2 }

    toString -> String { "[AnimatedSprite _mode:%(_mode) _currentName:%(_currentName) ] -> " + super.toString }
}

/// Makes an entity follow its parent's position with an offset
class Relation is Component {
    /// Creates a Relation that follows the given parent entity
    construct new(parent: Entity) {
        super()
        _parent = parent
        _offset = Vec2.new(0, 0)
    }

    /// Updates position to follow parent (with rotation support)
    update(dt: Num) {
        var pt = _parent.get(Transform)
        var offset = _offset
        if(pt.rotation != 0.0) {
            offset = _offset.rotated(pt.rotation)
        }
        owner.get(Transform).position = pt.position + offset

        if(_parent.deleted) {
            owner.delete()
        }
    }

    /// Gets the offset from parent position
    offset -> Vec2 { _offset }
    /// Sets the offset from parent position
    offset=(o: Vec2) { _offset = o }
    /// Gets the parent entity
    parent -> Entity { _parent }

    toString -> String { "[Relation parent:%(_parent) offset:%(_offset) ]" }
}

/// Deletes this entity when its parent is deleted
class Ownership is Component {
    /// Creates an Ownership component tied to the given parent entity
    construct new(parent: Entity) {
        super()
        _parent = parent
    }

    /// Checks if parent is deleted and deletes this entity if so
    update(dt: Num) {
        if(_parent.deleted) {
            owner.delete()
        }
    }

    /// Gets the parent entity
    parent -> Entity { _parent }

    toString -> String { "[Ownership parent:%(_parent) ]" }
}

