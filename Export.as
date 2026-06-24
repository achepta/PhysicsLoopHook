namespace PhysicsLoopHook {
    import int RegisterCallback(const string &in name, IPhysicsLoopCallback@ callback) from "PhysicsLoopHook";
    import void UnregisterCallback(int id) from "PhysicsLoopHook";
    import void UnregisterCallbacks(const string &in name) from "PhysicsLoopHook";
}
