# Level 8: law firm

`scenes/worlds/levels/8_law_firm_world.tscn` is built by `tools/levels/build_law_firm_level.gd`. It adds the security desk, which turns the cameras off.

## What's new

- **The security desk.** Walk up to it and the level's cameras go off for good. It's a detour, and there's a guard in the room.
- **Two keys** in a chain.

## The objective

1. Optional: get into the **security room** (east) and pull the plug on the cameras.
2. Take the **archive key** (red circle) from the partner's desk.
3. Take the **restroom key** (blue triangle) from the desk at the back of the **archive**.
4. Cross to the **restroom** door (x 7, z −14), then go back out to **Start**.

## Layout

The building is 24 × 18 (x −12 to 12, z −3 to −21).

| Area | Where | What's there |
| --- | --- | --- |
| Reception | x −4 to 4, z −3 to −10 | Marble. The front desk. Opens onto the corridor. |
| Meeting room | x −12 to −4, z −3 to −10 | Glass on two sides, with people in a meeting. |
| Security room | x 4 to 12, z −3 to −10 | **The switch.** Doors to reception and the corridor. |
| Corridor | z −10 to −14 | The full width of the building. |
| Partner's office | x −12 to −4, z −14 to −21 | **Archive key** on the desk. |
| Archive | x −4 to 4, z −14 to −21 | **Locked** (archive key). **Restroom key** on the desk behind the shelves. No guard goes in. |
| Restroom | x 4 to 12, z −14 to −21 | **Locked** (restroom key). The safe zone. |

## Cameras

| Camera | Where | Watches |
| --- | --- | --- |
| Camera1 | Reception's east wall | Reception. |
| Camera2 | West end of the corridor | The west half of it. |
| Camera3 | East end of the corridor | The east half of it. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| DeskGuard | 2.4 | The screens, then a round of reception. |
| CorridorGuard | 2.8 | The corridor, end to end. |
| Partner | 2.3 | His desk, the corridor and the meeting room. |

## How to play it

With the cameras on, the corridor is only clear when the guard is walking away and neither beam is on you. The desk guard leaves the security room to go round reception. Slip in behind him, turn the cameras off, and leave by the back door straight into the corridor. The archive is a safe place to wait.

## Windows

The front one at x 8 shows the security room, so you can see when it's empty. The one round the back at x −8 shows the partner's office with the first key.
