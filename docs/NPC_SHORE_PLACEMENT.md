# Reachable representatives in the 2D campaign

v0.170 checks the seeded representative anchors after the startup map, art
terrain, and campus collision initialization. It leaves reachable positions
unchanged. A blocked anchor is relocated within a bounded neighborhood only
when the interaction point and feet are walkable and dry, a player route
exists, and the silhouette clears established buildings and equipment.

Placement changes the position of the existing entity, not its index, owner,
identity, contracts, relationships, textures, or saved data. Procedural art
retains the original position-based appearance seed. It is not a general
navigation-grid edit and does not carve through the shore or obstructions.

The desktop probe checks dry feet, real grid routes and pressing E near each
relocated target. It also verifies the named finance, treasury, and energy
representatives can take their directional approach steps on land. The Linux
export captures those three actual gameplay scenes and uses the energy NPC
scene as the release page image.
