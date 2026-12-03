import "xs/core" for Input

// Keyboard and gamepad input in one place
class Controls {
    // Horizontal movement from -1 (left) to 1 (right)
    static move {
        var x = 0
        if(Input.getKey(Input.keyLeft) || Input.getKey(Input.keyA)) x = x - 1
        if(Input.getKey(Input.keyRight) || Input.getKey(Input.keyD)) x = x + 1
        if(Input.getButton(Input.gamepadDPadLeft)) x = x - 1
        if(Input.getButton(Input.gamepadDPadRight)) x = x + 1
        var stick = Input.getAxis(Input.gamepadAxisLeftStickX)
        if(stick.abs > 0.25) x = x + stick.sign
        return x.clamp(-1, 1)
    }

    // Hold to run (or push the stick all the way)
    static run {
        return Input.getKey(Input.keyZ) ||
            Input.getButton(Input.gamepadButtonEast) ||
            Input.getButton(Input.gamepadShoulderRight) ||
            Input.getAxis(Input.gamepadAxisLeftStickX).abs > 0.85
    }

    static jumpPressed {
        return Input.getKeyOnce(Input.keySpace) || Input.getKeyOnce(Input.keyUp) ||
            Input.getKeyOnce(Input.keyW) || Input.getButtonOnce(Input.gamepadButtonSouth)
    }

    static jumpHeld {
        return Input.getKey(Input.keySpace) || Input.getKey(Input.keyUp) ||
            Input.getKey(Input.keyW) || Input.getButton(Input.gamepadButtonSouth)
    }

    static attackPressed {
        return Input.getKeyOnce(Input.keyX) || Input.getButtonOnce(Input.gamepadButtonWest)
    }

    static slowMotionPressed {
        return Input.getKeyOnce(Input.keyT) || Input.getButtonOnce(Input.gamepadButtonNorth)
    }
}
