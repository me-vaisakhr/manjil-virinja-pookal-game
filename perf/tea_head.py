"""Reset Balan's gaze before applying the exported tea stall's animation layers."""


def change(name, data):
    motion = b" g.small_motion(keeper,dt,near<5.,Counter.talking(visit),near>=5. and not working)"
    old = motion + b"\n keeper.head.rotation.x=.21 if here else 0."
    new = b" keeper.head.rotation=Vector3(-.21 if here else 0.,0.,0.)\n" + motion
    if name != "tea_stall.gd" or data.count(old) != 1:
        raise ValueError(f"Unexpected {name}. Check Balan's pose before merging.")
    return data.replace(old, new)
