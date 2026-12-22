# Level 9: headquarters

`scenes/worlds/levels/9_headquarters_world.tscn` is built by `tools/levels/build_headquarters_level.gd`. It has four cameras, and one of them can't be turned off.

## What's new

- **A camera on its own circuit.** The server room's camera isn't on the security desk.
- **Five guards,** one of them in the security room.

## The objective

1. Optional: get into the **security room** (east) and turn off cameras 1 to 3.
2. Take the **server room key** (red circle) from the director's desk.
3. Take the **restroom key** (blue triangle) from the back of the **server room**, past its camera.
4. Cross to the **restroom** door (x 11, z −16), then go back out to **Start**.

## Layout

The building is 28 × 20 (x −14 to 14, z −3 to −23).

| Area | Where | What's there |
| --- | --- | --- |
| Lobby | x −4 to 4, z −3 to −12 | Marble. The front desk. |
| Open plan | x −14 to −4, z −3 to −12 | Cubicles. Doors to the lobby and the corridor. |
| Security room | x 4 to 14, z −3 to −12 | **The switch.** Doors to the lobby and the corridor. |
| Corridor | z −12 to −16 | The full width of the building. |
| Director's office | x −14 to −6, z −16 to −23 | **Server room key** on the desk. |
| Boardroom | x −6 to 2, z −16 to −23 | Glass front. A side door into the director's office. |
| Server room | x 2 to 8, z −16 to −23 | **Locked** (server room key). Racks to hide behind. **Restroom key** at the back. |
| Restroom | x 8 to 14, z −16 to −23 | **Locked** (restroom key). The safe zone. |

## Cameras

| Camera | Where | Watches |
| --- | --- | --- |
| Camera1 | Lobby's east wall | The back of the lobby. |
| Camera2 | West end of the corridor | The west half of it. |
| Camera3 | East end of the corridor | The east half of it. |
| Camera4 | Server room's east wall | The restroom key's corner. Always on. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| LobbyGuard | 2.6 | Round the lobby. |
| FloorGuard | 2.4 | Round the open plan. |
| CorridorGuard | 3.0 | The corridor, end to end. |
| DeskGuard | 2.4 | The screens, a look into the lobby, and a turn in the corridor. |
| Director | 2.4 | Between his office and the boardroom. |

## How to play it

The way round through the open plan is longer but has more cover than the lobby. The director spends half his time in the boardroom, so go into his office by the corridor door when he goes through the side one. In the server room, keep the racks between you and the camera.

## Windows

The front one at x 8 shows the security room. Two round the back show the director's office with the first key (x −10) and the boardroom (x −2).
