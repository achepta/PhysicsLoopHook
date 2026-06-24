namespace PhysicsLoopHook {
#if MP4
    const string PHYSICS_STEP_HOOK_PATTERN = "48 8B 4D E8 48 33 CC E8 D7 8A 35 00 4C 8D 9C 24 60 01 00 00 49 8B 5B 38 49 8B 73 40 49 8B 7B 48";
    const int PHYSICS_STEP_HOOK_OFFSET = 12;
    const int PHYSICS_STEP_HOOK_PADDING = 3;
#else
    const string PHYSICS_STEP_HOOK_PATTERN = "F3 0F 10 4B 08 48 8B CF E8 ?? ?? ?? ?? 8B 54 24 40 48 8D 4C 24 30 E8 ?? ?? ?? ?? 48 8B 5C 24 60 48 83 C4 50 5F C3";
    const int PHYSICS_STEP_HOOK_OFFSET = 27;
    const int PHYSICS_STEP_HOOK_PADDING = 0;
#endif

    class CallbackEntry {
        uint id = 0;
        string name;
        IPhysicsLoopCallback@ callback;

        CallbackEntry(uint entryId, const string &in entryName, IPhysicsLoopCallback@ entryCallback) {
            id = entryId;
            name = entryName;
            @callback = entryCallback;
        }
    }

    class HookManager {
        Dev::HookInfo@ hookInfo;
        array<CallbackEntry@> callbacks;
        bool isInstalled = false;
        uint nextCallbackId = 0;

        bool Install() {
            uint64 patternPtr = Dev::FindPattern(PHYSICS_STEP_HOOK_PATTERN);
            if (patternPtr == 0) {
                error("Pattern not found");
                return false;
            }

            uint64 hookPtr = patternPtr + PHYSICS_STEP_HOOK_OFFSET;
            try {
                @hookInfo = Dev::Hook(
                    hookPtr,
                    PHYSICS_STEP_HOOK_PADDING,
                    "PhysicsLoopHook_OnAfterRacePhysicsStep"
                );
            } catch {
                @hookInfo = null;
                error("Install failed");
                return false;
            }
            isInstalled = true;
            print("Installed physics hook");
            return true;
        }

        void Uninstall() {
            if (hookInfo !is null) {
                Dev::Unhook(hookInfo);
                print("Uninstalled physics hook");
            }
            isInstalled = false;
        }

        int RegisterCallback(const string &in name, IPhysicsLoopCallback@ callback) {
            if (!isInstalled || callback is null) {
                return -1;
            }

            uint id = nextCallbackId;
            callbacks.InsertLast(CallbackEntry(id, name, callback));
            print("Registered callback: " + name + ", id: " + id);
            nextCallbackId++;
            return int(id);
        }

        void UnregisterCallback(int id) {
            if (id < 0) {
                return;
            }

            uint callbackId = uint(id);
            for (uint i = callbacks.Length - 1; i >= 0; i--) {
                if (callbacks[i].id == callbackId) {
                    string callbackName = callbacks[i].name;
                    callbacks.RemoveAt(i);
                    print("Unregistered callback: " + callbackName + ", id: " + callbackId);
                    return;
                }
            }
        }

        void UnregisterCallbacks(const string &in name) {
            for (uint i = callbacks.Length - 1; i >= 0; i--) {
                if (callbacks[i].name == name) {
                    string callbackName = callbacks[i].name;
                    uint callbackId = callbacks[i].id;
                    callbacks.RemoveAt(i);
                    print("Unregistered callback: " + callbackName + ", id: " + callbackId);
                }
            }
        }

        void OnAfterRacePhysicsStep() {
            for (uint i = 0; i < callbacks.Length; i++) {
                CallbackEntry@ entry = callbacks[i];
                try {
                    entry.callback.OnPhysicsLoop();
                } catch {}
            }
        }

    }

    HookManager hookManager;

    int RegisterCallback(const string &in name, IPhysicsLoopCallback@ callback) {
        return hookManager.RegisterCallback(name, callback);
    }

    void UnregisterCallback(int id) {
        hookManager.UnregisterCallback(id);
    }

    void UnregisterCallbacks(const string &in name) {
        hookManager.UnregisterCallbacks(name);
    }

}

void Main() {
    PhysicsLoopHook::hookManager.Install();
}

void OnDestroyed() {
    PhysicsLoopHook::hookManager.Uninstall();
}

void PhysicsLoopHook_OnAfterRacePhysicsStep(uint64 rcx, uint64 rdx) {
    PhysicsLoopHook::hookManager.OnAfterRacePhysicsStep();
}
