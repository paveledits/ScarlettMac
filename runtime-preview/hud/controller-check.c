#include <windows.h>
#include <xinput.h>
#include <stdio.h>
#include <stdlib.h>

static const char *activity(const XINPUT_GAMEPAD *pad) {
    if (pad->wButtons) return "button";
    if (pad->bLeftTrigger > XINPUT_GAMEPAD_TRIGGER_THRESHOLD) return "left trigger";
    if (pad->bRightTrigger > XINPUT_GAMEPAD_TRIGGER_THRESHOLD) return "right trigger";
    if (abs(pad->sThumbLX) > XINPUT_GAMEPAD_LEFT_THUMB_DEADZONE ||
        abs(pad->sThumbLY) > XINPUT_GAMEPAD_LEFT_THUMB_DEADZONE) return "left stick";
    if (abs(pad->sThumbRX) > XINPUT_GAMEPAD_RIGHT_THUMB_DEADZONE ||
        abs(pad->sThumbRY) > XINPUT_GAMEPAD_RIGHT_THUMB_DEADZONE) return "right stick";
    return NULL;
}

int main(void) {
    puts("Move a stick or press a controller button within 12 seconds.");
    fflush(stdout);
    ULONGLONG start = GetTickCount64();
    unsigned seen = 0, connected;
    do {
        connected = 0;
        for (unsigned slot = 0; slot < XUSER_MAX_COUNT; ++slot) {
            XINPUT_STATE state = {0};
            if (XInputGetState(slot, &state) != ERROR_SUCCESS) continue;
            if (!connected) connected = slot + 1;
            const char *input = activity(&state.Gamepad);
            if (input) {
                printf("Controller %u connected. Detected %s input.\n", slot + 1, input);
                return 0;
            }
        }
        seen |= connected;
        Sleep(20);
    } while (GetTickCount64() - start < 12000);
    if (connected) {
        printf("Controller %u connected at rest. No input detected.\n", connected);
        return 0;
    }
    puts(seen ? "Controller disconnected during the check." : "No XInput controller detected.");
    return 2;
}
