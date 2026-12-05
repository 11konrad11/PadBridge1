import json
import socket
import time
import vgamepad as vg

PORT = 26760
BUTTONS = {
    "cross": vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
    "circle": vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
    "square": vg.XUSB_BUTTON.XUSB_GAMEPAD_X,
    "triangle": vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
    "l1": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER,
    "r1": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,
    "options": vg.XUSB_BUTTON.XUSB_GAMEPAD_START,
    "share": vg.XUSB_BUTTON.XUSB_GAMEPAD_BACK,
    "l3": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_THUMB,
    "r3": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_THUMB,
    "dpad_up": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_UP,
    "dpad_down": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_DOWN,
    "dpad_left": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_LEFT,
    "dpad_right": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_RIGHT,
}

def stick(v, invert=False):
    v = max(-1.0, min(1.0, float(v)))
    return int((-v if invert else v) * 32767)

def trig(v):
    return int(max(0.0, min(1.0, float(v))) * 255)

def main():
    pad = vg.VX360Gamepad()
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(("0.0.0.0", PORT))
    sock.settimeout(0.5)
    print(f"PadBridge: UDP {PORT}; oczekiwanie na iPhone'a…")
    last = time.monotonic()
    try:
        while True:
            try:
                raw, addr = sock.recvfrom(4096)
                last = time.monotonic()
                d = json.loads(raw.decode("utf-8"))
            except socket.timeout:
                if time.monotonic() - last > 1.5:
                    pad.reset(); pad.update()
                continue
            except (UnicodeDecodeError, json.JSONDecodeError):
                continue
            pad.reset()
            for name in d.get("buttons", []):
                if name in BUTTONS:
                    pad.press_button(button=BUTTONS[name])
            pad.left_joystick(x_value=stick(d.get("lx", 0)), y_value=stick(d.get("ly", 0), True))
            pad.right_joystick(x_value=stick(d.get("rx", 0)), y_value=stick(d.get("ry", 0), True))
            pad.left_trigger(value=trig(d.get("lt", 0)))
            pad.right_trigger(value=trig(d.get("rt", 0)))
            pad.update()
    except KeyboardInterrupt:
        print("Zamykanie PadBridge…")
    finally:
        pad.reset(); pad.update(); sock.close()

if __name__ == "__main__":
    main()
