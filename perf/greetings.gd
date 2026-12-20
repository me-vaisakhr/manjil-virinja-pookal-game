extends "res://original_greetings.gd"

# Arm IK sometimes leaves nonuniform scale on the arm bones. Interpolate
# normalized rotations, then restore bone lengths after the hand wave.
static func hand_wave(m,progress:float,side=1):
 if progress<=0. or progress>=1.:return
 var bones=[m.arms[side],m.fore[side],m.hands[side]]
 var scales=[]
 for b in bones:
  scales.append(b.scale)
  b.basis=b.basis.orthonormalized()
 preload("res://original_greetings.gd").hand_wave(m,progress,side)
 for i in 3:bones[i].scale=scales[i]
