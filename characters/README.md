# Manager model

[Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox/tree/0943055db6ec570bcef9f2c8b41c9e5467c808f9), copyright © 2020 Microsoft. Distributed under the MIT license in LICENSE.txt.

- Avatar from `Assets/Avatars/Professions/Business_Male_02`, including the rigged FBX and m008 body, head and opacity color textures.
- Idle from `Assets/Animations/all_animations_max_motextr_static/m_idle_breathe_01.max.fbx`.
- Walk and Run from `Assets/Animations/all_animations_max_motextr_xy/m_walk_neutral.max.fbx` and `m_run_neutral.max.fbx`.

The GLB includes 1024-pixel textures and retargeted in-place clips baked at 30 Hz in Blender. Horizontal motion comes from the controller. The avatar component expects an AnimationPlayer with looping Idle, Walk and Run clips and a +Z-facing mesh. Adjust the exported stride speeds for new gait lengths.
