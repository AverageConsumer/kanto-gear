# HeartGold and SoulSilver integration checks

## Phone recovery from the field menu on desktop Recomp 0.4.35

- Simulated phone startup failure in both Johto editions. The pairing card covered the right side of the native field menu. Verified the card now clears on opening the field menu, remains hidden in Options and leaves the Kanto Gear recovery row accessible. Selected the row with controller actions and verified Combined with Auto layout and cleared phone state.

## Silph Connect portraits on desktop Recomp 0.4.35

- Checked the local trainer plate and center portrait in HeartGold with sprite 97 and SoulSilver with sprite 0 on isolated profiles. The host stores the trainer sprite instead of a gender field. Both portraits and the offline Room.buildAvatar result now match Host4. The host rejected link play with the installed mod. No live connection was made.

## Item crosshair after the Unova change on Recomp 0.4.35

- Tested the Route 34 Nugget in HeartGold and SoulSilver US. Recentered from the item card and separately from the expanded 27-step guide during the touch guard. The guide cleared, both players stayed at (367,417), no Surf action was issued and the Nugget count remained zero.

## Johto regression after the Unova C-Gear change

Recomp 0.4.35 desktop, development source 07998e0. Used separate disposable profiles and simulated companion touches in HeartGold US and SoulSilver US.

- Started on Route 34 with Repel, a level 60 lead, the park visited and trainer flags set. Opened the Pokégear travel map, selected National Park and started a running trip. Both editions traversed maps 38, 76, 101, 39, 102 and 96 and reported Arrived at (40,86). Entry captures showed detailed terrain without a manual pan. No fallback warnings appeared. Tapped north to (40,82), south to (40,85) and the gate to reach map 102 at (25,3).
- In independent runs on map 331, tapped the Day-Care Lady (9501) at tile center and again near the head, 0.17 tiles above the top edge of her cell. All four attempts opened her dialogue from (3,7).
- Started a staged trainer fight against Gastly. Checked Moves, Team, Bag and Potion target selection. The host lower panel was hidden during each selection, the battlefield stayed visible, and backing out and sliding left nine Potions and 18 HP at turn zero. In separate battles Psychic spent one PP (10 to 9) and defeated Gastly at turn one. Zero mod errors.
- These checks exercise the desktop companion. They do not measure handheld frame timing or prove every frame of every map transition.

## Battle panel motion on Recomp 0.4.35

- Opened the Bag by simulated touch against a staged shiny Gyarados in both desktop editions. Both used one slide from commands to Bag. Compared six frames per edition against the two unmodified menu images, with a stationary header and a moving seam. No mismatched pixels. Repeated the frame check for the party panel in HeartGold. These checks cover the companion canvas before scaling on the handheld.

## Shiny Hunt after the wild pair changes

- On Recomp 0.4.35 desktop, staged a level 30 shiny Gyarados with the host's scripted shiny option on disposable HeartGold and SoulSilver US profiles. Each recorded exactly one encounter and one find, showed the star beside Gyarados in the command strip and awarded First Shiny and Shiny First Try. No mod errors. This check starts the battle directly and does not play through the Lake of Rage event.

## SoulSilver US on Recomp 0.4.35

Desktop companion with packaged Gear 1f19129, US IPGE ROM verified against Recomp's US revision. Used an isolated copy of the two-badge Tester fixture with the version set to soulsilver. Recomp loaded the profile as SoulSilver and selected encounter archive a/1/3/6. No personal saves used.

- Inspected Route 34 with trees, water and grass. From the region map opened the Day Care detail, tapped actor 9501 and confirmed the dialogue at (3,7).
- Staged a trainer battle with Gastly. Opened Moves, Party, Bag and Potion targeting by simulated touch, backed out and checked the top battle remained visible. A slide did not spend a potion or a turn. In a separate battle tapped Psychic. PP went from 10 to 9, one turn elapsed and the foe reached zero HP.
- Compared Gear's 177 reported walking and surfing groups on maps whose raw encounter banks differ between versions with the SoulSilver archive. Morning, day, night and water species and weights matched. Checked Lugia's description against bank 804.
- With Fly, badges and visit flags staged, verified 15, 11 and 25 markers from Goldenrod, Saffron and Indigo Plateau respectively. Flew to each of 25 destinations via simulated map touches. All matched host landing coordinates with zero mod errors.
- These checks do not cover the European revision, hardware, a full story playthrough, link features or all encounter modifiers.

## Thor Q2 after the Fly changes

- On the Thor, an incremental install reported success but Android then removed Q2 and its app directory. Reinstalled 411f28b via a full streamed install, imported HeartGold US again and selected two screens. Used the bundled Tester save with two badges. Previous Q2 settings and any changes relative to the bundled save are not verified as recovered.
- Route 34 displayed trees, grass, water and the Day Care on the lower display. Tapped the door and then the lady behind the counter. The player reached her and the top screen showed her dialogue. No flight tested on this two-badge profile.

## Fly destinations after 5.1.0

- Desktop HeartGold US, temporary profiles with Fly, badge and visit flags staged. Compared the Fly view with the host's field spawns and reachability on 0.4.22 and 0.4.35. Route 26 had a Fly marker but no valid landing. Kept its ground target. The Johto crop omitted Indigo Plateau and the plateau's Kanto crop omitted western landings. Fly now includes the reachable area, with distinct image crops and cursor bounds. Intermediate map unlock keeps the full 232-pixel sheet.
- With all destinations visited, tested the center of every eligible marker from Goldenrod (15), Saffron (11) and Indigo Plateau (25) on each host. Counts exclude Route 26 and the Dome. Used simulated touch to fly Route 34 → Indigo Plateau → Goldenrod → Indigo Plateau → Saffron → Indigo Plateau → New Bark. Also completed the first two legs with the intermediate map unlock on both versions.
- Flew to each of the 25 distinct eligible destinations in a single session per host, passing through the plateau between regions. Checked the actual map and both coordinates against each host spawn after every landing. All 50 matched with no mod errors.
- With only Johto visible on both hosts, tried Goldenrod while unvisited, then visited without the Fly badge. Both confirmations left the player on Route 34. Restoring the badge enabled the flight to (352,369).

## National Park route after 5.1.0

- Desktop HeartGold US, temporary Route 34 saves with the Park marked visited, trainer fights suppressed, Repel and a level 60 lead. The Recomp 0.4.35 atlas labels the Pokéathlon Dome landing as National Park. Before the fix a running trip from the Pokégear map repeatedly triggered the construction dialogue inside Gate 102 at (20,7). Gear maps the label to the park when the host has no Dome Fly spawn.
- Replayed by simulated touch on 0.4.22 and 0.4.35 through Goldenrod, Gate 101, Route 35 and Gate 102. Both runs reported arrival in National Park at (40,86). On 0.4.35 the Explorer captures showed detailed terrain on each transition without dragging. Tapping north to (40,82), south to (40,85) and onto the door returned to Gate 102 at (25,3) on both versions.
- With the Dome flag set, both hosts advertised a Fly point that their field API rejected. This previously prevented a transfer through Goldenrod. With the fix, both flew to Goldenrod, continued on foot to the park and accepted the same three Explorer taps. No mod errors.

## Silph Connect after 5.1.0

- Desktop HeartGold US with separate, unlinked profiles and native Recomp clients. A minimal TCP test server on loopback welcomed the clients, forwarded their reported presence and supported session resume. No public connection or account. Checked two 0.4.22 hosts, two 0.4.35 hosts and a mixed pair. Each advertised generation 4, HeartGold, in game and busy. Each saw the other player. Normal profile checks kept trade and battle unavailable.
- The released build showed Go Ready before connecting. Disconnecting or losing the socket left the online mod restriction on the offline screen or the missing player's card. Limit readiness text to an online lobby or an existing peer. After a forced socket close with the peer card open, the reconnecting view contained no stale notice. Resume restored the same player and the restriction. Disconnect and Connect worked again.
- Returned to Home with the connection active. When the peer disconnected the count fell from one to zero. Reopening the app showed an empty lobby, then one player when the peer returned. On 0.4.35 also checked two refused connection attempts in German. The narrow badge now reads Offline and the full failure message appears below. No transport or host restriction changes.

## Thor verification before 5.1.0

- Tested the 5ecc2ac mod on Recomp 0.4.35. In the separate Q3 app, swiping from My Video to Delete or from No to Yes in either prompt did not advance. Declined the second question. Swiping from Profile to Play left the video page open. Started the saved twelfth fight with a tap, slid into Stop without interrupting playback and tapped Stop to end playback. The video checksum stayed unchanged. Removed the temporary Q3 installation and its ROM copy.
- In Q2, touched the Day Care door from the Route 34 Explorer. Sent the game to Home without saving, then used Android's background process kill and verified that the old process had exited. Relaunched with a different process ID. Continue loaded the outdoor save. The detailed Route 34 map, player and party returned without the indoor overlay or an unsolicited walk.

## Battle Hall rest, retirement and Vs. Recorder touch safety

- Continued the ten-win Starmie profile on the US desktop host 0.4.35. Won fight eleven and chose Rest. The title menu's Continue action and a cold launch from the same save both restored eleven wins, index one in the current set, five Fire wins, trainer 196 and set 17. The room offered three rows instead of four. Sliding from Continue to Retire left the choice open. Tapping Retire and confirming in the cold copy gave eleven recorded wins with continuation off and ranks cleared after reloading.
- In the other copy, selected Fire rank six and beat Magmar. Recorded fight twelve. With a disposable copy of that video, sliding from My Video to Delete opened the deletion menu. Twice sliding from No to Yes removed the local recording in memory. Guard the original row, question and answer, video controls and playback Stop region.
- On both 0.4.22 and 0.4.35, opened the recorder directly with the saved video in temporary PC profiles on Route 34. Waited for the title animation before tapping. Crossing rows or either question did nothing. Confirming once then declining preserved the video. A slide from Profile to Play stayed on the detail page. Opened and closed the profile by tap. Sliding into Stop left playback running, a separate Stop tap halted it, and replay reached the end normally. After exiting, two deliberate confirmations removed only the test recording in memory. No mod errors. No server interaction tested.

## Battle Hall reception, streaks and save reloads on PC

- HeartGold US on Recomp 0.4.35. Both runs matched all 271 mod files in the d670e6d ZIP. Started separate profiles beside the receptionist on map 276 with a prepared level 100 Starmie. Selected Single Battle, entered Starmie and confirmed the save. Used simulated touches for choices and the Gear battle controls, with accelerated game logic and button input for dialogue. The host ran the room script, awarded wins and saved the results. A separate reload of the reception save showed zero wins.
- Won four Fire and two Ground fights. In fight seven, Gear displayed zero effectiveness for Surf against Quagsire. The first driver kept using Surf and lost. Declined the battle video. At reception and again after restarting, both counters and the species record were six, continuation was off, the three tested type counters were zero and no BP were awarded.
- In a fresh profile selected Psychic against Quagsire. Completed ten wins through nine Continue prompts. Declined the battle video. Both before and after restarting, the game reported one BP, both win counters at ten, species 121 with a ten-win record, continuation enabled and four Fire, three Ground and three Rock wins. No mod errors.
- Re-entered Single Battle from a copy of the reloaded save with Starmie. The board offered Fire rank 5, Ground and Rock rank 4, and Normal rank 1. Stopped before selecting the eleventh opponent. This covers one completed set on PC. The Thor test covered individual panels only.

## Thor hardware follow-up for the Frontier, d670e6d

- Recomp 0.4.35 and HeartGold US. Temporary Q3 used a separate Android package, test save and setup driver. Verified installed APK hashes for Q2 and Q3 and matched all 271 mod files to the release ZIP. The driver opened original panels with the surrounding room script held idle. Used wireless ADB touches on the lower display and captured both screens. Removed Q3 and its temporary ROM copy after the tests. Q2 stayed installed.
- Hall. Crossing types and sliding from No to Yes left the choice unconfirmed. Declined, chose Fire rank 4 again and confirmed it. The upper screen showed Monferno while the lower screen offered Gear moves.
- Factory. Sliding from Summary to Rent and across the Summary tabs did not pick or close. An early Rent input during return was ignored. The final confirmed order matched indices 1,3,4 (Remoraid, Bonsly, Machop). A separate trade kept the prompt open on a slide, then exchanged own slot 2 for opponent slot 3 exactly once after confirmation.
- Castle. Sliding across the heal confirmation left Totodile at 13 HP and the balance at 130 CP. A tap restored 48 HP for 10 CP. A slide across the berry grid did not select another berry. Confirmed Cheri Berry for 2 CP and exited at 118 CP. A separate identification run revealed Magby for 1 CP.
- Arcade. Captured the active red knob before a four-second lower-screen press and the yellow pressed knob and stopped board while still held. Cell index 14, panel 12 and event 12 agreed. The battle party showed burns on Totodile and Pikachu only. No mod errors in the six runs. This supersedes earlier panel-specific hardware gaps. It does not cover reception, whole streaks or persistent records.

## Battle Hall type selection and Matron

- US HeartGold on Recomp 0.4.35 at 1a8320f. A slide from Normal to Fire opened the Fire rank 4 prompt. A slide from No to Yes accepted the battle. Track the board cell, rank and Matron state, treating both halves of Summary as one control. The Hall's Yes and No buttons are eight pixels left of the Factory controls.
- On PC with both 0.4.22 and 0.4.35, opened the native Hall board in a Frontier room with the surrounding script held idle. Crossing cells and both answer directions selected nothing. Capped Water and the locked mystery cell refused selection. Summary opened across both halves and closed to the board. Declining kept the rank and a fresh confirmation of Fire rank 4 reached Magby with the Gear command menu.
- Staged 49 and 169 prior wins with battle index 9. Advanced the interruption, checked that Fire was then unavailable, opened the mystery cell and rejected a slide onto Yes. Confirming retained the original Fire selection and reached trainer 307 and 308 respectively on both versions. Earlier runs with the room battle index left at zero drew trainer 248 and are excluded.
- Two additional runs per version with temporary leads. Chose Surf through Gear. Totodile lost in two turns, with three Fire wins retained. Starmie won in one. Invoked the native rank command after the win and verified four Fire wins with Water unchanged at ten. No mod errors. These checks cover prepared states, not full streaks, persistent records or a hardware Hall visit.

## Battle Arcade timed stop and switch

- At f0d56da on US HeartGold 0.4.35 the roulette continued two cells while holding the active button. Pressing the grey knob just before activation and releasing after the start also stopped the board.
- Send one native lower-screen pointer on contact within the running knob. Consume the remainder of that gesture even when the board has already closed. Adapter tests include a strict radius, outside drag, late release, direct tap and cancellation.
- Desktop US HeartGold 0.4.22 and 0.4.35. Staged an Arcade challenge with a temporary team, launched the native board and held the room script idle. Holding across activation and releasing over the knob from outside both left it running. A centered press stopped it on the next board tick while still held. Cell index 13 contained event 12. The native callback, event command and battle launch preserved it. The two susceptible reserves had burns, Cyndaquil did not.
- Released after launching the fight. The first command remained untouched at turn zero. Tapped Team and confirmed the two status badges. Switched to Totodile and reached the next prompt at turn one with the burn retained. Zero mod errors. No physical Arcade visit or full streak covered here.

## Battle Factory rentals, summaries and trades

- US HeartGold on Recomp 0.4.35 at 24f0c8f. Sliding between balls opened a different rental. Sliding from Summary to Rent picked it. Sliding from No to Yes traded away the second team member for the third opponent. In a separate run a slide from Moves to Cancel closed the nested Summary.
- Use the live Factory hit areas and current button labels. Respect the wide receive buttons over Back and Exit. Require the same prompt and answer, including during moves. Apply the existing Summary controls to the active Frontier child. Adapter cases cover changing offers, old prompts and a gesture across the covered Back area.
- On PC with both 0.4.22 and 0.4.35 launched the host's rental panel with generated rentals. Slides left the selection alone. Picked balls 5, 2 and 4, declined, picked 4 again and confirmed. Verified each resulting record in order. Opened the third rental's Summary. Sliding onto Cancel left it open. Opened Moves, slid across slots without switching, tapped slot two and returned to the second ball with no picks.
- Staged trades separately on both hosts. Sliding onto Yes kept the prompt open. Declined, reopened and confirmed the second-for-third exchange. Verified the resulting record and exactly one trade. Confirmed skipping in separate runs with no trade increment. No mod errors. Rechecked Castle healing on 0.4.35. These were isolated panel runs with native callbacks applied by the driver, without a full streak or Thor Factory visit.

## Battle Castle and Frontier room touch

- On af719ab, US HeartGold 0.4.35, sliding from the first team member to the second opened the second menu. Sliding from No to Yes spent 10 CP and restored Totodile from 13 to 48 HP. A separate Frontier room question also accepted Yes on a slide from No.
- Validate the Castle panel, target and native prompt or list throughout a press. Track the shop page and the actual Frontier room item. The adapter tests include a replaced question, page change and an excursion back to the original button.
- Desktop US HeartGold on 0.4.22 and 0.4.35 with temporary teams and 130 CP per run. Launched the original Party and Foes panels in the Frontier app. Crossing team slots, menu rows, berry cells or answers left the selection unchanged. A fresh confirmation healed to 48 HP for 10 CP. Declining a Cheri Berry left 130 CP. A second offer accepted by tap gave item 149 and left 128 CP. Identifying the second opponent spent one CP only after confirmation.
- Staged a native room question and ten-entry list with the room script held idle. No answer on a slide. A new tap returned Yes. Crossing rows, tapping the disabled heading and dragging from the next arrow into the list did nothing. Next moved the offset to two, tapping the last visible row returned ten. Zero mod errors. These checks cover panel interactions on PC, not reception, an entire streak or Castle hardware input.

## Fast item recenter taps

- Reproduced on beb2834 with both 0.4.22 and 0.4.35. When the press arrived about 15 ms before the 250 ms page guard expired, it restarted the guard and the Nugget path remained visible.
- A press and release on the visible HeartGold item crosshair can now dismiss that same pin during the guard. Reject a changed epoch, a replaced pin, a cancelled press or a slide off the button. Terrain still obeys the existing guard. Added these checks to the DS adapter suite.
- Desktop US HeartGold, both hosts. Recentered the 27-step Route 34 Nugget path with approximately 100 ms of guard time remaining at press and over 50 ms left at release. The player stayed at (367,417). Also cancelled the Route 32 Shell Bell search while pending and checked after another 340 updates. Neither search nor message returned.
- On .35 a drag from the crosshair into terrain left the path visible and the player still. Separately tapped Go Pick Up on the Nugget card with Surf and the badge staged. One Surf action, stopped at (364,437), Nugget count changed from zero to one, no mod errors.

## Explorer ground item previews

- On e9dd13c the Map action drew four steps through a Route 32 rock even without Rock Smash. On Route 34 it omitted the Nugget path with Surf available. Map now uses the live pickup approach and field planner. The item card compass gives direct distance, while the path ends on an adjacent interaction tile.
- US HeartGold on Recomp 0.4.35 and 0.4.22 with staged moves and badges showed 27 steps including Surf for the Nugget and four including Rock Smash for Shell Bell. Without Rock Smash both reported the missing move. On .35 the missing Surf hint, a normal 39-step TM63 path and cancellation during planning also passed. No preview moved the player or executed a field action.
- On .22 two immediate synthetic recenter taps left the finished preview visible. A delayed tap cleared both. Both versions passed 465 SDK cases each.

## Shiny Hunt target protection during travel

- On a3f468d in the Ruins of Alph, a Rock Smash Geodude stopped an automatic Flee trip with either Any Pokémon or Geodude selected. Each hunt went from seven to eight. The target picker could only replace a target. Pausing counting is separate from target protection.
- Added No Target to the active picker. It clears the selection while retaining the hunt in storage. Hunts with attempts or a find can resume from Log. Opening the app with a shelved counter keeps the Log tab visible. First-time users still get the picker. Added the label to all six translated catalogs.
- Desktop US HeartGold with temporary teams and a controlled Rock Smash roll. On 0.4.22 and 0.4.35 tapped the Any Pokémon card and No Target. The ordinary level 8 Geodude encounter fled automatically. Gear reached (424,262) with the counter unchanged at seven. After a cold restart, tapped Log and resumed the same seven attempts. With a forced shiny flag on the same wild foe and no active hunt, the battle stayed open and a lucky shiny was logged. With the specific target active on 0.4.35 an ordinary Geodude stopped travel and counted once. No mod errors.

## Shiny Hunt manual corrections and international hatches

- Desktop US HeartGold with isolated profiles on Recomp 0.4.22 and 0.4.35. Seeded one international Rattata hatch through the Gear observation model. Tapped minus, then started a native level 3 Rattata battle, tapped Run and inspected the Odds screen. On d25c0a0 the single new encounter read Mixed with five equivalent rolls (0.06%). A manual plus after minus also inherited the removed boost on 0.4.35.
- Apply corrections to existing hunt counters. Clear positive manual entries first, then battle counts, then ordinary and international hatches, then Gen 2 boosted hatches. This keeps full-odds deductions first for older data without an ordered event history. Lifetime wild totals and shiny logs are independent. No change to in-game generation.
- After the change both hosts showed one ordinary encounter (0.01%) after the battle and again on cold restart. On 0.4.35 tapping plus after minus gave one manual reset at 0.01%. Also cold-started with an actual negative offset saved by d25c0a0 at count zero. The first manual reset again read 0.01%. Model tests include partial deductions, Gen 2 boosted eggs and reloads.

## Dark Cave travel and direct exit requirements

- Desktop US HeartGold in Guide using temporary player copies, staged moves and Repel. Started Gear journeys through beginJourney. From room 176 at (5,25), without Flash on 0.4.35 the trip to (5,21) reported Need Flash, stayed put and kept the mask. On 0.4.22 and 0.4.35 with Flash, reached (5,21) with the map visible, exited to Route 31 (565,270) where flag 2419 cleared, then returned to (5,21) with a second use of Flash.
- On b188fb3 travel to the Route 45 side (123) with Flash and Rock Smash but no Surf reported Path Blocked. The normal search visited 12,581 cells in a diagnostic run. A separate run with Surf found a route after 742 cells. Check a hypothetical Surf crossing to a direct cave exit before distant field obstacles, without crossing into unrelated maps. All searches still share the 24,000-cell limit. No action from a hypothetical path can execute.
- With no Surf on 0.4.22 and 0.4.35, the trip used Flash, reported Need Surf and stayed at (5,25). With Surf but no badge 3 on 0.4.35, Need Badge. With both requirements on both hosts, one Flash followed by Surf at (17,5) took the player to (6,57) in room 123 with the light retained. On 0.4.35 the detail map still identified the missing field moves for the Route 34 Nugget and Route 32 Shell Bell. Adapter coverage includes a blocked opposite shore, an unrelated detour and a story lock.

## Detail map pickups across field obstacles

- At fda5846, the Route 34 local detail map recognized the Nugget but the pickup button immediately showed Path Blocked even when Surf and badge 3 were present. The item permission check discarded every return from pickupRoute after the first.
- Preserve the missing-route reason and the field approach. Validate pickup access before leaving the detail map. Keep ordinary item and NPC routes on the native interaction path. The adapter test rejects a revoked pickup before accepting a new tap.
- Desktop US HeartGold with disposable teams and Repel. Opened the local detail preview, centered it on the marker and sent touch presses to the marker and pickup button. On both 0.4.22 and 0.4.35 the Route 34 Nugget and Route 32 Shell Bell each went from zero to one in the bag after one respective field action and the native dialogue. On 0.4.35 the same taps without the move reported Need Surf and Need Rock Smash, respectively, with zero movement and zero items added. No mod errors.

## Route 34 Nugget across the water

- On Q2 868611f the Route 34 Explorer showed Items 0/2. Nugget, Go Pick Up returned Path Blocked at (367,417). Reproduced on desktop 0.4.35. When no other route to a live ground item succeeds, try Surf within the remaining search budget. Respect the partner restrictions. A nearby shore alone does not trigger a hint.
- Desktop US HeartGold with a disposable copy. The first Surf run met a level 19 Tentacool despite Repel. For a deterministic route check used a level 60 lead with Repel, move 57 and badge 3. On 0.4.22 and 0.4.35 the pickup invoked Surf once and reached (364,437) beside the Nugget at (364,438). Advanced the dialogue, bag count for item 92 changed from 0 to 1. No mod errors. With no Surf both hosts kept the player at (367,417) and reported Need Surf. Without badge 3 on 0.4.35, Need Badge. No field actions on these negative runs. Tests also cover an inaccessible target and story flag 2401.

## Route 32 Shell Bell behind Rock Smash

- Desktop US HeartGold, disposable slot, player staged at (470,439) on map 36 with Repel. Rock at (471,439), item at (475,439). On 1d467a1 the local Explorer pickup failed immediately even with move 249 and the badge. A separate exact trip to (472,439) with the move or badge missing exhausted the outdoor search and reported Path Blocked.
- When the native route fails for a validated live pickup, plan to a cardinal neighbour on the same map. Recheck the live object before requesting its interaction. Reserve up to 192 cells of the existing 24,000-cell budget for a nearby missing field action. Only a successful hypothetical route earns a requirement hint.
- On both 0.4.22 and 0.4.35, tapped the Shell Bell marker and pickup button with Rock Smash staged in the lead and badge 0 present. Advanced the game dialogue. One field action, final position (474,439), one Shell Bell (253), pickup gone, zero mod errors. Without the move both exact and pickup trips reported Need Rock Smash on both hosts. With only badge 0 removed both trips on 0.4.35 reported Need Badge. All six negative runs stayed at the start with the rock intact and zero field actions. Adapter test also removes the item during approach.

## Route 34 to Azalea through Ilex Forest

- On Q2 4a69d5c, selected Azalea Town from the region map, Plan Trip, Running, Flee and Start. The character stayed on Route 34 with Path Blocked. On desktop 0.4.35 the same party had HM01 in the Bag and badge slot 1 but neither team member knew Cut. The trip failed after 223 updates. Adding Cut started movement after 68 updates.
- After exhausting normal walking paths, test only missing Cut or Rock Smash obstacles encountered during the search, one move at a time. Report a missing skill or badge only if that change yields a path. Diagnostic legs never execute. Keep the 24,000-cell limit shared across all attempts. Other obstructions still return Path Blocked.
- On 0.4.22 and 0.4.35 the unchanged team got Need Cut after 288 updates without moving. With Cut and the badge removed in memory, 0.4.35 showed Need Badge. Unit checks also cover eggs, Rock Smash, an unrelated object and a dead end behind an obstacle.
- In separate desktop profiles with Cut, a level 60 lead and Repel, both hosts ran from (367,417) through maps 171, 117, 100 and 74. One Cut action at (16,61) and Arrived at (392,462) with zero mod errors. No map drag. On 0.4.35 the entry captures show both gate interiors, forest and town terrain.

## Duplicate calendar summaries after a cold start

- On Q2 d07f702 page 9 and 10 of the drawer showed the same Route 36 summary five times after successive starts. On desktop 0.4.35 restarting the same disposable profile produced two cards for Arthur, Bug-Catching Contest and Haircut Brothers.
- For Game4 remember the local date and sorted open event IDs in save-scoped mod storage only when the summary is displayed. The host clock also uses the local date. An unchanged summary stays suppressed even after its card is swiped away. Existing history is left intact. The first launch after upgrading can still show one summary.
- Cold started the same profile twice on 0.4.22 and 0.4.35. Both retained one card. On 0.4.35 swiped the summary away in Explorer and restarted with zero cards and no calendar dot. In a separate copy staged Arthur's completion flag 0xB1. The updated summary showed the contest and one more event. On 0.4.22 changed only the stored receipt date to the previous Thursday. The same three events generated a new summary. All runs had zero mod errors.
- Unit checks cover a dropped card, player replacement before display, different sort order, changed event identity at constant count and a new date.

## Notification drawer and unread dots across restarts

- On 298aae4, displayed four synthetic silent Party cards in an isolated US HeartGold save on 0.4.35. Pulled down over Explorer, checked page two, swiped the latest card a short distance, then dismissed it with a longer swipe. The drawer returned to page one. Swiping up returned to Explorer. After a cold restart three unread entries remained on disk but the Party dot was missing. Also observed the missing dot with a mixed Calendar and Party history on 0.4.22 and 0.4.35.
- Rebuild app dots from unread displayed records when binding the save. Do not replay cards, restore callbacks or enqueue sounds. No changes to the storage format. Dot-only notices without a history entry still belong to the current session.
- Repeated the four-card test on both hosts. After restarting, Party had its dot and the deleted card stayed gone. Tapping the first remaining entry opened Party, closed the drawer and marked all three read. A second cold restart retained three read records without the dot. Zero mod errors. With the same prior save on 0.4.35 the default Home Party widget now visibly carries the red dot. Tapping it opened Party and cleared the dot. Both Home captures on 0.4.35 started with no queued or active card.

## Redirecting an interaction after battle

- On Q2 8562113 the night patrol test succeeded with single dialogue taps. Repeated taps during the return to Explorer also produced a Path Blocked message and stopped the player. The precise timing on Android was not recorded.
- Reproduced on desktop 0.4.35. After the same battle an immediate touch was ignored during the transition. A later tap inside the trees stopped the player at (363,401) with no TM63. A tap to the left redirected the player to (361,404).
- Keep the current Gear interaction when the local terrain planner finds no destination for a replacement tap. The warning still describes the rejected tap. Retested the tree on 0.4.22 and 0.4.35 with simulated lower-screen input. Both retained the route, reached (371,390), completed script 7048 and received one TM63. The open path on 0.4.35 still redirected to (361,404) without triggering a pickup. No mod errors. Unit checks also exclude native paths and a swapped player.

## Route 34 night patrol interrupting TM63

- On Q2 0e715d1 with 0.4.35, opened Achievements via My Gear and selected Route 34, Items, TM63, Go Pick Up. Policeman Keith interrupted the walk. Won via lower-screen battle controls. The trainer counter increased but the player stayed in place. Reproduced on desktop at (363,404) with zero TM63.
- Game4 clears the last interaction route on sight, before the battle starts. Preserve a Gear-owned request at script 3739 and require the matching trainer, battle return, completed script and victory flag before normal target revalidation. Leave native routes and explicit interactions with that trainer alone.
- Desktop 0.4.22 and 0.4.35 with a staged strong lead and Repel, same night patrol. After winning, the walk resumed to (371,390), script 7048 completed and item 390 went from zero to one with zero mod errors. In a separate 0.4.35 run one frame of left input after script 3739 cancelled the request and moved to (362,404) without picking up the TM.

## Blackthorn exchange, saved receipt and live offer refresh

- On 919b1b4 in the Blackthorn east house, opened the Explorer trade details for Dodrio and used Game4 Storage.move while the page remained visible to simulate swapping the only female Dragonair with a male. On both desktop hosts the live offer was closed but the card still read Ready after 340 updates. Returning the female left the list empty until a forced redraw.
- Check the existing offer key at the DS poll. Drop stale Explorer data and cached stamp widgets on a change and repaint the affected open view. No new map, party or storage scan. Verified 0.4.22 and 0.4.35 at 180 and 340 updates in both directions. Each 327 by 163 lower panel crop matched a forced repaint pixel for pixel after the fix. All eight comparisons differed before it. This simulates a party change with the page open, not simultaneous PC and Explorer input.
- End to end on both hosts in disposable profiles, starting in house 290. Added level 35 Dragonair using Game4 identity and party helpers, male in slot three and female in slot four. Verified the starting save. Tapped the NPC via Explorer, advanced the dialogue and accepted. Sliding between the two native party rows left the picker open. Choosing the male in a separate run left both Pokémon and the offer intact. Choosing the female ran the trade film on separate screens. Slot three stayed Dragonair, slot four became level 35 Dodrio and flag 208 and Pokédex ownership were set.
- Wrote the traded profile, cold-started a new process and checked both team slots, caught data, the offer and the recorded Stamp Book row. A repeat visit opened dialogue with no new trade prompt, picker or film. Zero mod errors. Gameplay checks used the USA ROM and simulated lower-screen touch on PC.

## App availability and NPC trade eligibility, HeartGold USA

- On the 574e2f2 build with Recomp 0.4.22 and 0.4.35 the runtime catalog exposed 17 entries including Store and Settings. Only the Hoenn PokéNav was hidden. Installed missing packages in disposable profiles and called the Home launcher for each entry, resetting to Home between calls. All reached the expected pages with zero mod errors. Silph Connect stayed offline. Separately observed Goals load Route 34 without touch in about 1.1 and 1.2 seconds respectively on this desktop.
- Enabled full discovery in disposable profiles. Swapped a male Dragonair with a female Dragonair using Game4 Storage.move while leaving party species, health category, held item, friendship bracket and box occupancy unchanged. On both hosts the live Blackthorn trade became ready but Dodrio stayed marked Later in the Stamp Book. Similarly, staging contact 38 on 0.4.35 after making Jasmine visible and setting flag 194 left the Olivine trade stale.
- Include gender and registration of contacts 33 and 38 in the existing quarter-second offer checks. Verified both hosts against the live offer and the cached achievement row in three scenarios. Blackthorn followed the swap and its reversal. Olivine followed registration and removal. Diglett's Cave on Thursday with Bonsly and the NPC visible also followed registration and removal. All six sessions showed Later, Ready, Later with zero mod errors. Fast reopening before the next party poll also worked on 0.4.35. NPC visibility and contacts were staged in memory. This checks offer presentation, not completion of the trades.

## Protected moves and Android battle resume, 574e2f2

- All six isolated desktop profiles used the 271 files from the packaged mod. For each of 0.4.22 and 0.4.35, staged a Bibarel with Surf, Strength, Whirlpool and Waterfall. Opened the Gear Bag with its machine pocket selected, then used touch to teach Cut (HM01) or Protect (TM17) in separate sessions. A slide across the question left it open. Each of the four rows refused replacement without opening a confirmation. Cancelled and confirmed giving up. The machine count stayed at one, all four move IDs were unchanged and the team picker closed with zero mod errors.
- On both hosts staged the same four HMs on a test Cyndaquil close to level 19 to exercise the separate battle picker. This deliberately synthetic moveset tests protection independently of learnability. Used Surf in a trainer battle and advanced both stat windows. All four attempts to replace an HM produced native notice 60. Dismissed each notice, went back, selected the fifth row to decline the new move and returned to the next battle question with the original moves and zero mod errors.
- Thor Q2 0.4.35, wireless ADB touch, existing Route 34 slot. Resumed in Explorer and walked into a wild level 10 Drowzee encounter. Sent the game to Home with the battle Bag open and restored the same process. Opened Potion and repeated Home during a hold on the Egg. The first target stayed selected. A fresh tap selected the Egg and backing out left six Potions.
- Repeated Home during a hold on Ember. After resume the upper display still showed the battle and the lower display showed 25/25 PP. A fresh tap used Ember. The next Fight menu showed 24/25. Hypnosis produced matching SLP indicators above and in Gear Party. Escaped to the detailed map and opened Wild. Left the test app in the background without saving. This covers same-process Android resume, not process eviction or physical disconnection.

## Explorer recovery and interrupted travel, HeartGold USA

- On 146739a, simulated a single failure binding a 256-square depth target in the running 0.4.35 desktop game on Route 34. Even 20 redraws left the schematic view. This reproduces a failure mode, not a diagnosis of the original device incident.
- Evict the failed texture and request one retry on the existing terrain poll. On 0.4.22 and 0.4.35 the detailed view returned at (367,417) without panning. Twenty further redraws did not rebind the terrain targets. A persistent failure on 0.4.35 stopped after two attempts and retained the fallback.
- In disposable profiles enabled Gear cards, visited Goldenrod and Repel. With trainers marked defeated, touched through Plan Trip and injected one fault on entering Goldenrod. Both hosts reached map 76 (361,383). The final 327 by 209 map crop on 0.4.35 matched a clean run pixel for pixel.
- Repeated on 0.4.35 with live trainers and a boosted lead. The night patrol interrupted at (363,404). Selected Fight and move one by touch, advanced text and observed automatic continuation, the injected city draw failure, recovery and arrival with zero mod errors.

## Mail recipients, held letters and Aprijuice, HeartGold USA

- On 51e8b94 with 0.4.35 the native Mailbox gave a test letter to Rattata after a slip from (124,29) to (132,29) starting on Cyndaquil. Taking a held letter and declining Send to PC opened a second question. Sliding from No (220,116) to Yes (220,108) erased the letter and returned paper. The ordinary Bag Give picker already rejected the recipient slip.
- Match the PC application's Party picker and its selected record. Track direct Party errands as well as treatments opened from the Bag. In isolated profiles on 0.4.22 and 0.4.35 both slips now do nothing. Verified a new tap handed the original letter to Cyndaquil, and deliberate erasure in a separate run returned exactly one paper. Checked item replacement with Cheri and Chesto, including both inventory counts.
- Staged a juice stand serving and a second eligible Pokémon in memory. Before the fix a similar slide selected the second recipient, then crossing from Back to Drink applied the effect. On both hosts checked that the two gestures left both Pokémon unchanged. Changed the target with the native Down action during a press, checked release did not feed the new target, went back, picked Cyndaquil and applied juice to it alone. Followed the serving animation through the glass, glow and both messages on each host. Confirmed one successful callback, mood 0 to 30 and return to the idle local Explorer at (367,417) with zero mod errors.

## Nested Bag in Party and Berry Pots, HeartGold USA

- On dfa969a with Recomp 0.4.35, opened Give from the lead's held-item menu. A slip from (124,55) to (132,55) across the two columns gave Chesto Berry to Cyndaquil immediately. In Berry Pots, the same slip selected Chesto Berry for planting. The host forwards both touches to a Bag inside a different menu.
- Reuse the Bag hit test and keep the child panel or action list as the gesture owner. Tests cover a field menu, the direct Party menu and a PC application. They also replace the Bag and item under a stationary finger and leave and re-enter a slot.
- Desktop, isolated profiles on Recomp 0.4.22 and 0.4.35. Added two Cheri and two Chesto Berries. Called Gear's held-item command, tapped Give, selected the berry pocket through the host, repeated the slip and checked inventory and held item. A new tap gave exactly one Cheri Berry. In a separate run opened Berry Pots, selected pot one and Plant. Neither crossing the berry columns nor sliding into Use took an item. Tapping Use planted Cheri with one Cheri and two Chesto left. Zero mod errors.

## Photo Album and PC Mailbox touch, HeartGold USA

- Desktop companion, Recomp 0.4.35, disposable slot. Opened the native Photo Album with two temporary pictures. A seven-pixel slip from No (222,164) to Yes (222,157) deleted the first picture on 36f87b5.
- Match the original native Screen action row or Yes/No area and the identity of the list or prompt during each touch. Reject changes even when the finger returns. This covers the shared controls, not arbitrary game panels.
- On 0.4.22 and 0.4.35 a slide from View to Erase left the action list open. The same No-to-Yes slip left the prompt open and both pictures intact. Cancelled, viewed the first, turned to the second, returned and deliberately erased the first. One photo remained. Exited back to the game.
- On 0.4.35 filed a temporary letter, selected its plate and tested sliding between actions, drifting from No to Yes and cancelling. The mailbox retained one letter and the Bag had no paper. A fresh confirmation removed the letter and returned one paper. No profile writes requested. Adapter tests also replace the prompt and list during a stationary press.

## Gen 1–3 regression and HeartGold desktop follow-up, 36f87b5

- Repeated all 465 SDK cases on both 0.4.22 and 0.4.35. Each passed 465/465 including 222 GBA cases across FireRed, LeafGreen, Ruby, Sapphire and Emerald. The SDK matrix is separate from the HeartGold play tests. Used local imports only. Three unreadable Emerald Lavaridge atlas files were absent, so this run cannot establish their visual correctness.
- The first cached run passed 463/465 on each host. The same two failures reproduced on main on 0.4.35. The FireRed and LeafGreen registration test pressed Continue during fade-in and checked the callback before fade-out. Wait for native input, verify the exit phase and no early callback, and retain the single-callback and stale-touch checks after closure. Both now pass 1301/1301 runtime assertions. No host or production code changed.
- HeartGold US, 0.4.35, desktop companion. Staged a double KO during a trainer battle. Tapped Pidgey for slot one and Pikachu for slot two. The next command prompt had both replacements and zero mod errors. In a separate battle left Moves, Team, Bag and Potion targeting without taking a turn.
- With Embargo on the lead, Potion and Revive refused it and an ineligible teammate without spending an item or turn. Potion healed a reserve from 14 to 34 HP and Revive restored a fainted reserve to 20 HP. Each spent one item and took one turn in its own run. Used item IDs 17 and 28. An earlier probe with 24 did not select Revive and is excluded.
- Staged Pokégear cards. Opened Mom's phone entry, dragged off Cancel, then cancelled deliberately and selected Pokémon Music. Silph Connect used simulated peers and the real host profile check. The host refused link play with the loaded mod. The German peer card showed disabled Battle and Trade. A replaced invite ignored the stale press and accepted one fresh press in the mock client. No live peer connection or transfer.
- Phone Display, Chromium headless with simulated socket and frames. Passed layout, video deltas, 48 scaling and touch cases, 16 raster comparisons, fullscreen at DPR 1 and 3, DS/GBA/GB capability changes, multitouch, reconnect and a 70-second stream. The complete run took 95 seconds. Use emulated device metrics in fullscreen because Chromium rejects native window resizing there. Check fullscreen and exact viewport dimensions after each rotation. The runner now preserves earlier results and partial logs on browser timeout. Exercised both runner branches with a simulated timeout and success.

## Thor motion and host compatibility, Recomp 0.4.22 and 0.4.35

- On Q2 0.4.35, compared bf79673 with c3b0e59. Repeated eight alternating horizontal ADB swipes at 980 ms per swipe. Route 34 Gear presentations rose from 181 to 468 over 10.74 seconds and Goldenrod from 191 to 483 over 10.70 and 10.81 seconds respectively. Median Gear intervals fell from 50 ms to 16.7 ms in both places. No game interval exceeded 25 ms in those four samples. The separate journey sample included a 50 ms interval on the new build.
- Sampled both SurfaceFlinger latency rings once per second, deduplicated valid presentation timestamps and checked overlapping samples. Timing includes gesture gaps. This measures frames presented, not touch latency or unique rendered content.
- On c3b0e59, ran to Goldenrod, entered the Center and took the stairs. After the first round trip, repeated ten 1F/B1F round trips in 71 seconds. All 20 captured floor labels matched. After three seconds the map ROI matched the corresponding reference exactly 19 times and by 99.51% once. This does not exclude transient fallback graphics during loading.
- Recomp 0.4.20 rejected the entire API 3 manifest because it did not recognize HeartGold. Version 0.4.21 also lacks DS targets. The newer loader's all token excludes DS games. Set 0.4.22 as the minimum for this branch. The released Gen 1–3 v5.0.1 manifest is separate.
- Repeated the SDK run with src, tests and data from the tags. Before adding test fixtures, 0.4.35 passed 255/465 vs main 254/464. Supplied the SDK's own missing Gen 2 menu text and landmarks plus a Friday shop callback for the no-import Calendar case. No existing assertions removed. Both 0.4.22 and 0.4.35 now pass 277/465 cases. All 188 outstanding cases stop on missing Gen 3 cache data. Game tests on the Thor above used the original manifest range.

## Explorer drag input, Recomp 0.4.35

- Thor, bf79673. Sampled Android SurfaceFlinger presentation timestamps over eight alternating 980 ms swipes. The separate Gear surface had median 50 ms intervals on Route 34 and Goldenrod. The game surface held 16.67 ms median. Gear redraws on demand, so idle periods between swipes are included and its submission rate is not the game's frame rate.
- Poll the active Explorer map gesture on every rendered frame through the existing secondary screen input loop. Leave the normal 50 ms snapshot and theme schedule intact.
- Desktop US ROM, separate screen queue stub. Sent 46 moves, one per driver step. The queue emptied on 7 steps before and 46 after. Both ended with focus 32.25 and player (367,417). In combined mode recenter and a new walk to (367,414) worked without a stray step.
- Tagged Recomp 0.4.35 SDK, no external caches. Main 3e67ae9 passed 248/464, the candidate passed 249/465. All shared outcomes matched. The extra case is the DS adapter. Gen 3 passed 34 cases with 188 requiring GBA cache data. This comparison does not establish full regression coverage.

## Recomp 0.4.35 and the Day Care PC

- Verified the official Android APK checksum. With Gear 7ce15dd on the desktop host from the APK, opened and left all 17 available Home apps. Offline only. Staged Fly, badge and visited destination, flew from outside the Day Care and reached Goldenrod Department Store 2F at (12,7). Also checked single battle commands, double battle targeting, Geonet drag and zoom, PC markings, Goldenrod Center PC and Day Care Lady.
- On Thor Q2 0.4.35, tapped the Day Care door from Route 34, spoke to the Lady across the counter, declined and tapped the PC. The upper half reported Path Blocked. The base opened the PC.
- Desktop map 331. Both (1,6) and (1,7) have PC behavior 131. Route to the lower tile since the upper one cannot be reached from below. Both taps now open dialogue at (1,8) facing up. Rechecked the Goldenrod Center single PC tile and the Day Care Lady. Red and Crystal map motion, redraw, region gestures and Explorer sandbox passed.

## Box wallpapers and markings, Recomp 0.4.31

- Thor Q2 ad630c5. Repeated the same tap at (732,489) from the Goldenrod Center entrance. It opened the PC. Backgrounded the game at the selection menu, resumed in the same process, touched Switch Off and walked onto the adjacent floor. No save.
- Desktop, US ROM, disposable box records. Held Confirm on Gear, changed Forest to the next wallpaper with native Right, then released. The previous build applied wallpaper 1. In Marking, native A during a held confirmation committed the circle on release.
- Include the previewed wallpaper and pending mark bits in the touch comparison. Both old presses now leave the editor open with no change to the stored value. A fresh tap applied each choice. Adapter, core, Red and Crystal party and touch tests passed.
- Dragging to an occupied party slot left both teams intact. Dragging to the free third slot withdrew the first test Pokémon with held item 85. Deposit also moved a temporary party member to slot 30.

## Goldenrod Pokémon Center terminal, Recomp 0.4.31

- Thor Q2 85b0074. Ran from Route 34 via Plan Trip, panned and tapped the Goldenrod Center door. A tap high on the terminal reported Path Blocked. Tapping the base opened the PC. A swipe from Deposit to Move Pokémon stayed on the mode screen. Tapped Move Pokémon, Party and Egg. Sliding from Move to Release left the menu open. Tapping Summary showed the Egg memo. No save.
- Desktop US ROM, map 69. A monitor tap at (11,11) used to end at (12,11) without dialogue. Resolve solid backdrop 0x8080 directly above the PC tile (131, script 2010) as part of the terminal. Preserve independent events. Both monitor and base opened the PC from (11,13) facing up. The adjacent floor at (12,11) still accepted a walking target without opening the PC.
- DS adapter and core contracts passed. Red and Crystal map motion, redraw, region gestures and Explorer sandbox checks passed.

## Storage actions and held items, Recomp 0.4.31

- Thor Q2 e465cd0. Sliding from Pokémon to Bag and from Yes to No at the first save prompt left each panel unchanged. A deliberate No returned to play without saving.
- Desktop US ROM, two temporary boxed Pokémon. Sliding from Withdraw to Release opened the release prompt. A separate swipe between two items in the nested Bag gave the second item (239) to the selected Pokémon.
- Match the live storage grid, box, selection and record throughout the gesture. Use the existing Bag targets in the storage detail view. Slides now leave the list and Bag open. A deliberate Release followed by No kept both Pokémon. A separate tap assigned 239 to slot two and left 85 in slot one.
- Cancelled a drag, moved slot one to nine, transferred to box two, and moved a held item back and forth in Items mode. Red and Crystal Bag, party and touch guard suites passed. These storage checks used desktop touch events.

## Field menu and save prompts, Recomp 0.4.31

- Thor Q2 1f43861. Opened native Summary via the field menu on Route 34. Screens before and after the Cancel-to-SmokeScreen slide were pixel-identical. Deliberately swapped the first two moves and restored them, including their PP. Verified the Ribbons tab and Egg memo. No save on device.
- Desktop US ROM, synthetic companion touches. Sliding from Pokémon to Bag opened the Bag. Two slides from No to Yes passed both Save and Overwrite prompts. Replaced the write function with a counter in that reproduction. It counted one attempt.
- Bind field presses to their icon, registered shortcut, running shoes, close control or current confirmation target. Match each save response to the same live prompt and button throughout. Both slides now leave their prompt open. Cancelling leaves zero writes. In a separate disposable copy, two deliberate Yes taps wrote once, and reopening the slot returned map 331 (4,9). Original fixture checksum unchanged.
- Adapter checks cover changed cursor, Safari layout, text-to-question transitions, replacement prompts and drag reversals. Red and Crystal touch guard, companion and unified choice suites passed.

## Native Summary move order, Recomp 0.4.31

- In the desktop US ROM with ef999c5, selected Leer and Switch in native Summary. Sliding from Cancel to SmokeScreen committed the exchange. Compare the touched control, page, party slot and switch state from press to release, including a return to the original button after leaving it.
- Repeated with simulated lower-screen touches in Party, PC storage and the Battle Tower entry selector. Staged the initial Team and PC summaries directly and opened the Tower summary via its action menu. All three kept 43,108,52,98 during the slide. A tap changed the order to 108,43,52,98 and a second deliberate exchange restored the original order.
- Adapter checks cover tab and ribbon transitions, changing the source during a press and nested party panels. Red and Crystal party summary, legacy party and touch guard passed. No Gen 3 imported dataset available for unified_summary. GTS uses the same detail view but no online session was attempted.

## Field move confirmation and Bag pockets, Recomp 0.4.31

- On the US desktop host with the a33e52a APK files, opened all 17 available Home packages with the runtime launcher, then touched Back after the transition. Each returned Home without a mod error. Silph Connect stayed offline. This checks entry and exit only. The Hoenn-specific PokéNav is unavailable.
- The German Bag showed TM/HM, Mail and Battle Items. Cycle through all eight pockets and back, retaining HM01 as the inventory key behind the displayed VM01. Move names and descriptions still come from the cartridge.
- Temporary party with four moves. Using HM01 via Gear, sliding from No to Yes, from the second move to the first and from Cancel to Forget used to replace Leer with Cut without a deliberate confirmation. Check the original button and subject for the full gesture. The swipes now keep each screen open. Separate taps teach Cut (15), retain the other three moves and leave one HM01 in the Bag.
- Opened Game4 ForgetMove and MoveRelearner directly, including the tutor variant with Protect. Verified cancellation and cross-button slides at the list, question and nested replacement panel. No NPC fee or live Android teaching tested. Red and Crystal Bag and touch guard checks passed.

## Plain field choices and long script windows, Recomp 0.4.31

- Verified the previous cropped pin fix on Thor Q2 2847f8f. After running from Route 34 and repeating both pans, (555,814) reached Goldenrod Department Store 1F. Tapped the elevator attendant, chose 3F, exited beside the partner and took the escalator to 4F.
- Desktop US HeartGold with synthetic companion touches. Used Game4 script commands 64, 66 and 67 with the seven standard Union Room message IDs and values from bank 957. Previously a narrow native overlay. Each Gear row now returned the expected value (0–5, Cancel 99). This exercises the menu, not a linked session. Keep the native window for hints, questions, extra columns and balance boxes.
- A staged list of 19 move names using commands 65–67 exercised the host's eight-row window. Without scrolling, two upward swipes followed by a last-row tap returned option 8. With scrolling, swiped to the end, back to the beginning and to the end again on Pokégear and C-Gear Dark. Only the final tap returned option 19 (Fly). No naturally occurring 19-row NPC list verified.
- Adapter checks cover quick releases, reversals, cancellation, controller changes, horizontal movement and taps. Red and Crystal touch guard, unified choice and companion suites passed.

## Cropped entrance pins, Recomp 0.4.31

- Thor Q2 a76344b, Route 34. Tapping the Day-Care Lady opened dialogue. Sliding between No and Yes did nothing. No declined. Planned a run to Goldenrod, panned twice and tapped the visible shop icon at (555,814). The map recentered without entering the store. A further pan made the entrance work. Tapping the escalator led to 2F. Verified the clerk menu, slide cancellation, Buy and Sell panels, both Cancel buttons and See ya. No purchases or saves.
- Desktop reproduction at (361,383) on map 76. The tap at y=163 passed the viewport check but a second check rejected the door at y=175 below the edge at 170. Resolve the visible target directly to map coordinates. The same tap now reaches map 191 at (12,11).

## Script lists at the Mart and Day Care, Recomp 0.4.31

- The Goldenrod 2F clerk showed the native green BUY / SELL / SEE YA! menu even in German. Map Game4 button lists with two through eight entries to the Gear choice view. Preserve the two-column ordering and empty lower-left slot in odd grids. Hold buttons at their final positions from frame one. The host still performs each selection. Keep the native view for scroll lists, unsupported control codes or labels too wide to fit.
- Desktop USA ROM with temporary positions and synthetic companion touches. Selected the 2F clerk through the player marker and detail map. Sliding from Buy to Sell did nothing. Buy and Sell opened their respective native inventory screens, Cancel returned to the Gear list and the third button ended the conversation. Money stayed at 6000.
- Through the Day-Care Lady, checked the native position byte between name and level. The displayed choices retained both fields. With two temporary deposits, selected Ditto, slid across the fee prompt and confirmed separately. Money changed from 2000 to 1900 only on confirmation. Ditto joined the party and Rattata stayed.
- Injected button lists of sizes 2 through 8 in a separate in-game session and verified all 35 touch results with Game4 callbacks. Both unused half-rows ignored taps. This exercises the geometry with synthetic labels, not every story script. Red and Crystal choice, touch guard and companion checks passed.

## Script questions and indoor counter framing, Recomp 0.4.31

- The green DS field menu covered Gear as soon as the Day-Care Lady started speaking, although Game4 was still printing and no choice was available. Render the ordinary dimmed Gear page until the last page finishes. Show the translated Gear choice screen for two-button field script questions. Pass touches through the existing page and button guards into Game4's own choice logic. Lists, battles and generic non-script prompts retain their own handlers.
- Started temporary desktop USA ROM sessions in German. Held a press over the end of printing and dragged No to Yes. Neither answered. No at the Day Care gave the farewell, Yes in dark C-Gear gave the one-party-member warning. No at the Center declined healing. Added checks for stale callbacks, leaving and returning to a button, the gap and both enlarged targets.
- At (10,17) in Cherrygrove Center the nurse's head was above the detail viewport. Opening the player marker near a downward indoor exit now frames four rows inside the mat, preserving the player, exit and subsequent manual pan. At the same position the head tap selected script 1 and opened the question.

## Current-room titles and westbound rail transfer, Recomp 0.4.31

- The atlas player marker bypassed the entrance title formatter. On German C-Gear the detail header showed DEPARTMENT STOR… without the floor. Reused the Explorer title on the player marker and its detail view. Checked 6F KAUFHAUS and 1F POKÉMON-CENTER.
- The Day-Care name was cached before the translator was bound. Supply it during adapter construction and update the two cached labels on a language change. Checked English → German → English in place, then started a fresh German session with the temporary player inside. From Map, tapped the player and Detail, then the lady's hair and the action button. Reached (3,7) facing the counter and saw her greeting (script 9501). No mod errors.
- Separately on the preceding travel build, staged the Pass, restored power, both atlas sheets and room visits. Started at Saffron station, opened the Goldenrod detail view by driver, tapped the Department Store, stairs and 2F clerk and used Running and Fast with Magnet Train enabled. Followed maps 59 → 400 → 520 → 198 → 197 → 76 → 191 → 192. The clerk opened the welcome dialogue at (21,7). Desktop USA ROM, simulated touch.

## Fly and walk to a building floor, Recomp 0.4.31

- Desktop USA ROM. On Route 34 with Fly, the badge and Goldenrod landing staged, selected Fly + Walk to (12,7) on 2F in the departure screen. The old search walked the whole way. Rooms have no matching flight marker.
- Trace reciprocal fixed doors through at most 16 building maps to a single exterior map. Use the exterior for the flight lookup and as a walking search hint, keeping the real destination and collision checks. Fall back to the ordinary search for ambiguous exits. Require a walk from the unlocked landing before flying.
- Reached 2F via the Goldenrod landing (352,369) from Route 34 and from inside the Day Care after walking outside. Separate touch test from Goldenrod through the detail maps to the 2F clerk at (23,7) ended facing right at (21,7) with the welcome dialogue.
- Measured the walking planner directly from Route 34 to (17,5) on 6F. Coroutine yields per search fell from 84 to 62 for the same 119 path nodes including the origin. From Goldenrod the counts were 67 and 49 for 67 nodes. These counts measure search work, not frame rate.

## Travel detail through the Goldenrod Department Store, Recomp 0.4.31

- Desktop USA ROM, temporary placement in Goldenrod (359,371), floor visit flags staged in memory. Opened the detail map from Gear Map with the driver. Before the fix, direct door and landing touches worked, but tapping (14,6) above the landing returned PATH BLOCKED and both floor titles lost their suffix.
- Reused the Explorer building and stair hit areas on blocked artwork, preserving walkable cells and marker priority. Resolve against the isolated preview world, then require a fixed destination and normal map access. Use the same Center and shop pins, exit arrows, stair icons and floor prefixes.
- Touched (365,366), (14,6) and (12,7), then Go and Start. Walked 76 → 191 → 192 and reached (12,7) with zero mod errors in English and German. Without staged visits the facade returned VISIT FIRST on map 76. Red and Crystal walking, location preview, Explorer sandbox, region gestures and touch guard checks passed.

## Side of the escalator sprite, Recomp 0.4.31

- Verified the installed Q2 APK against 73c75ad by SHA-256. Via wireless ADB, tapped the Day-Care facade and exit, walked into Goldenrod from Route 34, panned north and tapped the shop icon. Reached 6F and returned to 1F via Explorer. At 4.1 seconds between taps, the second tap did not change floors. A separate capture at that delay showed the arrival animation still running.
- On 6F the tap at (849,479) walked to (17,5) next to the escalator. (880,509) took the stairs. Replayed the former coordinates on desktop with the 20-pixel side margin and 5x scale. Before the fix reached (17,5), afterwards reached 5F at (12,7). A tap on the adjacent walkable tile still reached (19,6) on 6F.
- Extend the hit area to the second column on the blocked side only. Scanned 496 map overviews and matched 62 right and 12 left extensions. The ordinary Gen 3 extent and precise targets are unchanged. The extension was tested on desktop after the Thor run.

## Rapid Explorer presses after walking through a warp, Recomp 0.4.31

- Recorded a second 2F escalator press while Game4 was idle. A brief DS busy/active switch had restarted the 250 ms quiet interval with 240 ms left. Gear blocked that press until release and stayed at (19,7).
- Count quiet time from the previous release for the first new terrain press after a touch walk through a warp. Require the current rendered overview and an idle host. A held press keeps its old epoch. The ordinary guard remains for menus, signs, the player, animations and additional fingers.
- In the desktop USA ROM, tapped up through all six Goldenrod floors and back down without the extra settling delay. All ten transitions succeeded, including four taps with 217–240 ms remaining. In a separate run held the touch on 1F, moved right via keyboard and released on 2F. Stayed at (19,7) with no walk queued.
- Red and Crystal SDK guard, companion and walking checks passed. The added guard tests use simulated HeartGold state. No change to the shared quiet interval.

## Escalator touch area and floor titles, Recomp 0.4.31

- Tapping the upper right edge of the Goldenrod 1F escalator at desktop (876.54,362.33) previously walked to (14,5) on the same floor. Use the existing Gen 3 escalator hit area on blocked cells above enabled Game4 stair tiles 106 and 107. Precise taps and ordinary doors keep their original handling.
- In the USA desktop ROM, the same tap reached 2F at (19,7). Repeated through 6F and returned via the opposite escalators to 1F. Checked all ten map transitions and the Explorer floor titles. An early run missed a rapid tap on 5F. The standard touch guard can still be active after the player stops moving. The successful run waited for the controls to settle between taps.
- In German C-Gear Dark, went from the Cherrygrove Center to B1F and back. Scanned 496 overviews against host warp coordinates and matched 50 type 106 and 24 type 107 entrances. Red and Crystal SDK walking, location previews and Explorer sandbox checks passed. Compared against the Emerald walking test in source only. No Thor check for these changes.

## Directional exit arrows, Recomp 0.4.31

- The Day-Care mat worked by touch but displayed the generic warp icon. Read active directional exits once from World:leadsOut on the current overview. Ordinary arrival warps retain their icons.
- Desktop USA ROM, temporary indoor starting points. Tapped the left and right arrows on separate visits to gate 97 and reached Violet (511,269) and Route 31 (518,269). Tapped the down arrow inside the Day-Care and reached Route 34 (368,411). Verified the rendered arrows in screenshots.
- Scanned 496 available overviews against the host warp lists. Matched 114 left, 109 right, 84 up and 413 down entries. This compares marker coordinates and directions only. Adapter tests include a cropped origin, a scripted exit, an automatic warp, a sign, a different map and Gen 5.

## Explorer building shortcuts, Recomp 0.4.31

- In Cherrygrove the Center facade gave PATH BLOCKED at (560,394). HeartGold lacked the outdoor entrance data used by the shared Explorer markers. Supply fixed doors once per overview, convert the cropped map origin, and redirect facade hits on blocked tiles only. Keep the route name for remote travel and show the local building type inside.
- Desktop USA ROM with temporary starting positions and simulated input. Tapped the Center and Mart pins and reached maps 69 and 68. Tapped the Goldenrod Department Store pin and reached map 191. Tapping the sidewalk below the Center stopped outside at (564,392). In German C-Gear Dark, tapped the Violet Gym facade and Cherrygrove Center pin and checked the Arena and Pokémon-Center titles.
- Compared fixed entrances on outdoor overviews to the ROM warp lists. Matched 24 Centers and 16 Marts or department stores. This checks coordinates and classification, not pathfinding at every entrance. No Thor run for this change.
- Red and Crystal SDK walking, Explorer sandbox, native map and retained painting checks passed. Added a missing bitmap Œ for the existing French egg odds text uncovered in the locale checks.

## Thor battle controls and Day-Care label, Recomp 0.4.31

- Verified the installed Q2 APK against 5c59283 by SHA-256. Injected touches on the Thor second display via wireless ADB. Tapped Route 34 grass in Explorer and encountered a level 10 Abra. Return swipes over Fight and Ember were ignored. Tapped Fight, Bag and Party, scrolled the Bag to Cancel and returned from Party. The upper display retained the battlefield throughout selection. Run restored the detailed Explorer without panning.
- Entered the Day-Care through Explorer, tapped the lady and advanced to Yes/No. Declined. The building incorrectly displayed Route 34 because the ROM section is shared. Use the existing localized Day-Care name for ROUTE_34_DAYCARE only. On desktop the label changed to Day-Care and tapping the lady still reached script 9501. Adapter tests check the separate outdoor and indoor labels.
- On PC with 500ae03, staged trainer doubles in Gear and Full Gear. Return swipes across command, move, opponent and ally targets left the first slot uncommitted. A separate tap queued Thunder against the second foe and passed control to the ally. The device run predates the Info and room label fixes.

## Opponent info selection, Recomp 0.4.31

- In Info mode, a swipe from Gastly to Cyndaquil and back opened Gastly. The command guard had no targets for the information screen. Share hit testing with the picker and check the actual occupant of each enemy slot before opening a page.
- Selected Info mode in a temporary PC session. In a staged trainer double battle, the swipes between opponents, from Profile to Weak, and from Weak to Resist left the current page unchanged. Tapped Gastly, opened its profile, backed out, selected Cyndaquil and checked Ground, Rock and Water on the weakness page. Returned to the opponent list on turn zero.
- USA ROM with synthetic touches. Adapter checks include an empty slot, a replacement foe, compact layouts and the gap between the two cards. No physical input or live opponent swap in this run.

## Battle commands after a return swipe, Recomp 0.4.31

- The dispatcher compared only the endpoints. In a double battle, swiping off and back opened Fight, chose Thunder and queued it against the second foe. In a separate C-Gear Dark trainer battle the same gesture closed Party, chose the recent Potion and spent it on the lead.
- Track the original command, actor, move or recipient during motion. Cancel tap dispatch after leaving the target or drifting eight pixels in the 160-wide input space. Keep vertical swipes for paging.
- Repeated on desktop with the USA ROM and staged parties. A swipe across the target row and a separate swipe to the ally and back both left the target picker open. A fresh tap queued Thunder against foe two and passed control to the partner. The Potion swipe retained nine Potions, 18 HP and turn zero. An intentional tap left eight, 38 HP and turn one.
- The upper screen kept the battlefield at the checked command, move, target, Bag and Party selections. Paged through 40 Bag entries including Cancel and back without spending a turn. Red and Crystal SDK touch guard, companion, battle modes, standard battle, auto battle screen and Bag checks passed. Synthetic desktop input, no physical Thor test.

## Explorer and journey mode controls, Recomp 0.4.31

- In the Route 34 Explorer a return swipe opened the location options, opened the mode picker and then changed Walking to Running. Keep ownership through release but cancel the choice if a touch crosses controls, leaves the screen or travels 12 logical pixels.
- PC USA ROM, synthetic touches. Rechecked all three swipes and intentional changes. The player stayed at (367,417). During a separate run toward Route 35, a swipe from Walking to Running and back left Running selected. Deliberate taps switched to Walking and back to Running.
- Red and Crystal SDK guard checks passed for local options and active trips, including movement within one row and a small accepted drift. The packaged atlas fix also passed the eastbound train test with both running and fast text selected via touch. No hardware input in this pass.

## Atlas actions, Day Care and round trips, Recomp 0.4.31

- A swipe from Go Talk to Back and back again on the detail map opened the departure menu from Route 34. Inside the Day Care it immediately walked from (4,9) to (3,7) and started script 9501. Cancel a control press when the finger leaves its target or travels 12 logical pixels. Keep the existing six-pixel drag threshold for panning the map.
- On both screens the swipe now leaves the selected lady visible. A deliberate tap still walked to the counter and spoke to her. The remote run also entered the door and checked Start with the same swipe. Adapter checks include leaving the viewport, a short drift and panning.
- Baseline USA desktop ROM with simulated touches and temporary progress. Crossed Route 34 to Goldenrod and back three times. Both terrain views were detailed at rest. Planned a run via Goldenrod and gate 101 to Route 35 (358,316), then back to Route 34 (358,384). Used Repel and marked Route 35 visited.
- With both regions unlocked, power restored and a Pass, started at each station door. Selected the opposite city and toggled rail off and on. Both train trips reached the correct city and exited the station. The first eastbound run set fast text directly. The westbound run selected Run and Fast by touch. No physical Thor test.
- Red and Crystal SDK walking, region gestures, map interactions, touch guards and companion suites passed. With ROM text and flags supplied by the local fixtures the previously incomplete Crystal Bag runtime comparison also passed 709 checks. These are logic tests, not visual comparisons.

## GTS, Wi-Fi Club and Plaza panels, Recomp 0.4.31

- Offline PC fixtures using the USA ROM and native draw, question and choice methods. Built the panels directly without opening a terminal. The former GTS display duplicated the prompt instead of showing the lobby above. GTS, Club and Plaza all accepted a No-to-Yes swipe. All three now keep the prompt open and accept an intentional No.
- Checked the GTS menu with a local hit-test callback. Sliding from Exit to Deposit did nothing. Seek returned index 2. A three-row native choice also rejected the slide and accepted the second row. Adapter tests replace the Club visitor during a touch.
- Plaza discards stylus events in dual mode. Render its scene above and mirror active choices and messages below. Pass taps through the native single-view input path. Scrolled an eight-row fixture down, up and down, then selected row seven. Sliding onto the toy did nothing. Tapping the toy invoked the local button animation.
- No network, linked players, actual offer, search, trade or shared toy event. Plaza fixtures have no 3D stage. Physical Thor input remains unverified.

## Game Corner Voltorb Flip, Recomp 0.4.31

- Desktop USA ROM, opened the native field panel directly with a temporary player. Sliding from Quit to Play started a round, moving between memo icons added another mark and sliding between two cards flipped the second. All three gestures now leave the original state unchanged. Verified deliberate selection, marking, closing the memo and revealing a card.
- A held touch accelerated 24 characters in 24 frames. Releasing over the newly appeared Yes did not quit. Sliding No to Yes also kept the prompt open. Tapping No returned to the board.
- In a second round the driver located a 2 in the dealt board and tapped it. Quit and Yes credited exactly two coins. Returned to the menu after the reveal and exited with two coins still in memory. No save, physical Thor or complete level progression test.
- DS adapter checks include switching the selected card, replacing the board, moving off and back, and changing the prompt during a touch. Red and Crystal touch guard, companion and unified choice cases passed.

## League credits, Recomp 0.4.31

- The credits duplicated two stacked half-size views on both displays. Split the Hall of Fame draw call only. The native update still owns saving and restarting.
- Desktop USA ROM, isolated native credits with a waiting coroutine in place of progression. First viewing ignored a synthetic tap. Advanced the scene to its first screen swap and checked the player above and staff names below. On repeat viewing a tap skipped to The End with the lower screen black, and a second tap started the exit.
- No persistent save, actual restart, full credits run or hardware test.

## Hall of Fame and League record boards, Recomp 0.4.31

- The PC showcase duplicated two miniature screens on each display. Full-size companion coordinates for team members, paging and Return missed their targets. Split the native screens and guard the selected team and control while a finger is down.
- Desktop USA ROM with two temporary Hall of Fame entries. Selected the second member, paged to the older team, viewed the sixth member (Zubat), returned to the latest team and closed the viewer. Sliding between members or from the page arrow to Return did nothing.
- League records now show the board overview above the native controls. Verified both boards, forward paging and wraparound. Sliding from Return to Delete Record used to enter deletion mode. The same swipe now stays in browse mode. Deliberately entering deletion mode and touching the player's own record produced the native refusal. The staged 52-win streak was unchanged.
- Direct menu entry with synthetic PC touches. No actual League victory, record mixing, persistent save changes or physical Thor test.

## Battle Frontier team selection, Recomp 0.4.31

- A companion swipe from Cancel to Confirm submitted slots 2, 1, 3. Now require the same button and entry order through release. Guard each party slot and action menu too. The lower screen keeps the native picker. The upper screen shows the chosen order, icons and held items, or the native summary when inspecting a member.
- PC with USA ROM and temporary party, directly entering the Frontier selector. Tested slides between slots, actions and both directions across Confirm and Cancel. All kept the selection open. Tapping Confirm returned the expected order. Opened and closed Summary. Verified incomplete teams, duplicate held items in the Tower, withdrawing and replacing a member, the Hall's level and same-species requirements, and the Castle/Arcade selector's duplicate-species warning. Checked teams of one through four and deliberate cancellation.
- Adapter tests include a changed order during a press. Red and Crystal party, summary and touch SDK cases passed. Tests cover the selection callback, not a full Frontier streak or physical Thor input.

## Ball Capsule preview, assignment and swapping, Recomp 0.4.31

- The earlier drag fix left a single-screen layout. Preview duplicated the animation on both displays, hiding the seal case. Split the editor using its native dual-screen drawing. Guard the editor buttons, action menu, team picker and Shift destinations against slides between choices.
- PC with the USA ROM and temporary Heart Seals. Started the editor directly, placed a seal and verified the animation above the dimmed case. Moved the seal after preview and saved the design. Assigned capsule 1 to Cyndaquil. Swapping with capsule 2 moved the design and its wearer together. Removed it and exited with two loose seals. Sliding between party actions, from Quit to Remove, or between Shift destinations triggered none of those actions.
- Red and Crystal party and touch fixture checks passed. Synthetic desktop input only. No physical Thor or save reload check.

## Native Pokédex swipes and search controls, Recomp 0.4.31

- The cover ignored swipes, lists jumped on release and the height sliders stayed at 0 and 152. Feed the original press and held companion position to the native Dex only on its draggable regions. Keep the final point for both scrollbar polls in a tick. Guard bottom buttons against sliding between actions or changing pages under a held finger.
- PC with the USA ROM and temporary records for all 493 species. Opened the Dex through FieldMenu. Switched Johto and National while holding, pulled the cover open and shut, scrubbed the grid in both directions and reached the last search results page. Rattata's area list moved from index 0 to 12 and Unown's forms from 0 to 27. Visually checked Union Cave and the last Unown form.
- Height minimum and maximum moved to 39 and 77 in internal slider units. Crossing the handles or cancelling a drag restored the prior minimum. Accepting retained the range. Weight changed to 28 and 96, then Cancel restored 0 and 152. Sliding Cancel to OK or Reset previously applied or erased the filter. Both gestures now leave it alone. Tapping Reset cleared it.
- Adapter tests cover a complete swipe between ticks, input cancellation, active page changes, button slides and native stylus restoration. Red and Crystal native Dex, Pokédex page and touch suites passed with SDK fixtures. Physical Thor input remains unverified.

## Battle Frontier scratch cards and leader details, Recomp 0.4.31

- The companion delivered only the end of a rub. A four-row stroke uncovered 12 of 500 inner pixels, below the native 380-pixel threshold. Both screens showed the card. Route paired Frontier pages to separate canvases and feed bounded stroke samples to the native 30 Hz stylus reader. Game4 still decides which fields open and which prizes are awarded.
- Desktop, USA ROM, direct entry into ScratchCard with synthetic companion touches. Chose three cards. The first card opened fields 1, 2 and 3 with 475, 475 and 405 pixels exposed. A cancelled stroke on card 2 left a partial mark. Sliding No to Yes kept the prompt open. Tapping “No” resumed play. Tapping “Yes” advanced to a clean third card. Exiting returned three results and zero mod errors. The prize table appeared above the card.
- Opened the Frontier leaders page with three temporary offline entries. Selected TIM, paged to NICO, verified the upper profile against the lower selection, paged back and exited. No network service, real prize redemption, save reload or physical Thor input tested.

## Fly destination and Pokémon Center wall maps, Recomp 0.4.31

- Before the change both maps stayed at column 1 and selected the release cell. Forward the press to FlyMap, scroll its 24-column window in five-pixel steps and keep the original cursor in view. FlyMap replaces its upper preview image as the selected place changes. This image change no longer ends a drag.
- On PC with the USA ROM, opened each map directly with the full map temporarily unlocked. A simulated companion swipe moved both windows from column 1 to 8, holding the cursor at (17,9). With temporary visited flags, tapping Indigo Plateau opened Fly / Quit. Sliding from Quit to Fly left the question open. Tapping Quit dismissed it. Both maps closed with zero mod errors.
- Tests also cover small moves and Johto bounds. This checks map input only. It does not execute a flight or cover physical Thor input.

## Geonet globe, Recomp 0.4.31

- A diagonal swipe on the companion zoomed without changing either angle. Feed held coordinates into Geonet's stylus callback and suppress tap-to-zoom once a drag reaches four pixels. Keep the two corner buttons release-driven.
- PC, USA ROM, temporary unregistered profile, direct entry into Geonet. A simulated diagonal swipe changed both angles from (6720,31744) to (8930,-30137) without zoom. A tap zoomed and Quit returned to the unregistered visitor dialogue. No location was registered. No physical Thor test.
- Adapter tests cover a swipe between ticks, stationary release, cancellation and the Quit button.

## Ball Capsule seal dragging, Recomp 0.4.31

- On PC with the USA ROM, opened the native editor directly with three temporary Heart Seals. Dragging from the case to capsule 1 used to leave all three in the case. Forward the initial press and held companion coordinates to the editor. It still owns inventory, placement and saving.
- Synthetic companion touches placed a seal, moved it, cancelled a drag at the case, returned it to the case and placed it again. Sliding from No to Yes left the discard prompt open. Tapping No then OK stored one seal and left two in the case with zero mod errors. The test checked the design in memory, without reloading a save.
- Adapter checks cover between-tick release, cancellation including stacking order, rejected pickups and the discard prompt. Physical Thor input remains unverified.

## Dragging Pokémon and held items in PC storage, Recomp 0.4.31

- In Move Pokémon, dragging Rattata from slot 1 to 9 on the companion moved only the cursor. The host received a press at the release position. The adapter now passes occupied-slot presses to the native PC and feeds companion coordinates to that stylus until release. Game4 continues to validate and perform the move.
- Simulated a touch reset over slot 9. The Pokémon stayed in slot 1. Retried, changed boxes with both arrows, then dragged slot 9 to Box 2 in the tray. Rattata reached slot 31 with its Leaf Stone. In a full box, dragging between slots 1 and 30 swapped the two records and retained all 30. Move Items transferred the Leaf Stone between the first two Pokémon and back.
- Deposited the second party member into slot 30. A separate withdrawal onto the occupied second team slot left both boxed Pokémon intact. Dragging into the free third slot withdrew Rattata.
- A slide from No to Yes previously confirmed exiting storage. Now it leaves both the Exit and Release questions open. Tapping No dismissed the question and retained both test Pokémon. Adapter tests include a replaced question, a box change, same-tick release and cancellation. Red and Crystal storage, item PC and touch checks passed with local SDK fixtures.
- Used desktop LÖVE input with temporary records and opened each native PC mode from the driver. No persistent save changes or physical Thor tests.

## Pokédex evolution branches and forms, Recomp 0.4.31

- In a disposable USA slot staged both female Pichu forms, Pikachu and 250 friendship. Game4 Evolution.target returned species 25 only for regular Pichu. Gear previously offered Pikachu for both. The spiky-eared form now shares the normal record except for its empty evolution list. Opened the profile with a driver, then used simulated desktop touches to check the special form, switch to ordinary Pichu and back. The normal entry kept its friendship and Everstone conditions.
- Checked ordered target IDs against the seven cartridge slots and the native Pichu exception for 493 species, including 558 species/form combinations in total. Counted 246 base-species evolution records. This compares destinations, not actual execution of every method.
- Opened Nincada and tapped the next branch in German. Shedinja’s five conditions previously touched the separator and crossed the card border. Long lists now use smaller portraits with space for six lines. Shared Pokédex rendering tests check all six line bounds. DS adapter, core contracts, Red and Crystal Pokédex page and native Dex checks passed. No Android tests in this pass.

## Paging through a long battle Bag, Recomp 0.4.31

- In a staged trainer fight on PC, added supplies to obtain 39 battle items plus Cancel. With Repel set as the last field item, no shortcut was drawn, yet a swipe advanced the cursor by three instead of four. Swiping from the header or team strip also changed the cursor. The DS Bag now uses the visible row count and accepts vertical paging from the list area. The compact layout uses four rows regardless of the shortcut.
- With simulated Pokégear touches and Repel, the cursor advanced from 1 to 5 on the first list swipe. Every row appeared and tapping Cancel on the last page returned to commands without spending a turn. In C-Gear Dark with a Potion shortcut the stride was three. Reached Revival Herb, backed out to slot 39, reopened it and revived Rattata from 0 to 41 HP. Three herbs became two and the next turn showed Revival Herb x2 under Last Used.
- DS adapter and core contract checks passed. Red and Crystal touch, battle mode, automatic battle screen, standard battle and Bag test suites passed with SDK fixtures. Desktop LÖVE tests with temporary data and a C-Gear theme override.

## Battle Bag back control and team strip, Recomp 0.4.31

- In a staged trainer battle with simulated desktop touches, opened Fight, returned, opened Pokémon, returned, opened Bag, selected a recent Potion and backed out twice. The host reported its native lower screen hidden at every checkpoint. No turns elapsed, the lead retained 18 HP and the bag retained nine Potions.
- With the Bag open, tapping the team strip at (18,16) dismissed it. Sliding from the Bag icon area (32,54) onto Back (26,54) also dismissed it. The shared Pokégear and C-Gear input code now checks the translated header bounds. HeartGold also distinguishes Back from an empty area on touch-down and release. Both gestures kept the Bag open and (16,54) still closed it.
- DS adapter and core contract checks passed. Red and Crystal touch guard, companion touch, battle modes, standard battle, automatic battle screen and Bag suites passed. Crystal used the SDK ROM text fixtures to fill missing test strings. No physical Thor input in these runs.

## Touching a person across a doorway, Recomp 0.4.31

- In C-Gear Dark on Route 34, opened the town detail map with the driver, tapped the Day Care door and selected the lady behind the counter. Her body worked. A tap on her hair 0.17 tiles above her cell selected the ground instead. DS detail maps now accept the center two thirds of the bottom quarter of the cell above a person or gift NPC. Existing exact targets keep priority.
- Repeating the hair tap selected the lady. Go Talk and Start took the player through the door at (368,410) to (3,7), facing up, and opened script 9501. In Pokégear the center of the tile above still selected ground before the hair tap selected the lady. Adapter checks cover both detail scales, the side margin, signs and scenery. Red and Crystal map gestures, region interaction, motion, redraw, Explorer sandbox and walking suites passed.
- PC LÖVE simulated input with temporary saves, staged visits and starting positions two tiles outside each door. C-Gear Dark used a theme override. These runs begin at the town detail map and do not test physical Android input.

## Inspecting scenery from the map, Recomp 0.4.31

- On PC with temporary save data, staged player positions and simulated LÖVE touches, tapping the Goldenrod bicycle at (2,7) originally ended at (2,6) with no text. In Elm’s lab, tapping (8,10) left the player facing right at (8,11) with no text.
- The Explorer now faces left at (3,7) and opens the bicycle description. In the lab it faces up at (8,11) and opens the book. The bicycle also worked in OG at 3x via a theme override and through Check on the local Pokégear detail map.
- Exact taps can target scripted scenery without permanent markers. Adapter checks cover hidden pickups, out-of-bounds coordinates, invalid scripts, changed targets and matching a target on arrival. With the packaged 9bce6b8 build on PC, tapped each door in the town detail map, selected the bicycle or book, confirmed Check and started the trip. Both trips entered the building and opened the same texts at the same positions as local taps. Red and Crystal map gestures, region interaction, motion, redraw, Explorer sandbox and walking suites passed.

## Talking to the walking partner, Recomp 0.4.31

- On Route 34 Cyndaquil stood at (368,417) while the player stood at (369,417). The original Explorer had no partner marker and tapping that cell swapped their positions. The field stores the follower separately from ordinary world objects. The walking map now draws its field sprite and uses the host’s talk action for a stationary adjacent partner.
- With Pokégear, C-Gear Dark and OG at 3x, tapping Cyndaquil turned the player left and opened a single native conversation without moving. Separate north and south runs opened conversations facing down and up. When the partner is immediately north, the player locator moves below the player. The sprites can overlap as in the field. Tapping past the partner reached (367,417) without talking. A touch on the lower display advanced the dialogue and returned to the map.
- Hiding the follower or substituting a duplicate party record during a held touch caused neither movement nor conversation. Adapter tests cover all four directions, hidden and replaced actors, movement, party changes and a mocked alternate appearance. Desktop LÖVE simulated input with temporary test data. Red and Crystal map motion, redraw, sandbox and walking suites passed.

## Large terrain overviews and city transition, Recomp 0.4.31

- Surveyed Game4 bounds for IDs 1–600. Four 96 by 96 maps exceeded the eight-cell cap. At compact 1x, National Park (regular and contest), Mt. Mortar 1F Back and Battle Frontier stayed schematic indefinitely. With the new code all four resolve without panning. Only a complete 3 by 3 view can reserve one extra 256 by 256 RGBA8 texture (256 KiB). Prepare at most two thumbnails per overview draw, waiting for adjacent models to avoid repeated partial renders.
- Tested via LÖVE on PC with a temporary save, staged map positions and a Modern Light theme override. Twenty forced redraws per settled overview needed no additional thumbnail clears. In National Park tapped from (48,48) to (46,48) and back at each of the three scales. All six destinations matched. Cycling back to 1x reused the same nine thumbnails.
- In the standard Pokégear Explorer, travelled from Route 34 to Goldenrod and inspected the last Route 34 step, first Goldenrod step and settled scene. The arch, buildings, fence and grass stayed detailed on this crossing. The full Explorer uses a fixed outdoor scale and a hold magnifier. No Android frame-time claim.
- The DS adapter test covers both resident and streamed 3 by 3 terrain and checks that a long one-row map still uses eight textures. Map motion, redraw, region gestures, region interaction, native map and Explorer sandbox checks passed with the Red and Crystal fixtures.

## Drawing, erasing and restoring Notes, Recomp 0.4.31

- Drew thin and thick horizontal lines with three samples each on Route 34. A vertical eraser gesture with a single intermediate move missed both lines. Undo then removed the last drawn line. With continuous segment checks the same gesture removed both, and one Undo returned both in order. Closed the drawing and restarted the desktop host. Both widths and all six points survived.
- Deleted a test note containing a line at y=81, created another, drew at y=119 and erased it. Restoring the first note and pressing Undo incorrectly added the second note’s line. After the fix the restored note undoes its own original line and stays empty.
- Desktop LÖVE simulated input. Notes model 48 checks, secondary touch integration 63 checks. The model covers taps, near misses, cancelled strokes and down/up-only input, which retains endpoint erasing without inferring the path. On a synthetic 32,768-point drawing, 500 non-intersecting eraser moves averaged 0.16 ms each on desktop LuaJIT. This excludes rendering and device input.

## Step counter and Shiny Hunt touch, Recomp 0.4.31

- In the desktop HeartGold test save a short slide from above Reset into the button cleared 4,321 steps. With the fix the same gesture kept 4,321 in Pokégear and C-Gear Dark. Checked the equivalent gesture through the OG Trainer screen as well. A fresh tap cleared the steps in all three layouts.
- In Shiny Hunt, sliding from minus to plus counted a roll and sliding from plus to Auto paused the hunt. Both gestures now preserve the count and Auto state. Deliberate plus, minus, pause and resume still work. Tested Pokégear and C-Gear Dark with simulated touch.
- Switched the adapter encounter period with the picker open during a press. The list refreshed and Rattata stayed active after release. A new tap selected Any Pokémon. Restored Rattata on the test save. Shared Home and Shiny Hunt tests cover the reset edge, rebuilt picker and adjacent counter buttons.

## Pokégear travel and touch, Recomp 0.4.31

- The Map tile still opens HeartGold’s map. Plan Trip beside the clock opens Gear’s regional map when the map card and area map are enabled and there is no incoming call.
- On PC with simulated touches and a temporary save, selected Goldenrod from Route 34, chose Run and reached map 76 at (361,383) with ARRIVED and zero mod errors. The test enabled the cards, marked Goldenrod visited and used Repel. Without the map card the same touch stayed on the grid.
- Sliding from Clock to Map used to open the DS menu. It now stays on the grid. A deliberate Map tap still opens the menu. Sliding from Cancel to Call kept Mom selected without calling. Tested the grid in Pokégear and C-Gear Dark.
- Red and Crystal region map, gesture and companion checks passed. Crystal Pokégear routing passed 56 checks with upstream clock and landmark fixtures. No physical touch or audio verification in this pass.

## Party actions, swap and held items, Recomp 0.4.31

- With three Cyndaquil at 44, 1 and 2 HP, tapping the gap at (54,89) used to open slot 1. Sliding from Stats to Swap then across two cards changed their order to 44,2,1. The gap and both slides now leave the current selection intact. A fresh tap moved slot 3 to the lead (2,1,44). Back from Swap now returns to Party instead of Home.
- Tested the Party app in Pokégear and C-Gear Dark on PC. The swap animation keeps all three rows and the held item label. A slide from Swap to Item did not open the native menu. Tapping Item selected the intended party member. With C-Gear the Miracle Seed moved to the lead with its holder. Take raised the bag count from one to two, and slot 2 kept its Cheri Berry. With Pokégear a slide from Give to Take changed nothing before the deliberate tap.
- Desktop LÖVE with temporary party records and simulated touch. Red and Crystal party tests now check the gap, crossing cards, switching actions and cancelling the swap.

## Party card edges and Field Kit drags, Recomp 0.4.31

- In a staged trainer battle, selected Baton Pass via Gear and tapped Totodile at (164,33) in the 240×216 layout. The previous build stayed in the forced party picker. Gear now accepts the full first row from y=32. The upper view continued to show the battlefield. In a separate double battle on 71e0361, staged both allies at zero HP. The forced picker rejected a fainted slot and an already active slot and sent out Pidgey and Pikachu.
- Opened Milk Drink and Softboiled through the tool handler with two injured recipients. A slide from x=115 to x≈125 previously healed the second recipient twice (2→10→18). After the fix both slides kept the picker open, and separate taps at y=33 healed the first recipient (1→9→17). The second remained at 2 HP.
- On Route 34 at (363,417), a slide from the Old Rod to the Good Rod started fishing with rod 2. Now it leaves the picker open. A fresh tap cast rod 1. All tests used PC touch events on a disposable profile.
- DS adapter and Red and Crystal battle modes, touch guard, companion touch, party summary and legacy party tests passed.

## Changing mode and taking over during a trip, Recomp 0.4.31

- With the same Day Care to Cianwood setup, started on Walking, opened the Mode picker during the walking search and touched Fly + Walk. Build 6299c23 resumed the old search and reported Path Blocked. Dropping that search on a change of flight policy now gives a landing at (187,370). Switching back from Fly + Walk to Walking inside the Day Care stayed inside and correctly reported Path Blocked with this team.
- With Mode open, simulated three frames of left input. Previously the player moved but the trip stayed active. Now the trip ends and the player steps from (4,9) to (3,9) without flying. This was PC input simulation.
- DS adapter checks cover both changes, including retaining the expected map transition and dropping the old onward path. The Red and Crystal walking and regional map suites passed 343 and 337 checks respectively. Emerald journey fixture could not start without the local GBA cache.

## Flying from indoors, Recomp 0.4.31

- In a disposable PC session, set Fly, the Storm Badge and a visited town flag. The driver opened the departure page, then used touch to choose the travel mode and depart. Previously the Day Care to Cianwood trip failed at (4,9) with Path Blocked. Fly and Both now leave via Route 34, fly to Cianwood and finish at (187,370). Without the badge the player stays indoors.
- With Goldenrod unlocked and Route 35 selected, the previous planner walked the whole way. The new planner exits the Day Care, flies to Goldenrod (352,369), walks through the gate and arrives on Route 35 (358,316). Game4 decides whether to permit takeoff outdoors.
- Replayed the Day Care Lady stale tap and fresh tap using the mod extracted from the d5421b4 APK in all six Gear designs. Each fresh tap opened her dialogue at (3,7). All runs used desktop input.

## Theme availability and Day Care touch, Recomp 0.4.31

- The Gear picker offers six Pokégear and C-Gear variants. On PC, the native HeartGold Recomp menu under Mods → Kanto Gear → Theme cycled through all 15 choices and returned to Pokégear Light. OG activates the classic layout. Earlier compact map tests overrode the theme getter.
- Selected OG through the native menu and opened the local map using the test driver. The Day-Care Lady appeared at all three zoom levels. Tapping at maximum zoom walked to (3,7) and opened the dialogue across the counter.
- On Pokégear Light and C-Gear Dark, simulated a change of NPC script between touch-down and release. Neither stale tap started a route. A fresh tap opened the dialogue in both cases. These checks used desktop touch events.

## Compact local map movement, Recomp 0.4.31

- The compact map previously handled zoom only. Use its painted transform for HeartGold walk targets and draw remaining steps over the terrain. Discard strokes crossing the zoom button, drags, stale views and taps outside the displayed map.
- On PC, touched the same Route 34 tile at all three zoom levels in Classic, Modern Light and Modern Dark. All nine round trips moved from (367,417) to (369,417) and back. The zoom button never issued a step. Sliding across its edge in either direction, dragging and tapping a blank margin did not move the player.
- Redirected while walking north. The camera shifted 12 logical pixels during the second touch. The player reached the original target (368,417). A tap deep in the trees displayed PATH BLOCKED and did not move. The next tap at the edge reached (371,418) and cleared the warning.
- These tests use desktop touch events. Compact designs retain page swipes. The larger Explorer provides panning, NPC portraits and the hold magnifier.

## Compact local map terrain, Recomp 0.4.31

- The classic, modern light and modern dark layouts drew the schematic grid even while HeartGold terrain was available. Draw the existing cached land pass inside the compact bounds, under the player, exits and items. Redraw the compact page when a pending model arrives. Leave the HGSS and C-Gear motion path unchanged.
- On PC, cycled the touch zoom button through all three levels on Route 34 in each compact layout. Staged entries to Goldenrod, Route 35 and Route 34 and hid the field models during the initial map draw. After restoring them, the modern light map and the HGSS Explorer each resolved at rest before any gesture. No more thumbnail bakes in the following 20 frames. The eight-cell budget still limits very large overviews.
- DS adapter and six map test suites passed for the Red and Crystal fixtures. For Crystal the runner must bind tests.fixture_data.gen2_engine_flags.order("crystal") before loading the mod. Without the binding, the host Pokegear failed on both the base revision and the change. Android performance remains unmeasured for compact layouts.

## Added battle items in Recomp 0.4.31

- In a disposable PC session, inserted eight test entries in the host item list and ID registry, based on items 55–62. On the second command of a double battle, the bag and recent item showed no warnings for the added X Attack under Embargo or at +6. The original had both warnings.
- Compare the registered item's base for default effects. Check scripted overrides and submit the item by its own ID. Replayed all eight entries alongside their originals. Guard Spec. stayed usable under Embargo, Mist blocked Guard Spec., Focus Energy blocked Dire Hit, and all six capped stats blocked their boosts. At +5 the second ally used one added X Attack and reached +6. No turn or item was spent on refusal.

## Native touch coordinates on a landscape handheld, Recomp 0.4.31

- Installed the signed Gear HG Q2 9ff74d0 update on AYN Thor over 0.4.23. Continued the Route 34 test save from the lower screen, tapped the Day Care door and then the lady behind the counter. Her conversation opened but repeated taps on Next did not advance it.
- Reproduced on desktop by selecting the host's fixed-display layout with 1920 × 1080 dimensions for dual-screen coordinate conversion. The old fixed vertical offset sent the Next tap to (738,1512), outside the viewport. The host supplied offsets of (512,96) in DS canvas units. Applying them sent the same gesture to (1698,972) and reached the deposit prompt. Normal desktop stacking was unaffected.
- Adapter checks cover the legacy three-value viewport, side-by-side with zero and fractional vertical offsets, a portrait dock and a detached lower screen.

## First catch during travel and Pokédex registration, Recomp 0.4.31

Desktop LÖVE, disposable Route 48 setup. Started the departure screen from a region detail preview. Selected the west bank at (89,339) by touch and started on the east side at (102,339). The bridge does not normally produce these encounters. The driver injected level 2 Pidgey at selected steps to check interruption and resumption.

- Automatic escape resumed the trip. Stop If Uncaught kept the command menu open on turn zero for an unknown Pidgey. Running by touch resumed the trip. A known Pidgey did not stop it. A separate game-screen tap at (102,341) replaced the trip.
- With Stop If Uncaught, caught the first Pidgey via the Last Used Master Ball. Previously the registration screen was black on Gear. Added the actual specimen picture, species, level and Continue. The button follows the native cry and fade. A tap at the lower edge advanced to the nickname prompt. Declining by touch returned to travel. On a second Pidgey two steps later, Gear escaped automatically and reached the original target. One ball spent and one team member added.
- Opened Game4’s native registration page with Cyndaquil on 0.4.23 and 0.4.31. HGSS, OG, C-Gear and Modern Light each closed once from the bottom strip of Continue. Tested stale release and cry/fade handling in the DS adapter suite. No device input used.

## Redirecting an Explorer walk from the game screen, Recomp 0.4.31 and 0.4.23

- Desktop LÖVE, scripted touches on both halves of the companion layout. Started on Route 34 at (367,417) with Repel active and tapped (367,412) in Explorer. During the first step, tapped (370,419) on the game screen. Before the fix on 0.4.31 the new marker appeared but Gear held its original direction, cancelled the new route and arrived at (367,412).
- Gear now releases its direction when Game4 starts following the goal of the live field tap. Both builds reached (370,419). In reverse order, both builds cleared the old upper marker on the Explorer tap and finished at (367,412). Neither route resumed after arrival.
- Independently tested two disposable 0.4.31 slots at the same Route 34 coordinates. Staged an indoor visit in slot 1, saved outside, opened the Day Care preview, then restarted and switched with Game4:changeSlot. Slot 2 opened Home without a route, preview or knowledge of the Day Care. Slot 1 retained the visit. Repeated both checks after a cold start. This exercises the save API, not the launcher or Android suspend.

## High-resolution DS menus, Recomp 0.4.31 and 0.4.23

Tested on desktop LÖVE with game.love extracted from the official v0.4.31 Android APK (checked against the published SHA-256 digest) and the existing 0.4.23 QA host. The unmodified Gear a7d91f9 crashed when speaking to the Day Care Lady and when hatching an egg on 0.4.31. Both failed when Game4 bound its shared high-resolution depth buffer to Gear’s 512 × 384 lower screen. The field and battle adapters now share one lower canvas and resize it to the host model scale when necessary.

- Tapped the Day Care Lady on the Explorer inside the building. In the party picker, changed the host high-resolution setting on, off and back on. Depth and lower screen both measured 1024 × 768, 512 × 384 and 1024 × 768. Sliding between slots did not deposit a Pokémon. A separate tap deposited Rattata.
- Both versions completed the deposit, three scripted hatches with swapped party order and gift egg, and the battle Elixir target selection with no mod errors.
- On 0.4.31 also walked to grass and back, panned and returned the map, used Rain Dance and inspected Thunder, and learned a move in a trainer battle. Sliding over the confirmation preserved all four moves. Back and reselect replaced only slot three.
- The earlier Thor run used a7d91f9 on 0.4.23. The 0.4.31 build still requires a device test.

## International breeding, Recomp 0.4.23

The desktop driver boarded Rattata and Ditto, staged egg availability, called the native collection and hatch routines and accelerated hatching and audio waits. Before the fix both eggs counted as one roll each. Gear now records mixed parent languages at collection using species, PID and IVs. The odds estimate allows five independent rolls per international egg, while the encounter count remains one. Older untracked eggs retain ordinary odds. No game probabilities change.

- Changed parent languages between collection and hatch in both directions. One international and one ordinary egg gave six rolls across two hatches, including a Gear data rebind.
- Swapped party order, hatched the ordinary egg first and then the international egg. A gift egg with mixed parents still boarded raised the total to seven rolls in three hatches. No pending keys or mod errors remained.

## Silph Connect presence and touch, Recomp 0.4.23

- Desktop HeartGold with local simulated lobby updates. Previously removing the first player during a held touch opened the next trainer's card. Now a changed player or action invalidates the tap. Seven entries became six and the page count changed from two to one. A new tap opened the intended card. Removing that trainer displayed the departed state. The German detail card now shows the reported location (Konnex-Klub), edition, status and avatar.
- Swapped two simulated incoming invitation IDs during a press. Zero replies on release and exactly one local callback on a fresh tap. No real account, connection, invitation, battle or trade. The native HeartGold profile check returned mods. The restrictions on online play remain in effect.
- 317 checks with the local relay including HeartGold presence, 174 Gen 1 runtime checks. 94 session checks passed with the matching older checkout. Its fake relay accepts XGEN 1 only and rejects the 0.4.23 host's XGEN 2 with bad_profile. No Gen 3 game session run because the imported GBA cache is unavailable.

## Exposed cliff edges, Recomp 0.4.23

- The southeast plateau on Route 48 ends above a lower river with no connecting face. Reuse its textured cliff top at untouched depth when baking the outdoor thumbnail. No new canvas or mesh load. Do not cover trees, bridges, props or water already drawn.
- Scanned 193 outdoor cells from map IDs 1–152 with neighboring models resident. Counting exact background-colored pixels in 256×256 renders, Route 48 model 75 went from 1,845 to zero. Total across all cells went from 103,074 to 59,490. This color count includes intentional voids and is not a count of bugs. The initial mesh draw count went from 9,933 to 10,058. Reusing the same thumbnails issued zero further mesh draws or bakes. This is a desktop rendering-work check, not a Thor FPS measurement.

## Southern outdoor borders and bridge height, Recomp 0.4.23

- Desktop LÖVE, HeartGold USA. A scan of 38 differing south-facing model pairs across outdoor map IDs 1–152 found projected geometry crossing all 38 borders. Route 48 was the deepest at 106 of 256 texture pixels. A detached preview can now load the southern overhang without making the neighboring map tappable. Same 120 ms throttle and eight-thumbnail limit. The live map uses the same overhang queue.
- Measured Route 48's bridge at height 208 above water at 168. Panning back from a solid cliff sampled zero. Detached outdoor previews prefer a nearby dry path and its top surface. The actual player's floor remains authoritative in live play. Compared seven detail maps at rest and after panning. The remaining southeast cliff gap was addressed in the subsequent check above. Desktop results do not establish device performance.
- Staged start (102,339) on Route 48. Explorer taps reached (96,339), (89,339) and (100,339) at height 208. In a separate run opened the region detail via driver, tapped local tile (25,19), Plan Trip and Start. Walking reached (89,339) with ARRIVED. No permanent save changes.

## Battle stat items, Recomp 0.4.23

- Desktop LÖVE trainer double. Queued Thunder on the second opponent, then opened the Bag for Totodile. Previously releasing Last Used after clearing Embargo spent X Attack. Ending Mist while holding Guard Spec. also consumed it. Both releases now leave three items and the second command open. Fresh taps raised only Totodile's Attack or set Mist to five turns.
- Staged Embargo, Mist, Focus Energy and stat limits. Checked the Bag model for all six X items, Dire Hit and Guard Spec. Embargo spared Guard Spec. and all eight showed No Effect at their respective limits. Lowering the six stages to five and clearing Focus Energy and Mist restored availability. Dire Hit gave focus only to Totodile. In six further runs with files extracted from APK 449388c, each X item raised the corresponding stage from five to six on the second ally only. A refusal at six spent nothing. See PC-Tests/stat57.log through stat62.log and checkBoost.py. Synthetic touches on PC, physical Thor still open.

## Battle PP items, Recomp 0.4.23

- Desktop LÖVE trainer fight with staged party and inventory. Swapped party slots while holding a touch over Tackle. Previously the Ether went to the replacement (11 to 21 PP). Gear now returns to the party with three Ethers and zero turns spent. A separate change to PP while holding the same row updated Psychic to 2/10 and disabled Tackle at 56/56. A new tap restored Psychic to 10/10.
- With three PP Ups, Tackle at 48/56 gained eight PP from Ether. Blizzard stayed at 1/5. Elixir previewed twelve PP total and restored both moves. Full moves were refused without cost. Both items also restored a fainted Rattata from 11 to 21 PP on Tackle. Controller confirmation with stale moves or party slots was exercised in adapter tests. Hardware controls remain unverified.

## Battle medicine targets, Recomp 0.4.23

- Desktop LÖVE, staged trainer fight, party and inventory. The same USE ITEM ON panel appeared for Potion and Revive. Now show the selected item and replace the type and EXP strip during targeting with the expected HP gain, status eligibility or reason for refusal. The item name comes from the USA game. German Gear labels include KP, Itemsperre and Keine Wirkung.
- A Potion on Totodile healed 14 to 34 HP. At 45/48 HP the preview changed to +3 and it healed to 48. Revive on Rattata restored 20/41 HP. Refusals for Embargo, a healthy target, a fainted Potion target, a Revive target with positive HP and an Egg spent no item or turn. Lifting a finger after Embargo cleared did nothing. A fresh tap healed the lead from 18 to 38.
- Antidote cleared bad poison but was refused for sleep. Full Restore cleared confusion at full health. The host still decides item effects. No HP estimate is inferred for PP items or custom item effects. Simulated touches and four theme settings. Physical input still open.

## Battle Bag throw restrictions and Last Used, Recomp 0.4.23

- Desktop LÖVE, wild Rattata and trainer Gastly, staged inventory and volatile states. The host supplied 100% for a Master Ball even behind a Substitute, out of sight or with all six party and 540 box slots occupied. Actual attempts were rejected. Trainer battles listed the balls with no explanation until tapped.
- Check the same restrictions before showing odds and again on selection. Show the translated reason on Ball rows and the recent Ball. Preserve other items and the raw odds. In the normal fight, Last Used showed a Poké Ball at 33.7%. Disabling odds hid both estimates. The trainer case was exercised in four themes.
- A blocked tap on either entry spent no Ball or turn. Held a touch while clearing Substitute. The header reverted to Bag, both estimates returned, and release left two Master Balls and seven Poké Balls. Separate fresh taps spent exactly one Master Ball or one Poké Ball. These tests cover the throw, not the capture result.
- DS adapter, core contracts, 79 battle extension checks and six Gen 1 modkit suites passed with local fixtures. Android touch and inventory changes on a physical device remain open.

## Mart purchases and sales, Recomp 0.4.23

- Desktop LÖVE, opened the actual Mart.new and Mart.sell menus directly on separate test sessions with 6000 and six Potions each. Before the fix a swipe between items opened the release target in both menus. At the purchase counter slides could also change the quantity, proceed to payment and confirm it.
- Repeating the gestures after the fix left each step open. Deliberately buying two Potions resulted in 5400 and eight. Selling two in the other session resulted in 6300 and four. Cancelling quantity and declining the offer each preserved 6000 and six on both paths. Waited for the host to finish printing before answering.
- Switched from the first six items to the next page via directional input while holding a touch. Releasing left the list open. A fresh tap selected item 22. Previous and Next worked by touch. In the native field Bag, sliding across tabs, items and actions left each screen unchanged. Tapping Toss and cancelling kept the stack. Physical Thor input is outstanding.

## Field Bag quantity and Last Used, Recomp 0.4.23

- Desktop LÖVE, staged inventory on a separate save. Gear's toss action on six Potions used to accept slides between arrows, Cancel and Toss, and No and Yes. Dismissing the notice then left four. The same slides now leave the current step open. Deliberate taps removed exactly two. With 121 Potions the individual arrows produced 101, 111 and 112. Cancel and declining the next confirmation both retained 121.
- The direct Bag's image masked its item-use counter. Previously the Gear shortcut stayed empty after healing. With the fix, using one of nine Potions showed Last Used with eight. Touching the row and healing the second team member raised it from 1 to 21 HP and left seven. Targeting a healthy member and cancelling retained eight in a separate run. Consuming the only Potion hid the shortcut.
- DS adapter tests also cover two-digit controls, a changed quantity and a replaced prompt. Gen 1 Bag runtime passed 655 checks using local modkit fixtures with the 0.4.23 host. Gen 2 comparison incomplete due to missing native engine flags and ROM text. Device input still needs live validation.

## Field Bag target selection, Recomp 0.4.23

- Desktop LÖVE, staged two injured team members and opened the native Potion picker with Bag.useOne. Sliding from slot one to two used a Potion on slot two. Direct Bag panels can be image assets. Follow the actual party picker for both direct and nested menus.
- Repeated the gesture. Both stayed at 1 HP and all nine Potions remained. Tapping the first slot raised only its HP to 21 and left eight Potions. Direct and nested Bag routing also have adapter tests.

## Day Care field choices, Recomp 0.4.23

- Desktop LÖVE, staged team and Day Care contents. Tapping the lady in Explorer walked to (3,7) across the counter on map 331. Before this change, sliding No to Yes opened team selection and sliding between slots deposited Rattata.
- Both gestures now keep the selection open. Tapping slot two deposited Rattata. Cancelling kept all three team members. With two in care, sliding between names kept the list open. Tapping Ditto and sliding over its fee left 2000. Confirming once left 1900, Ditto in the team and Rattata in care.
- Staged Game4 controls for five and eight buttons, a ten-entry list and a compact confirmation. Swipes did nothing and taps selected the intended entry. These controls were tested separately from the Day Care script. Physical Thor touch remains unverified.

## Battle touch confirmation and move learning, Recomp 0.4.23

- Desktop LÖVE, staged Cyndaquil 45 EXP below level 19 with Psychic, Blizzard, Tackle and Swift. Tapped Psychic to defeat Gastly, then advanced both stat pages. Previously sliding between answers accepted the release target. Sliding across the move list chose Blizzard, and sliding from Back to Forget actually replaced it with Flame Wheel.
- Track the native button and subject from press to release, including intermediate movement. Reuse Game4's hit regions for its two-answer prompts and panels. The evolution scene uses different button bounds. Controller actions and native drag controls stay separate.
- Repeating the three slides kept each screen open and left all moves untouched. Tapped Blizzard, backed out, then deliberately replaced Tackle with Flame Wheel. A separate run cancelled from the list and confirmed giving up the move. Both reached the next trainer question after one turn. Also opened the native Bag and party panels directly. Sliding across pockets, items, switch choices or their Back buttons did not commit commands. Direct taps worked. Unit tests cover a changed question or move, a dismissed warning, leaving and returning to a button, and evolution choices. Device gestures remain unverified.

## Full Gear battle experience bars, Recomp 0.4.23

- HeartGold's battle snapshot omitted active EXP progress. The Full Gear layout already supported bars, as in Gen 3. Read the player's native growth curve and the same displayed gauge as Game4 during an EXP award. Keep the two player slots independent in doubles and skip NPC partners and opponents. Level 100 uses the full bar convention of the Gear party page.
- Desktop LÖVE, staged trainer fights with temporary moves. Knocked out Gastly by touch with Psychic for 285 EXP. Tested with and without a level change. Starting 45 EXP below level 19, advanced through both stat pages and declined a new move by touch. The visible bar began at 94.2%, restarted at level 19 with 46/46 HP and reached 27.1% before the next opponent. The party record already held the final value during the second animation. The lower display samples the gauge at Gear's usual refresh interval.
- In a paired battle staged different experience totals on the two allies. Full Gear showed 34.7% and 69.5% before and after the first command, with neither opponent given a bar. Unit checks also cover the NPC partner slot, the cap and missing growth data. Thor timing and input remain unverified.

## Battle HP and status timing, Recomp 0.4.23

- Desktop LÖVE, staged trainer fights with temporary moves. After a tap on Psychic, BattleAPI already returned zero while Gastly's box still showed 32 HP. The first opponent ball was grey before the hit. Read Game4 Animation.hp and Animation.status while the engine holds back a change. Apply to the copied active rows, including battler IDs 0–3. Leave game records and command permissions untouched.
- Repeated the knockout and checked the first ball stayed red before the bar drained, then grey. Recover showed 12 before rising to 34. Thunder Wave delayed PAR until the host showed paralysis. A double Blizzard test compared fresh snapshots with both opponents' animated bars. The normal companion refresh interval can lag the field by a few HP or briefly retain an older status. No increase to the refresh rate.
- Unit checks include a missing ally slot, simultaneous healing and damage, and a pending status. The tests use PC touch events and do not measure Android timing.

## Trainer battle team strip, Recomp 0.4.23

- Desktop LÖVE, HeartGold USA. The shared team strip showed one opposing ball for a paired trainer with two active and two reserve Pokémon. Game4 keeps the combined party on the trainer. Project alive and status markers only, then overlay the displayed battlers by party index as in the other generations.
- Used the host's single and paired trainer battles with staged party members. Checked three and four opponent markers, including on the move picker. Injected poison, sleep, burn and a fainted reserve. Native foe switches moved poison and burn to the correct reserve slots. A wild level 10 Rattata retained the name and level banner.
- Staged Psychic and reduced Gastly to 1 HP. Tapped Fight and Psychic. After the knockout the free switch prompt appeared below the battlefield. On Zubat's entry the first ball remained fainted with two healthy slots. In another paired battle, staged Encore on both allies. Tapping Fight queued Blizzard for the first, then advanced one turn on the second. These checks do not measure Thor input.

## Repel expiry during the approach to a sign, Recomp 0.4.23

- Desktop LÖVE on Route 34. With one step of Repel left, the map preview sign walk lost the destination at (371,424). Preserve the Gear request only for Game4's expiry script 2022 and automatic text modes. Check for completion and replan against the live object. Preserve travel text speed when handing off to Game4. Leave manual dialogue alone.
- Fast and Read Along both reached (366,411), opened the Day Care sign and had 82 steps of a single replacement Repel left. Travel with Fast and Repel selected worked with manual Explorer preferences. In manual mode the original expiry message stayed open. Injected directional input during Read Along cancelled the pending request. Regular Explorer and journey walks to (371,424) with four steps left at the start also renewed correctly.
- Staged inventory, position and Repel duration. The real expiry script ran. No device input or timing was measured.

## Repel timing for Explorer and travel, Recomp 0.4.23

- Desktop LÖVE, staged Route 34 position (371,418) and three Repels. Tapped (371,424) in Explorer and repeated with the journey API using travel Repel while Explorer was manual. Logged inventory at the host's encounter check. Suppressed random rolls on unprotected steps to compare the paths.
- Before the fix Explorer used Repel on dry ground at z=421, including when stopped there. The journey spent one when the driver blocked Game4:walk at that same edge. Now neither interruption spends an item. Both uninterrupted runs first spend one at z=422 and reach z=424 with 97 steps left.
- Tapped the first grass tile as the destination itself. Repel left 99 steps, manual left the stock unchanged. Cancellation and the blocked step were injected by the driver, not physical button tests.

## Repel on the final approach to interactions, Recomp 0.4.23

- Game4 controls walking after a Gear sign, item or actor route takes over. Check the actual landing in world.stepped before Game4 counts the step and checks encounters. Require the tracked goal, player, map and matching local origin. Native routes remain unchanged.
- Desktop LÖVE, staged Route 34 start (371,425) and three added Repels. Tapped the Day Care sign in the map preview. Before the fix all three grass tiles were unprotected. Afterward the preview spent nothing, the first landing had 99 steps left and the sign dialogue opened with 81. A dry route, manual setting and already active Repel spent nothing. Random rolls were suppressed when unprotected for these inventory comparisons.
- In separate runs injected the same level 2 Pidgey on the first landing against a level 18 lead. Both mode reached the sign with one Repel spent. Manual mode entered battle. These checks cover desktop input only.

## Interrupted interactions on Route 34, Recomp 0.4.23

- A sign tap handed control to Game4's route follower. An encounter erased that destination, also preventing the chosen escape policy from running. Track Gear interaction goals separately from the native path. A wild battle pauses the request and its encounter options. Recheck the live target and ask Game4 for a fresh path after returning. Drop a pending request on manual control, including during the return fade, a different player, changed map or failed target validation. Native taps, lift rides and scripted battles are outside this retry.
- Desktop LÖVE, staged starting positions and injected wild encounters on the first step of actual walks. Tapped the Day Care sign, the man outside, and the same sign from the map preview. Each interaction reached native dialogue after escaping. Repeated with two consecutive Pidgey encounters. The trip API also retained Flee on final approach despite manual Explorer preferences. With Stop if Uncaught on, Ditto stayed at the first command without spending a turn.
- Simulated left input during the fade. Previously the player continued toward the sign. Now the player stayed at (370,418). Changing the man's script during battle prevented the interaction. The map preview refused the Nugget across the fence and reached its pickup dialogue from the accessible side after a battle. The tests did not save progress or verify Android timing.

## Per-target accuracy in doubles, Recomp 0.4.23

- Double battle command cards keep base accuracy until a move is chosen. The target picker then shows current accuracy per battler next to any target-specific power. It refreshes when accuracy changes independently from HP and type. Field weather checks all battlers, including partners. Same disclosure, hook and uncertain turn-order restrictions as singles.
- Desktop LÖVE used Game4:contest with trainers 1 and 2, staged moves and a temporary second party member. Raised the second foe's evasion by two stages. Tapped Thunder, checked 42% and 70% for the two foes and 70% for the partner, then tapped the first row and confirmed the queued target was the second foe. Chose Blizzard with the second ally. Staging hail changed both estimates to 100%. Giving the partner Cloud Nine restored 42% and 70%. Confirming the group by touch advanced exactly one turn. The native lower menu stayed hidden on the upper screen for both selections.
- Checked Grass Knot power alongside accuracy in HGSS, C-Gear, Modern Light and Classic. With opponent details off neither number appeared. A temporarily airborne target showed 0%. Tests cover missing slots, a changed pending move and Micle boost preservation. Physical Thor input remains unverified.

## Accuracy on single battle cards, Recomp 0.4.23

- The older BattleAPI populates hitChance. Game4 supplied only base accuracy, so Thunder stayed at 70 even in rain. Use the host's targeting, weather, ability and held-item rules to estimate the current accuracy roll for aimed moves in singles. Do not execute random checks. The host can consume a Micle boost during this calculation, so give it a private copy of the volatile state.
- Desktop LÖVE on a disposable Route 34 save. Staged the player's moves, entered a wild battle and selected Rain Dance by touch. On the next turn Thunder changed from 70 to 100. Opened its details by touch with 100% shown and no extra turn. In a separate staged battle at accuracy stage −2, Thunder and Blizzard showed 42, Tackle 57, Swift 100. Sun lowered Thunder to 30. Hail raised Blizzard to 100. The Micle flag remained active after repeated previews. Against an airborne target Thunder showed 42 and the other three showed 0.
- The estimate is for the current state, before turn order, switches, immunity or protection. Keep base data for doubles, hidden opponent data, unhandled accuracy effects such as one-hit knockouts, uncertain Zoom Lens order, or mods that intercept accuracy or held items. Unit checks cover these guards and repeated previews. Android remains unverified.

## Transform and Hidden Power, Recomp 0.4.23

- In an isolated desktop battle, staged Transform on the lead and Hidden Power on a wild Rattata. Used simulated taps for Fight, Transform, Fight again and the copied Quick Attack. The battlefield remained visible above the move list. The four copied moves displayed 5/5 PP, then Quick Attack showed 4/5 after one use.
- With Partner Genes and Opponent Data enabled but Opponent Genes off, the card previously gave away the copied Hidden Power type and power (Dark, 70). Now it displays the same basic entry as undisclosed Hidden Power, without a calculated matchup. Enabling Opponent Genes restored the estimate. The host retains the user's original stats but no reliable source side, so all transformed users require the opponent settings for this calculation, including a possible ally copy.
- Unit checks cover all four combinations of Opponent Data and Opponent Genes and restoring the original user. No Android input or frame timing verified.

## Recovery after a transient model load failure, Recomp 0.4.23

- Desktop LÖVE, disposable save and staged positions. Made Scene.land throw once on model 38/5 in the detached Goldenrod preview. The missing section persisted without input, differing by 54,375 pixels in the map crop. With one retry after at least 480 ms, the crop matched the uninterrupted load without panning. This was fault injection, not evidence that the hardware encountered that exception.
- Kept the error active across 22 forced redraw cycles. Two calls total, with the schematic fallback retained. Unit tests cover the delay, permanent failure, leaving the viewport and loading a different cell during the delay.
- On the preceding build, panned Route 27 nine times each way using synthetic horizontal touch gestures and cleared the pan focus. The map crop matched the starting view. Three round trips by touch between Route 34 (358,386) and Goldenrod (358,381) reached all six destinations. The three arrival crops on each side matched without a drag. These are desktop checks only.

## Side and corner overhangs, Recomp 0.4.23

- Desktop LÖVE isolated model comparisons on outdoor matrix 0 found changes in 21 of 150 horizontal pairs and 11 of 137 north or diagonal pairs. Maximum observed horizontal reach in the horizontal sample was 50 of 256 pixels. North neighbors reached 36 pixels vertically. Use seven tiles horizontally and five toward the north, retaining fourteen toward the south. The measured samples do not cover every map.
- On a copy of the Route 34 save, staged visited flags and shifted Goldenrod preview focus horizontally and back. The two 321 by 203 pixel map crops previously changed by 15 and 266 pixels. Both fully loaded first views now match their return views and the previous return views exactly. The control on map 29 stayed unchanged. Additional models can take extra refresh ticks. Device timings remain open.
- Regression tests cover replacing a queued edge when panning, staying inside the margins, corner loading and idle refreshes.

## Projected terrain at the lower map edge, Recomp 0.4.23

- In the detached Route 47 preview the bridge and cliff faces were missing before the first pan. Blackthorn also lost its lower cliffs. The southern model can project more than twelve tiles into the viewport. After visible models, Gear queues this strip within fourteen tiles, preserving the one-model-per-120-ms throttle and eight-thumbnail limit. Partial tiles reveal the underlying map while loading.
- Only thumbnails awaiting geometry from a newly loaded model are rebuilt. Placed-object changes still invalidate the cache. Added tests for loading order, throttling, unrelated models and diagonal props.
- Desktop LÖVE with isolated Route 34 save. Compared the 321 by 203 pixel map crop at rest, after shifting focus south, then back. Before the fix 19,226 pixels differed on Route 47 and 14,743 in Blackthorn. After loading, all three first views matched the previous return views exactly, including Goldenrod. One run counted 11, 8 and 14 thumbnail renders respectively across the three views, down from 21, 10 and 21. Loading order can affect these counts. This measures rendering work, not Android frame rate.
- Touch events moved the map south by 96 pixels and back. Explorer taps walked to (371,419) then (367,417). DS adapter and 72 Moments checks passed. The previous temporary Android signing key was unavailable, so the Q2 package has its own identity and data directory. Physical hardware remains unverified.

## Last Used for reusable field tools, Recomp 0.4.23

- Previously Bicycle, Dowsing Machine and the three Field Kit rods left Last Used empty. Native bag and registered actions now check the corresponding effect before remembering the tool. Field Kit and Home report successful manual uses separately. Automatic travel leaves the shortcut alone.
- On Route 34 used each rod and replayed Super Rod from the shortcut. Used Bicycle from the bag, registered slot and Home. Dismounted by touching Last Used. Checked registered Dowsing Machine, both encounter flutes and the GB Sounds setting toggling both ways. Tested state only for audio. Registered rod on dry land and locked bike refusals preserved Potion. Automatic cycling with Repel also preserved Potion.
- Holding Potion while using the registered bicycle previously dismounted on release. The Gear bag now validates the displayed item and command before committing the tap. Tested that change, sliding onto Last Used, sliding from Use to Register, and fresh taps.
- Desktop simulated inputs and isolated profiles with staged items. DS adapter and 72 Moments checks passed. Older compatibility suite 255/465 with unchanged failing cases. Android remains unverified.

## Last Used in the native field bag, Recomp 0.4.23

- Using Repel, trying Super Repel during its effect and discarding one Super Repel in the same visit put the discarded item in Gear's Last Used slot. Gear had only seen the later inventory snapshot. The use hook now observes the live stack until the native action or party picker ends. A player change invalidates the observation.
- With separate desktop profiles, used the native FieldMenu bag and controller actions, accelerated text and staged stacks. Last Used stayed on Repel after the refusal and discard, and after cancelling the Potion picker and discarding a Potion. A successful Potion healed 10 to 30 HP and correctly replaced Repel with Potion x5.
- Passed 26 shared recent-item checks, DS adapter checks including player change, and 72 Moments checks. The older compatibility suite passed 255/465 with the same failures as the baseline.

## Team, bag and Safari touch targets, Recomp 0.4.23

- A short slide from Pidgey to Pikachu in the double battle party panel queued a switch to Pikachu. Gear now checks the open panel, displayed slot and team member instead of the battle command underneath. PP item targets, bag rows, the recent item and Safari choices also participate. The bag hit test skips sprite generation.
- Staged a six-member team. Sliding both ways between the middle cards stayed in the picker. A fresh tap queued slot 3, then undo cleared it. In a separate wild battle, slid between two balls, scrolled the bag, selected Ether by controller and slid across recipients and moves. A deliberate Ember tap restored 1 to 11 PP, consuming exactly one Ether in one turn. In Safari a slide left 30 balls, then a targeted throw left 29.
- DS adapter checks include reversed party display order. Moments passed. The older compatibility suite retained the same 210 failing cases. Desktop tests use isolated saves and scripted touches.

## Move details and command touches, Recomp 0.4.23

- A short slide off the Surf detail arrow selected Surf. The DS gesture now compares the original command, move and acting Pokémon with the refreshed selection at release. The move grid and command buttons use the same hit tests for validation and dispatch.
- In both Gear layouts tested slides from details to move, move to details, between moves and across commands. A fresh tap opened Surf details, Back returned and selecting Surf opened linked targets. In a wild battle in Auto mode, a slide from Fight to Run stayed at turn zero. An intentional move advanced one turn, then Run returned to Explorer.
- Added DS regression checks including disabled details. Moments and DS adapter passed. Same 210 baseline failures in the older 465-case compatibility suite.

## Double battle target groups, Recomp 0.4.23

- Previously Surf highlighted a single opponent. Gear now follows the native targeting mode for both foes, all others, the whole field and the player's side. Back clears the highlights. A sole target has a confirmation heading.
- Reproduced a short slide from Gastly to Rattata queuing Tackle against the partner. In both Gear layouts, sliding between those rows now cancels in either direction. A deliberate partner tap, undo and a fresh foe tap succeeded. Changing moves by controller while holding a target also cancelled the old touch.
- In an isolated desktop trainer battle, checked native targeting for 467 move records in each command slot, including 53 linked groups per slot. Actually selected Surf for both allies by touch and observed three targets per use in one turn. Also tested two Baton Pass replacements. Teams, moves and HP were staged in memory. Advanced text by script.
- Reviewed all seven languages and two alternative themes. DS adapter, Moments and localization checks passed. The older compatibility suite still passed 255/465 with the same 210 failures as the baseline. Physical Thor input remains unverified.

## Phone disconnects and local recovery, Recomp 0.4.23

- The connection card covered the native HeartGold options, including the Video and Graphics values. The native Recomp pages now suppress it. In Phone mode a Kanto Gear row above Launcher switches to Combined / Auto. The label follows the native English Recomp menu. On Gear, changing a page, scrolling with the controller or sliding across option rows cancels a held tap.
- Simulated a phone server failure in isolated desktop profiles. Opened Recomp and a nested Speed page, returned by controller, switched mode and restarted the host. Verified persisted Combined / Auto, no phone status and no remaining recovery row. Tested local touch through More and Kanto Gear as well as closing the options and using the connection card.
- Chromium paired over loopback. Closed the browser with a finger on Leer, then paired a fresh viewer. Full Gear retained the move menu at turn zero. One new tap advanced exactly one turn. Ran away and returned to Route 34. Battle text advancement was scripted. Another run changed the selected options row mid-touch and confirmed the viewer remained connected until a fresh tap.
- DS adapter and 72 Moments checks passed. Physical inputs, Wi-Fi latency and Android lifecycle remain unverified.

## Phone / Browser DS controls, Recomp 0.4.23

- HeartGold reported GB controls because Game4 has no game.generation. Before the fix only the direction arrived in a test of L, R, X, Y and Left. Read the mod generation as a fallback and expose the four additional DS buttons as named sources. Group L/Y and X/R in the existing layout slots so R and Y work with two thumbs.
- Chromium paired to desktop HeartGold over loopback. The test harness restricted the listener to 127.0.0.1 and disabled address discovery. The real pairing worker, WebSocket, encoder, viewer and touch pipeline were active. Registered the Dowsing Machine and Bicycle temporarily. Verified X menu, B close, R+Y mount and dismount, Y radar, held stylus signal, touch Exit, portrait rotation and Left+B until disconnect. Both holds cleared.
- Reproduced inactive buttons immediately after fullscreen on the previous build. Refresh on dialog state change. Chromium checks passed including 12 DS buttons, R+Y, GB/GBA switching, custom layouts, 48 scaling cases, 16 composited raster comparisons and a 70-second fullscreen stream. Standalone phone protocol, DS adapter and 72 Moments checks passed. Older suite 255/465 with the same 210 failures as baseline. Physical devices and Wi-Fi latency unverified.

## Wonder Card album, Recomp 0.4.23

- Exit in the card options returned to the card. Only the native B button left the album. Added a localized Back button below the card face and reverse. Gift lists now check the row on press and release, including confirmation prompts.
- Seeded two temporary in-memory Wonder Cards from the host catalog. Switched cards both ways, flipped one over and back, opened Trash, dragged from No to Yes, verified that confirmation remained open, declined, closed options and returned to the title by touch. Repeated in German Classic. The test disabled writes and never contacted the gift service.
- DS adapter and 72 Moments checks passed. Physical inputs still unverified.

## HeartGold save menu on Gear, Recomp 0.4.23

- A tap intended for New Game loaded Route 34 when Continue was selected. Gear now displays the available native choices and dispatches the touched row only when both the row and the save menu are still current. The save warning and gift dialogs retain their native controls.
- Tested New Game, cancellation, Continue, display setup, Mystery Gift through route selection and back, and three slot changes near the lower button edge in temporary desktop profiles. Checked seven languages and three styles. Simulated a missing Dex and an unavailable save. Dragging between rows and holding through a notice did not confirm the next action.
- No save replacement, online gift or live Launcher exit. Physical taps on Thor remain unverified. Older suite 255/465 with the same 210 failures as baseline.

## Oak's introduction before the player save exists, Recomp 0.4.23

- Previously the player keyboard appeared on the upper screen in ABC order. The lower Gear screen showed the boot page. A tap there could still insert A. Split only the native intro menus and naming prompt while Gear is available. The opening, normal title and save choice retain their original presentation.
- After restarting the isolated desktop host, entered the native intro tutorial directly. Opened both help topics, paged through the control instructions and accepted the comprehension prompt. Simulated module takeover restored a single view. After reconnect, one tap advanced one page.
- Selected the female trainer, entered QY and declined the name. Returned through Oak to the male trainer. A finger pressed before Yes appeared could not accept it on release. Confirmed deliberately, used the keyboard, accepted and reached Oak's closing message. A separate run checked the seven-character limit. Another completed the introduction with QY and reached map 64 with Gear Home and no pending menu.
- Synthetic touches in a temporary profile. The tutorial entry skipped the save replacement screen. DS adapter and 72 Moments checks passed. Older suite 255/465 with the same 210 failures as baseline. Physical inputs still unverified.

## Touch keyboards in Notes, naming and storage, Recomp 0.4.23

- Notes previously entered lowercase äöü even with Shift enabled, and a held Y became Z if the layout changed before release. Tested QWERTY and QWERTZ in the same editor. Typed yzzyäöüßÄÖÜ, removed Ö via the cursor and reinserted it. Created a checked task with ÄÖÜ. Restarted the host, verified both strings and the Route 34 link, then edited the checked task.
- The HeartGold keyboard used ABC order regardless of Gear settings. Gear now reorders the standard Latin keys through the host's naming grid hook. Only the letter cells and one neighboring space move. The native keyboard still owns touch, directional input, character limits and acceptance.
- Switched layouts in a nickname, used the directional pad, both cases, a comma, a digit, both gender symbols, delete and OK. The eleventh character was ignored. Changed case with Select during a held tap. Simulated display takeover restored ABC order and reconnect restored QWERTY without accepting the pending key.
- Staged a Safari capture with successful shakes, accepted registration and named the caught Rattata AC. Renamed Box 1 through the storage menu using both layouts. These tests used temporary USA profiles and simulated input. Layout changes were injected via the option handler. No physical Thor test.
- Notes model 39/39, Notes touch integration 61/61, DS adapter and 72 Moments checks passed. Older suite 255/465 with the same 210 failures as baseline.

## Team widget and live attack details, Recomp 0.4.23

- Pressed Rattata in Team View on Home. Reordered slots 2 and 3 through WorldAPI before release. The old build opened Ditto. The updated widget refreshed the order, stayed on Home and opened Rattata on a fresh third-slot tap.
- Changed the temporary party in memory while reading Tackle. The detail still showed 35/35 at 3 PP and even stayed on Tackle after replacement with Surf. Rechecked at 3/35, 48/56 with three PP Ups, and 0/56. Replacing the move now returns to the list. A fresh tap showed Surf at 12/15.
- Used native Roster.replace during a held touch. Previously releasing selected Surf despite pressing Tackle. The new guard discards that release. Confirmed the next deliberate tap works. The adapter test mutates each of the four slots in place and verifies PP-only changes preserve the selection.
- Desktop USA test profiles, synthetic touches. DS adapter and 72 Moments checks passed. Older suite 255/465 with the same 210 failures as baseline. Physical inputs still unverified.

## Party actions during a reorder, Recomp 0.4.23

- Pressed Item on Rattata and reordered slots 2 and 3 via WorldAPI before release. The old menu targeted Ditto. Repeating while swapping to the lead put Ditto first. Gear now cancels the pending field action and refreshes the team on changes to party records, held items or egg status.
- Retried from the updated third slot. Take returned one Miracle Seed to the bag and Ditto retained its Cheri Berry. A fresh swap put Rattata first. Tested changing the held item and reordering between polls. Give reached Rattata via the native bag, which blocks WorldAPI reordering while open.
- Started a trainer fight with Rattata selected in the field app. Switched after the first knockout, took recoil damage, rejected a fainted slot and deployed Cyndaquil from the second battle row.
- Desktop USA temporary team and scripted touches. DS adapter and 72 Moments checks passed. Older suite 255/465 with the same 210 failures as baseline. Physical inputs still unverified.

## Milk Drink and Softboiled after party changes, Recomp 0.4.23

- Pressed Rattata in a Home widget, swapped party slots 2 and 3 through WorldAPI, then released. Both moves healed Ditto instead. The picker now retains the original party records in display order. Resolve both slots against live eligible pairs immediately before the host transfer.
- Repeated the swap during Milk Drink and between polls during Softboiled. Cyndaquil went from 44 to 36 HP. Rattata went from 1 to 9, Ditto stayed at 1. Repeated with two identical-looking Rattata and verified the original records. Swapped two donors in the Field Kit, went Back, picked Rattata and healed Ditto. Also moved both ends of a pending transfer between polls.
- Replaced a recipient with a copy, changed its HP, restored full HP or removed the donor's move in memory. Stale releases made no transfer. A fresh choice worked. A fainted recipient was absent and a 39/41 target cost exactly two HP.
- Desktop USA test profiles, temporary party and synthetic touches. Adapter checks include all six orders of three members. DS adapter and 72 Moments checks passed. Older full suite 255/465 with the same 210 failures as baseline. Physical inputs still unverified.

## Dig and Teleport confirmations, Recomp 0.4.23

- Previously a staged spawn change from Goldenrod to New Bark Town between taps sent the player to the new place without another confirmation. Show the ROM destination in the Field Kit and Home widget. Compare source map and destination map and tile on refresh and before use. Checked the German and English Gear interface on the USA ROM. Place names follow the ROM.
- Tested the Teleport widget with a stale destination, No and Yes. Reached Goldenrod at (352,369). Tested the Field Kit with a changed spawn, a change after finger down with the next poll delayed, leaving the page and a fresh confirmation to New Bark Town at (695,397).
- Changed the Dig exit from (367,417) to (368,417) on Route 34 while awaiting confirmation. Required another tap even though the route name matched. Confirmed the new tile and Explorer location. Also checked No and Yes from the Dig widget.
- Staged outside Union Cave and stepped through the actual doors. A berry notification covered the second tap at the Route 33 entrance. Pause cards while a field move awaits confirmation. In controlled reruns suppressed unrelated area notices and queued a test notification after the first tap. It waited and resumed after confirmation. Dig returned to Route 32 (462,431) and Route 33 (467,462) and Explorer showed each corresponding route.
- Temporary moves and positions with synthetic desktop inputs. DS adapter, 72 Moments and nine targeted legacy cases passed. Older full suite 255/465 with the same 210 failures as baseline. Physical inputs still unverified.

## Fishing and Field Kit layout changes, Recomp 0.4.23

- At (363,417) on Route 34 held the Old Rod button, turned away from water and released. Before the fix the Bicycle moved into the same position and mounted on release. Include the current field actions and tool page in the touch guard. Repeated with a staged facing change and the host's right action. Only a fresh tap mounted the bike.
- Tapped each of the three star buttons and checked Fishing.rod 1/2/3. Reeled in early and returned to Field Kit each time. Tested the registered rods away from water, with no bite, early input and a missed Super Rod bite. Tapped through each message.
- At the same shore set temporary random rolls for the initial cast and restored the world generator afterwards. Reeled in Old Rod Magikarp 10, Good Rod Magikarp 20 and Super Rod Krabby 40. Checked the fishing flag, battle terrain and Gear Bag previews for Poké, Dive, Fast and Lure Balls against Capture.chance. With the Old Rod selected a Dive Ball by touch, saw the registration and returned to Explorer with species 129 in slot three and two of three Dive Balls left.
- Isolated USA save copies with staged inventory and synthetic touch. All six legacy touch guard cases passed. DS adapter and 72 Moments checks passed. Older full suite 255/465 with the same 210 failures as baseline. Physical button and touch timing remain unverified.

## Native Dowsing Machine and shortcut changes, Recomp 0.4.23

- Pressed Old Rod, removed its registration in memory and released over the newly promoted Bicycle. Previously this mounted the bike. The old release now leaves the menu open. A fresh tap mounts the bike.
- Tapped the registered Dowsing Machine on Route 34. Previously the host created it with no active menu and Gear went back to Home. Project its live lower screen, including the native Check and Quit buttons. While the companion pen rests in the circle, use the detector's pad scan only during its own update. Verified movement from x=367 to 368 while scanning, drag, signal decay, running shoes and Quit. Tested pad mode separately via Registered.use, then Back and Quit.
- Positioned the player at (381,418) facing up on a temporary save. Held the detector and tapped Check. Advanced the actual pickup dialogue by touch. Super Potion went from zero to one and the nearest signal cleared. Simulated display loss mid-scan, restored the display and reopened the detector at zero signal.
- Desktop simulated touch only. DS adapter and 72 Moments checks passed. The older compatibility suite passed 255/465 with the same 210 failures as baseline.

## Registered items and running shoes, Recomp 0.4.23

- Compared Gen 2/3 registration with HeartGold's two native slots. The Gear Bag now shows both slot numbers beside the counts. Registered Old Rod and Bicycle by touch. Game4 rejected Good Rod while full. Removed Old Rod and checked Bicycle shifted to first. Added and removed Good Rod in second. Compared all visible markers with Game4 after each tap.
- The split field menu previously hid both shortcuts and running shoes because Game4 expected its own idle lower display. Expose the native controls while Gear splits the single-screen field menu. Leave nested panels, contests and the host's own dual mode alone. Tested riding from the second slot, removing the first registration in memory and dismounting from the first slot. Toggled running on and off, opened Bag, returned and tapped the header to close.
- Desktop LÖVE with temporary Route 34 profiles and simulated touch. DS adapter and 72 Moments checks passed. The older compatibility suite passed 255/465 with the same 210 failures as baseline. No physical input verification.

## Catching demonstration, Recomp 0.4.23

- In the native Marill vs Rattata tutorial, Game4 skips the usual battle visibility hook. The command and move lists replaced the battlefield while Gear showed old text. When Gear is taking the lower display, draw the scripted choices on that display through the same native two-screen path used by the tutorial Bag. The host retains its timing, cursor and commands.
- Played the tutorial via Game4:contest on a temporary Route 34 save. Checked field, Fight, moves, Bag, pocket and item. In Info mode the game kept the native menus. Simulated display loss and restoration with a finger down. Native single-screen rendering returned while disconnected. Reconnection restored the split.
- Held a press across the timed transition from Fight to moves. The old release delivered zero clicks. A new tap delivered one and advanced the scripted move. The catch left both party members and all five Poké Balls intact. Followed it with a wild Magikarp battle in Full Gear and tapped Fight to open the regular move list.
- DS adapter and 72 Moments checks passed. The older compatibility suite had 255 passes and the same 210 failures as the baseline. The test launched the native battle directly and did not play through the lead-in story event. Physical touch is unverified.

## Auto Battle Screen and combined display swaps, Recomp 0.4.23

- In fullscreen with Game first, automatic switching left the command screen hidden at the Cyndaquil vs Magikarp prompt. Game4 has no GB selection phase in its projected stack. Use the live DS command, target, Safari or lower panel state, with native identity and transition checks. Keep the existing opt-in and skip Info, tutorial, demo and link modes.
- Tapped Fight, Bag and Pokémon on Gear. Selected Ember, observed game playback, Gear on the next choice and game on escape. In doubles, selected a target and reached the second ally. Checked a trainer's free change, one-HP recoil KO, party order, forced replacement via pad and Cyndaquil returning. In Safari, a Gear tap used one ball and switched to the throw. A preliminary tap during the input guard did nothing. The double battle required a longer intro wait than the wild encounter.
- Quick Swap is optional in combined mode. With it enabled, F6 restored the game to primary but showed a second command list instead of the field. Keep native menus off the field while Gear remains displayed. Two of 248 sampled command and move frames still showed native controls during the swap until the display reset retained the connection. The repeat recorded 0/248, while still invalidating touch coordinates.
- Checked primary view and native command visibility in 35 states covering four battle views, auto on/off, fullscreen, stacked, side-by-side, overlay and hidden overlay. Red and Crystal each passed 1,439 automatic battle checks. DS adapter and 72 Moments checks passed. Older suite unchanged at 255/465. Tests used scripted desktop touch, keyboard and battle state on the USA ROM. Hardware timing remains open.

## HeartGold first-use display setup, Recomp 0.4.23

- A pending setup used to wait until the overworld. HeartGold keeps both the opening movie and the interactive logo in title mode. Use the native Flight timing to allow setup at the interactive logo and at the Continue menu without a notice. Leave transitions, service and delete screens, intro and the opening alone. Keep Gear's title card visible instead of drawing an uninitialized Home page under the modal.
- The scripted host normally invokes Game:update directly. For setup tests, routed each driver step through the host's normal PlatformHooks.update, which invokes core.update. Without this, the driver skips all setup timing and produces a false failure for recovery.
- Started a disposable slot with first use pending. Verified the movie was uninterrupted, skipped it through Title, checked the game clock paused during setup and confirmed One Screen by touch. An additional tap opened Continue. Reopened setup at the save menu, closed with B and continued to Route 34.
- With no detected secondary device, tapped Two Screens, rejected the disabled Yes button and let the 15-second timeout return to Welcome. Simulated a missing separate display preference with in-memory options. Checked recovery after two seconds, Retry and Back to One Screen. Physical display confirmation and reconnection still need hardware.
- On Route 34, tapped alternating adjacent tiles with Game and Gear as primary in side-by-side, stacked and overlay modes, plus fullscreen Gear. All seven taps reached the intended tile. Setup runtime passed 88 checks per edition on Red, Crystal, FireRed and Emerald. The older suite matched the 255/465 baseline.

## Same-map Explorer refresh and touch, Recomp 0.4.23

- Follow-up to hallRun. Repositioning the player alone worked 10/10 times. Forcing a same-ID overview reset after repositioning caused 7 misses in 16 attempts. During misses the layout at touch-down belonged to the old overview and the release was correctly discarded. This reproduces a cache invalidation problem under controlled conditions. It does not show that an ordinary route transition always triggers it.
- Rebuild the touch layout when a DS overview is replaced, even at the same map ID. Passed 16/16 forced resets. Replacing the overview during an existing press still discarded the old release. The next tap walked two steps. The Explorer Home widget also recovered without input.
- With terrain withheld and then a new renderer attached at revision zero, the old flat image persisted in both the Alph hall and Route 34. Include the land renderer in viewport cache validation. Both scenes now refresh at rest. In 60 forced redraws per scene the land pass ran only once more in each desktop run and retained the same canvas. This measures draw calls, not Android frame time.
- Also delayed Route 34 terrain within the same renderer. The field changed from flat blocks to water, grass and trees without dragging. Tapping the grass reached (363,417). Confirmed with screenshots from isolated desktop runs on the USA game.
- Map motion 2,514 checks and retained painting 86 checks per edition on Red and Crystal. DS adapter and 72 Moments checks passed. Older suite unchanged at 255/465 with the same 210 failures.

## Automatic Repel on empty encounter tiles, Recomp 0.4.23

- Explorer's Both option spent a Repel on the first floor of Sprout Tower despite Wild 0/0. Walked from (5,8) to (6,8) on map 110 using touch on a disposable player. The previous APK left two Repels and 99 steps. The new build kept all three.
- The same issue occurred in the Alph hall before a puzzle was solved. Checked (18,23) to (18,21) twice, resetting the start position. With the puzzles locked all three remained. After solving Kabuto via the game function the walk used one and left 98 steps. A preliminary follow-up targeted a blocked tile. Both final walks use the same passable path.
- Respect the host Unown gate and use the destination cell's land or Surf rate, sharing the native encounter table cache. A ROM scan found 43 map and travel mode combinations with adjacent eligible tiles but no rate. This does not establish that each is reachable. Checked the decision with simulated tiles and inventory use across 496 loaded map headers, 183 nonzero rates, 87 zero rates and 722 cases without a bank.
- DS adapter and 72 Moments checks passed. The older compatibility suite matched the 255/465 baseline. Physical input on the Thor remains unverified.

## Type search across recorded forms, Recomp 0.4.23

- Reproduced a missing Steel result for Trash Cloak Wormadam. The two requested types now have to occur together on a single known form of a caught species. Preserve native ordering, other criteria and the first recorded form outside search.
- Used touch to search for each cloak, Sky Shaymin and sunny Castform on staged records. Steel plus Ground yielded no result. Seen-only Wormadam and unrecorded Sky Forme stayed hidden. A newly seen cloak appeared without touching the list. Reopening the Ground result after manually viewing Plant Cloak now restores Sandy Cloak.
- Compared 918 searches (17 single types and 136 pairs across six sorts) with an independent ROM-based check using a staged national collection. All 5,688 hits matched. Verified the first Origin Giratina catch rebuilt the size tables in the same slot (height 45 to 69 dm).
- Switched between disposable slots while editing search criteria. The other save opened without inherited filters, panel or selected form. Returning to the original slot opened its normal list.

## Form-specific Pokédex and team data, Recomp 0.4.23

- Reproduced a Trash Cloak Wormadam with a Bug/Grass label in both Party and the Dex. Speed Forme Deoxys showed Normal Forme stats. Use the record for the displayed form for types, base stats, level moves and machine compatibility. Keep the national ID, original catch rate and EXP yield. The Day Care now shares these records. The left form in the viewer stays selected on return to the profile. Changing the species or replacing the recorded list resets that choice.
- With staged seen/caught entries on the USA ROM, tapped through Deoxys (Speed 180 to 150), all three Wormadam cloaks and Castform's three weather forms. Checked disclosure off on seen-only Wormadam, then enabled types, stats and moves. Checked Arceus with all 16 plates against the native roster and verified Normal after removal.
- On Giratina, switched Origin to Altered and back, opening height and weight each time. The images and measurements tracked the selection while the save retained its first seen form. The detached measurement panel leaves the host Dex order alone.
- Compared 13 base and 12 alternate records against the ROM and game code. Checked six base stats, types, catch rate, EXP, all 285 learnset rows, the most recent four moves at levels 1 through 100 and 2,500 TM/HM checks. 17 machine results differed from base forms. A preliminary check incorrectly compared complete level lists with the host's four-slot limit. The final check treats those separately.
- DS adapter and 72 Moments checks passed. Older suite unchanged at 255/465. Isolated desktop sessions, simulated touch and staged form records. No physical device confirmation.

## Day Care offspring and withdrawal previews, Recomp 0.4.23

- Previously Ditto and Rattata showed no offspring even with Egg Contents on. Read the parents, inventory rules, ROM breeding data and pending personality without creating an egg. Show possible species until the split is decided. Keep predictions hidden when disabled or when a gift hook may replace the egg. Up to four expected moves fit in two columns. Verified German and English Gear on the USA ROM.
- In an isolated desktop session, staged all 493 species paired with Ditto in both orders, ten item cases on each parent and 19 same-species pairs in both orders. Of 1,044 inputs, 110 were incompatible and 934 were checked against actual DayCare.give results. All 934 species matched. All 930 unambiguous previews matched the move list. The four unresolved splits showed both species until the personality was known. Synthetic parents and moves test the mechanics, not availability in a normal playthrough.
- Checked Light Ball Pichu with Volt Tackle, Snorlax with and without Full Incense, Phione and both Nidoran results. Turning off Egg Contents hid the preview while leaving the step count visible.
- The withdrawal forecast used the base form learnset, giving 19 wrong results across 48 staged checks. Retested the 12 alternate form indices at four step counts against native withdrawal. All final move lists now match.
- Entered from Route 34, tapped the lady through the Explorer and deposited Rattata by touch. Declined a second deposit and withdrew Rattata for 100. In a separate profile boarded both parents by game calls and advanced 255 native steps with a controlled egg roll. Tapped the man at (365,410), approached (365,411) and accepted the Rattata Egg by touch. No test save written.
- DS adapter, 30 Day Care model and 72 Moments checks passed. Older suite unchanged at 255/465. Physical Thor timing unverified.

## Safari and Sport Ball estimates, Recomp 0.4.23

- The Bag already showed catch chances, but Safari and the Bug-Catching Contest use direct Ball commands with no inventory rows. Both previously showed counts alone even with catch chances enabled. Use Capture.chance for the event ball during selection. Hide estimates when disabled, empty, out of Safari storage or when a mod handles catch.rate.
- On desktop with the USA ROM and staged event entry, compared Rattata and Caterpie with native 50.2837% estimates. Inspected Standard and Full Gear in Pokégear and Classic. Disabling odds left counts visible. A sleeping Caterpie at 1 HP showed 100%. One touch reduced Sport Balls from 20 to 19 and Safari Balls from 30 to 29 in separate battles.
- In Safari, forced the wild Pokémon to stay and the bait to take effect. Previewing consumed no battle rolls. Tapped Bait, Mud and Ball. Saw 50.3%, 33.7% and 50.3% with 30 balls until the single throw. Checked both automatic text progress and simulated touch. A preliminary driver sending raw A presses past the prompt was excluded.
- DS adapter and 72 Moments checks passed. Older suite unchanged at 255/465. No physical device confirmation.

## Immunities on battle cards, Recomp 0.4.23

- Previously Mud-Slap showed 2X against Gastly despite Levitate. Simulated touch selected the attack and Gastly stayed at 31 HP. With type hints and opponent details enabled, cards now use the native multiplier for the displayed type and check damage immunity without executing absorption handlers. With opponent details off they use the regular Gear chart.
- Rechecked the actual move on desktop. Levitate showed 0X and no damage. With staged Gravity the hint changed to 2X and Mud-Slap dealt damage. Also checked Foresight and Mold Breaker previews. Water Gun into Water Absorb showed 0X, kept Vaporeon at 27 HP while browsing and healed it to 40 HP after the tap.
- Checked previews with staged Volt Absorb, Motor Drive, Soundproof, Flash Fire (including frozen), Water Absorb, Dry Skin and Wonder Guard. Checked suppression and disclosure off. The Full Gear target picker updated Gastly from 0X to 2X without another tap under Gravity and reverted when it ended. Selected a target and advanced one turn.
- With abilities removed compared one attack per type against 153 single and dual type combinations each, matching the original Gear chart in all 2,601 cases. These are adapter comparisons, not individual turns. Previews describe current immunities, without predicting speed order, targeting changes or eventual damage.
- Isolated USA ROM profile and simulated touch. DS adapter and 72 Moments checks passed. Older suite unchanged at 255/465. Physical Thor verification pending.

## Live variable move power, Recomp 0.4.23

- With enemy details and genes disabled in the active policy, Brine kept its base 65 and Gyro Ball, Grass Knot and Wring Out showed no numeric power. The first implementation also lost the type hint on blank cards. Rechecked the rendered hints against Magikarp with type hints on (1/2, 1/2, 2X, 1X).
- Previously Eruption and Facade stayed at 150 and 70, while Flail and Return had no numeric preview. With a staged burn, 1/44 HP and maximum friendship they now show 3, 140, 200 and 102. Changing friendship to zero reduced Return to 1 without a menu change.
- The adapter only calls selected deterministic power readers. Compared 16 moves across 64 inputs each against the same native readers, including reduced disclosure settings. No battle random calls. These are 1,024 adapter comparisons in a running battle, not independent damage tests. Random or state-changing effects remain excluded.
- Staged a Full Gear double battle and selected moves by simulated touch. Flail changed from 20 to 200 for the second partner. Grass Knot left the move card unnumbered and showed 120, 20 and 60 for the two foes and the partner using staged weights. Selecting the second row advanced one turn.
- DS adapter and 72 Moments checks passed. Older suite unchanged at 255/465. Isolated desktop USA ROM profile. Hardware verification pending.

## Tap to edit Safari objects, Recomp 0.4.23

- A long press on the player facing open ground already offered placement. After placing Shrubbery, tapping it previously led to the next tile without the removal prompt. Resolve covered tiles through the native route planner, check the script at the approach and leave confirmation to the game. Refresh collision rows after rearrangement and clear learned obstructions for the new layout.
- Tested the full placement and removal flow through simulated touch in the expanded Explorer, plus cancel and retry with Red Flower. Tapped behind the flower at (48,47). The four-step path from (48,48) to (48,46) went around via x=47. After removal a tap reached (48,47) directly. Tested the Fountain removal prompt on water in Meadow using a staged Surf state.
- Verified remote approach, rejection of a guest layout, and interruption when a target was removed after planning. Checked the planner on 51 covered cells across all 24 object definitions on a synthetic open patch. This covers hit testing, without asserting placement legality for every object on that terrain.
- DS adapter and 72 Moments checks passed. Older suite matched the 255/465 baseline. Desktop host using isolated game state and the USA ROM. Hardware timing remains unverified.

## Safari layouts and map decorations, Recomp 0.4.23

- Reproduced missing Ponyta after placing blocks in Plains. Explorer, the Pokédex and Stamp Book retained old species even after simulated aging. Compare six area IDs and native block strengths on the existing quarter-second party poll. Invalidate encounter caches only when these inputs change. The Stamp Book drops the affected group's cached species. Changing arrangement while viewing a Safari stamp habitat returns to the list.
- Compared all three views with the active pools before and after placement, 240 deferred days, exit and return, a staged friend layout, the original layout, removal and swapping two areas. The friend layout uses the host's unboosted strength. Shiny Hunt updated Ponyta's 10% walking hint on removal while retaining the target.
- Checked 1,500 habitat rows across the six active areas. Raticate in Plains lost HERE NOW when moving to Swamp while its Plains row remained available. The map previously treated the whole zone as the current habitat.
- Used the native placement prompt, selected Shrubbery and confirmed via simulated touch, then removed it through the field prompt. Previously the field changed while the Explorer thumbnail stayed empty. Track the host's replacement of placed lists and refresh resident props when needed. The map reused its canvas and changed revision once per edit in this test.
- Desktop profile with staged Safari unlock, disposable blocks, simulated days and positions. The friend layout used a local copy. No network exchange. DS adapter, 94 habitat checks and 72 Moments checks passed. The older suite matched the 255/465 baseline.

## Contest habitats by day, Recomp 0.4.23

- A visited contest habitat previously counted all three National Dex rosters as available at once, even after judging. Use the weekday from the host calendar, the daily completion flag and, during play, the day recorded by BugContest.start. Label the individual contest days, prefer the active roster and use the ROM map name when the atlas has no entry.
- Checked all seven simulated weekdays, both Dex unlock states and both values of the daily completion flag. Compared Pokédex matching and the isolated Stamp Book hint for every contest species against BugContest.encounters in each case. Those 28 combinations cover 434 species checks per view. Rechecked the German Cascoon page through Thursday, Saturday and completion without leaving the screen. The localized UI uses the USA game names.
- In the National Park Stamp Book the number of distinct contest species changed from 10 to 21 and back to 10 on switching the unlock flag in the same session. Entered through the officer on a simulated Tuesday with National Dex, advanced the timer and completed judging. The active day remained Tuesday during play and the completion flag closed the event.
- 90 habitat, 72 Moments and 39,478 translation checks passed along with the DS adapter. Desktop host with disposable saves and simulated touch. Tests stage progression and weekday rather than playing through the League.

## Shiny Hunt live conditions, Recomp 0.4.23

- Reproduced a stale target picker and an active Ralts hunt still claiming 40% after a swarm left Route 34. Refresh both when local conditions change, retain the current picker page and reject obsolete target indices before the next redraw. Clear the hint on profile bind.
- In the desktop host, switched the outbreak while on page two, verified Ralts disappeared and returned, tapped Ralts and incremented the counter. After the outbreak moved, the local chance cleared while the target and count remained.
- Simulated Wednesday and tuned Hoenn Sound using the Pokégear. Checked Whismur at 20% and its removal after tuning out. With in-memory roaming records checked Entei alone at 50%, with Raikou at 25%, then absent. This validates display odds, not a measured encounter rate.
- 71 Shiny Hunt model checks, 72 Moments checks and DS adapter passed. Legacy regression suite matched the same 210 failures out of 465. No physical input verification.

## Swarm transitions, Recomp 0.4.23

- Reproduced stale Ralts on Route 34 in Explorer and the Pokédex after Days.update and a staged Baltoy outbreak on Route 3. The calendar model switched but the open calendar screen also needed a redraw. Verified both screens without moving or reopening the app. Explorer changed from seven local species to six. Ralts lost its live Dex entry for Route 34.
- Like Gen 2, the Stamp Book counts both possible pools. Tested all 20 Game4 swarms with and without the event. Compared names, weights, levels, periods and methods for grass, water and fishing. All 20 unions remained identical and filtering by day matched live catalogue data in all 40 states. Used temporary seeded records for the alternate bank. The host retained its seed or absent record.
- Tapped Ralts from Route 34 in the Stamp Book. All 16 wild targets remained on the checklist. The open page switched from SWARM ONLY to HERE NOW and back, also checked in German. The current version of each method and period takes priority over alternate odds. Missing species displaced by an outbreak can show AFTER SWARM.
- Used a disposable desktop game session and simulated touch. Tests do not cover custom mods rewriting encounter tables. DS adapter, 83 habitat checks, 72 Moments checks and 39,430 language checks passed.

## Live encounter levels, roamers and radio, Recomp 0.4.23

- Route 34 originally omitted a staged Raikou and Entei even though Wild.roll selected them. Read Roamer.atMap before ordinary grass and surf rolls. The live guide shows the Level 40 visitor at 50% alone, or 25% each when both are there. Fishing and tree slots stay unchanged. These are base weights conditional on an encounter, rounded for display, before abilities or Repel. Visitors do not become permanent Stamp or Dex goals.
- With unseen species disabled, a previously unseen Raikou remained hidden. Rechecked departure while the Entei detail page was open. In a separate temporary profile session started a Raikou encounter using the roaming record and caught it with the Gear Bag. Its record left the route and party slot three held species 243.
- The World API combines species and omits the four regional radio slots. Read levels from the swarm-adjusted bank and account for the active regional song in Explorer and the current map in the Dex. Verified Sinnoh Sound via the Pokégear and Hoenn Sound on a simulated Wednesday with a staged National Dex. Turning the broadcast off removed Whismur's three period entries. These tests inspect radio state, not audible playback.
- Compared 1,386 distributions against 164,700 deterministic calls to Game4 Wild.roll in the desktop host. Exercised walking periods, surf level endpoints, neutral and regional music IDs, and all 20 swarm seeds. No mismatches in base weights or level ranges. This tests the slot logic independently of signal availability. Unlocked Alph first. Excluded dedicated Safari and Contest tables. No real-time measurement of wild encounter rates.
- DS adapter and 72 Moments checks passed. Legacy regression suite matched the baseline at 255/465.

## Secret chambers and Explorer framing, Recomp 0.4.23

- In the Alph chambers a narrow room occupied the far left of the Explorer, leaving most of the view empty. The outer floor column and a gap in the top decorative row hid the actual walls. Check for an enclosed room in single-cell dungeon maps too, retain the original coordinate system and center the visible footprint. This runs when terrain attaches. Multi-room map 323 retained both rooms.
- Scanned 348 indoor and dungeon overviews of size 32 by 32 on the desktop host. Of those, 279 received bounds. Checked the visible marker and warp coordinates against the resulting area. Inspected the eight Alph rooms, six Lighthouse maps and two Mt. Silver chambers that now use the room layout. Rechecked the research center, Goldenrod Pokémon Center and home. This checks layout, not Android frame times.
- Staged positions in front of the walls. Tapping the sealed wall opened its inscription. The lower screen used to mirror the field. The host's alternate layout showed a menu that only dismissed the text. Gear now shows the location with Continue. Checked all four clues and the bottom edge of Continue with simulated touch at normal speed.
- Used Escape Rope and Water Stone via Gear Bag, Flash via Field Kit and a temporary Ho-Oh lead. Verified native events and retained item quantities. DS adapter and 72 Moments checks passed. Legacy regression suite matched the same 210 failures out of 465 cases.

## Ruins of Alph, Recomp 0.4.23

- Desktop Game4 with the native puzzles opened directly on a disposable profile. The primary mouse poll missed companion drags. A drag from (0,4) to (2,1) originally left the tile at (0,4). The board now tracks the lower touch, uses the native rotate and drop actions and releases the hold on cancellation.
- Solved Kabuto, Aerodactyl, Omanyte and Ho-Oh by simulated touch, with 4, 7, 9 and 10 placements and 47 rotations in total. Checked each success callback and puzzle flag in memory. Confirmed no displacement on a blocked destination, a corner, stationary hold, cancellation or display loss. Declined Quit, then confirmed it. The field scripts after the puzzle and physical timing on Android remain unverified.
- Staged a visit to map 315. The Explorer listed Unown even when Game4 prevented encounters. With the host puzzle check the Wild count now goes from 0/0 to 0/1 when a puzzle is solved. The habitat catalogue retains all three time periods throughout. Tested the report in the Gear Bag with 28 forms registered and research level 7. Paged forward through all eight spreads, hit the end, went back and returned to the Bag.

## Hatching and naming, Recomp 0.4.23

- Previously the nickname question and buttons appeared on both screens. Use the existing split field renderer for the host Hatch scene. Keep the question and newly hatched Pokémon above, with the game's large Yes and No buttons below. Releasing a touch held from the animation does not confirm the new choice.
- Triggered both hatch animations at 706 and 936 steps in the tied Egg case. Declined both nicknames in one run. In another run held a touch through each transition, then selected Yes for Togepi, entered AB, deleted B, entered C and confirmed AC. Declined the Rattata nickname. Checked the remaining 230 steps and the final level 1 summary in the disposable session.

## Multiple Eggs due together, Recomp 0.4.23

- A party with Togepi and Rattata Eggs at three cycles, Magma Armor, December 25 and step phase 240 showed 706 for both. Game4 stepped to 706 and 936. Party and Day Care now both show 706 and 936. For multiple Eggs only, advance the host rules on copies of the relevant fields once per cycle boundary. Reuse the resulting estimates within each list. This assumes unchanged party order, abilities and date until the next refresh.
- Compared estimates with 720 native Egg.step and Egg.due results in 144 staged five-Egg parties. Covered six counter orders, including all zero, three ability choices, four step phases, regular and holiday dates. Cleared the hatched flag in each simulation, including a future warm ally. This checks counters without playing 720 animations.
- Day Care model passed 30/30, DS adapter passed, Moments passed 72/72. Separate fixture runs passed 24 Gen 1 and 32 Gen 2 Day Care assertions with an unbound engine flags error at Gen 2 startup. The complete legacy run matched the baseline failure set (255/465 passed).

## Return after a lost battle, Recomp 0.4.23

- In the desktop host the original lower screen mirrored the upper text. Touch already worked. In the Gear skin show the return location given by Game4 and a Continue button. Keep the native message, fine, destination selection, script and healing under game control. The lower edge of Continue now accepts a release up to y=203. Unit tests check screen ownership and a stale release.
- Started a Route 35 trip on Route 34 with a staged 1 HP Cyndaquil and triggered a level 64 Rattata encounter. Selected Fight and a move by simulated touch. After losing, tapped y=201 and advanced the native dialogue. Verified 19 HP, no pending trip or walking node and a refreshed Explorer both at home (63) and at Goldenrod Pokémon Center (185).
- With a healthy high-level lead, won or fled a staged encounter during two separate trips. Both resumed to the selected cell (371,419). Adapter tests and 72 Moments checks passed. The older suite still has the same 210 failures out of 465 as the baseline.

## Upper-screen menu flashes, Recomp 0.4.23

- Reproduced a native command menu replacing the battlefield while the lower display was transitioning out of Fight. The old hook compared the live menu to a snapshot taken up to 50 ms earlier. Use the live Game4 prompt for display ownership within the same supported battle. Input still uses the original revision checks. Zero PP and disabled-move notices use the lower panel until dismissal.
- Desktop Game4, isolated Silver double battle and 14 synthetic controller commands. Counted the host bottom visibility decision at draw time for command, moves and target screens, excluding field, native pickers and non-command phases. Before the fix it was true on 55/237 sampled frames. Afterward Gear, Full Gear and Companion each returned 0/237. Info returned 237/237 as intended. Compare blink3 and stable3. This is a draw count at accelerated game speed, not an Android frame-time measurement.
- Simulated display loss during Fight. The native menu became visible and returned to Gear on reconnection. Tried a zero-PP move and a disabled move. Both messages appeared below, accepted a tap and returned to moves without advancing the turn. DS adapter and 72 Moments checks passed. The older suite matched baseline at 255/465.

## Second commands and simultaneous knockouts, Recomp 0.4.23

- Desktop Game4, synthetic touches and keys in staged Silver doubles. Previously a voluntary switch left the first Pokémon's team picker open for the second command. A tap intended to reopen Party selected slot six instead. Gear now closes the old picker and any nested item targets when the active command changes. In Full Gear chose Pidgey, undid the switch, chose Pidgey again, rejected the duplicate and deployed Pidgey and Pikachu on turn one.
- Set both active allies to zero HP and invoked Game4's refill. After the first replacement the displayed order was 3,2,1,4,5,6. The German team correctly rejected the active and fainted slots and deployed Pidgey and Geodude. Checked a trapped single battler and a successful switch after clearing the condition. Six localization catalogs and DS adapter tests passed. The older suite has the same 210 failures as baseline.
- A Potion healed 13 to 33 HP and reduced the count from nine to eight before the second command. Native Back previously discarded the command with no refund. Gear shows an item-used status and rejects this undo. Checked touch in Gear and Full Gear and simulated B, Down, Confirm, Up, Fight, Back and a legal switch in Gear. Native Companion controller behavior and the host engine remain unchanged. No physical input or Android performance measurements.

## Interrupting Explorer trips and approaching patrols, Recomp 0.4.23

- Desktop Game4, isolated save and synthetic touches on Route 34. In 1835a0d repeating a tap on (358,383) during movement restarted the journey. Now it stops after the current step at (358,387). Tapping the player also stopped there. Redirecting reached (358,390). A repeat on water stopped at (365,417) before Surf. A repeated tap in Goldenrod while the 250 ms touch guard was active stopped at (358,381). Only cancellation is allowed during the guard. Move the location button to the bottom when the viewport exposes the northern strip.
- From Route 38 tapped the walking trainer on Route 39. With the Baoba event staged as complete and the trainer marked defeated, 1835a0d exhausted its twelve retries at (276,173). Grant up to three additional retry windows for a patrol only when the player has moved and reduced the gap by at least two cells. The trainer's ordinary post-battle dialogue opened at two game speeds. With the trainer undefeated the pre-battle dialogue opened. An earlier attempt with Baoba still present stopped for his dialogue as expected.
- Rechecked Derek's Nugget pickup and manual interruption. The interrupted approach left the gift waiting. DS adapter and 72 Moments checks passed. The older regression suite had the same 210 failures as baseline. Android input remains unverified.

## Interactions across outdoor connections, Recomp 0.4.23

- Show targets only in the exposed portion of a known neighboring area in the expanded Explorer. Respect the trainer and item settings. Exclude hidden pickups and dynamic exits. Rebuilding the Explorer now computes the visible strip before collecting actors. The northern edge leaves room for the notification shade. Only stable target information crosses the boundary. Resolve a fresh object, sign, item or door in the destination before allowing Game4 to take over.
- Desktop Game4, staged starts, adjacent area marked visited and simulated touches. From Route 44 tapped the man in Mahogany. From Goldenrod collected TM63 on Route 34. From Cherrygrove read the Route 29 direction sign. From Route 37 entered map 81 in Ecruteak and from Route 43 entered map 295 at the Lake of Rage. On an earlier Mahogany door attempt a story event intercepted the approach. No script was skipped.
- Simulated a disappearance immediately before arrival validation. The trip stopped at (543,175) without starting a conversation. Unit checks also cover changed door destinations, hidden pickups, unchecked areas, item visibility, darkness and offscreen actors. Physical touch precision and Android frame times are unverified.

## Tap to walk across outdoor connections, Recomp 0.4.23

- Previously the viewport stopped at the border. Expand it only over complete strips of resident outdoor terrain, with no additional scene loads. Allow a tap or a magnified path over a single shared edge. Exclude portal shortcuts and diagonal map corners. The neighboring map's actors and doors still need separate coverage.
- Desktop Game4, staged positions and simulated touch. Reached both targets for Route 34 / Goldenrod, Cherrygrove / Route 29, Pallet / Route 1, Cerulean / Route 9, Routes 35 / 36 and Routes 38 / 39. Holding temporarily ran with the saved mode still set to Walk. The blocked Goldenrod tile (356,381) showed PATH BLOCKED and caused no displacement. The first tile across the border was reachable.
- Ten consecutive crossings on Route 34 without resetting the player passed with five scene lands and approximately 14.3 MB of texture memory at the end. This does not measure phone frame times. Rechecked steering and reversing without lifting. Adapter and 72 Moments checks passed. Legacy regression suite matched the baseline at 255/465.

## One-handed steering across map connections, Recomp 0.4.23

- Baseline stopped each drag at the first cell of Goldenrod or Route 34. Game4 reported the connection, but the steering check still required the original map. Use the latest confirmed connection while retaining the original touch geometry. Warps, release, loss of focus and mismatched maps still cancel.
- At (358,386) the location button covered the player. When it overlaps the player in the expanded Explorer, move the button and its hit area below. Opened the relocated menu, selected Bike and closed it without moving. Checked a hold through both boundaries, reversing direction without lifting. The Day Care exit correctly ended the drag. These are desktop synthetic gestures, with staged start positions.

## Single crossings in the Explorer magnifier, Recomp 0.4.23

- One search edge can represent a seven-tile cliff. The lens now shows the move name for a single Rock Climb, Whirlpool or Waterfall crossing. Ordinary one-step previews use singular text in the shared skin and six catalogs.
- Used temporary positions, moves and badges on Route 47 and Route 41. Held the target, checked the magnifier, released and confirmed arrival at (77,399), (98,382) and (215,334) respectively for Rock Climb, Waterfall and Whirlpool. A one-step land target on Route 34 reached (366,417). Checked the English USA rendering. Other languages and physical device input remain unverified.

## Magnifier over field moves, Recomp 0.4.23

- Holding three tiles west on Route 34 and sliding two more tiles to water previously previewed a four-step path to shore. Release actually targeted water. Use the same field-move checks as release and the travel planner's yielding search for water and aligned multi-tile obstacles. The preview issues no input. Releasing recalculates from live state.
- Without Surf, then without its badge, the reticle stayed on water, showed the correct requirement and the player stayed at (367,417). With temporary Surf and badge, the five-step preview reached (362,417). Sliding back onto land replaced the restriction with two steps and reached (365,417). Repeated while a longer search was pending.
- An eleven-step preview to (356,417) encountered a wild Pokémon on the way. In a repeat with a temporary higher-level lead, tapped Run on Gear at (361,417) and the journey resumed and reached (356,417). These are accelerated PC checks. Other field moves, long unreachable targets and device performance need separate checks.
- Adapter tests and 72 Moments checks passed. Older suite still has 255 passes and the same 210 failures as baseline.

## Tapping the player while standing on a directional exit, Recomp 0.4.23

- Compared with the one-handed walking instructions. Short taps on the player's own exit tile did nothing in all six staged cases. A zero-length walk can now send the host's departure input. Check live position against the displayed tile and leave ongoing movement, menus and other gestures alone.
- Rechecked actual arrival coordinates at the Route 34 Day Care exit, Goldenrod Department Store, Goldenrod station stairs, ship stairs and both ends of the B1F ladder. Used a temporary onboard state with the boarding event complete. Omitting that flag in an earlier fixture incorrectly replayed the boarding walk on deck.
- Added the Dowsing Machine in a disposable session. With automatic hidden-item reveal off, a short tap left the Day Care on its mat and started a scan on ordinary floor. A hold on the mat stayed indoors and a drag moved north. Desktop synthetic input only.

## Tap-to-walk on directional ladders, Recomp 0.4.23

- The B1F ladder on the first sailing stopped the player at (42,9) or (42,8). Both adjacent tiles are walkable. Use the host's departure direction underfoot before the old edge heuristic. Verified climbing from both ends, including a side approach, and returning from the captain's deck. Added tests for both directions.
- Tested the initial quest in staged segments with simulated touch, a temporary high-level lead and story flags. Triggered the grandfather, asked the guard, woke and battled the sailor, talked to the girl in the captain's cabin, found her below, received one Metal Coat and disembarked at Vermilion. See the accompanying APK recheck for continuous journey results.

## S.S. Aqua and Explorer, Recomp 0.4.23

- Used temporary story flags, a ticket, simulated weekdays and staged gate approaches in desktop HeartGold. Tested both counters on all seven weekdays. Regular departures from Olivine were Monday and Friday, Vermilion Sunday and Wednesday. First trip from Olivine boarded on Thursday. Checked refusal without ticket and before unlock.
- Calendar models the initial ticket and the regular schedules, honors discovery settings and suppresses boarding notices aboard. Tapped the service and checked the details in both directions. Replaced the duplicated departure movie with a route panel timed to the host film. Cleared a stale Surf warning when tapping the sailor after a water tile.
- On both regular crossings used Explorer touch through the gate, pier, deck, cabin, bed, return to deck, sailor and gangway. Arrived at Vermilion pier (23,21) and Olivine pier (27,24) with no mod errors. This earlier check stopped at boarding on the initial voyage. These are manual touch journeys, without automated ferry routing.
- DS adapter and 72 Moments checks passed. Older suite reproduced the same 210 failures in 465 cases as the baseline. Physical dual-screen behavior and timing still need checking.

## Cross-region journeys from the atlas, Recomp 0.4.23

- The unlocked DS atlas contained Saffron but the regional crop could only show Johto from Goldenrod. Added Johto and Kanto tabs to the full travel page when the host exposes the whole atlas. Home stays local. Checked Fly after browsing the opposite sheet, the return tab, and the original two controls with Kanto locked.
- For a destination in the other region with the full map, restored power and Pass, departure offers Magnet Train. It defaults on for that trip and can be disabled. Travel plans to the station city, station and departure platform. Only accept the expected scripted jumps to the arrival platform and lobby. Native scripts own each ticket check, movie, warp and exit. Existing manual text, running, field actions and cancellation still apply.
- Staged prerequisites and positions on disposable PC sessions. Tapped the region, city, Plan Trip and Start. Fast text completed the whole trip both ways from the station doors. No Pass, missing power or turning off the train kept the player in Goldenrod in this test. Manual text waited at the gate. Advanced by touch and cancelled with a simulated direction. The player stayed in the station.
- From Route 34 selected a detail tile in Saffron, enabled Bike, turned the train off and on, fought a trainer with a temporary level 60 lead via Gear, and reached (1300,220). Separately staged Fly and both visited flags. Reproduced a blocked onward flight from inside the arrival station. Plan the door separately and check flight permission outdoors. Flew from Route 34 to Goldenrod, took the train, walked out in Saffron and flew to Viridian (1032,263).
- Adapter and 72 Moments checks passed. Older suite still has 255 passes and the same 210 baseline failures. Accelerated PC tests with simulated input. The 24,000-cell search ceiling still applies per walking leg. Long overland routes, all possible arrival events, actual story unlocks and physical Thor timing are not established by these checks.

## Magnet Train transfers, Recomp 0.4.23

- Reproduced the movie playing twice because the generic native menu fallback copied the top screen to Gear. Detect only the host's TrainRide object. Display the unlocked atlas, direction and city pair in the HGSS skin. Use the three native shots for the stage indicator, not elapsed time or a GPS position. The dotted connection is schematic. With a partial atlas the line needs both endpoints. Classic text fallback is untested.
- Staged power restoration, map unlock and the Pass on disposable PC sessions. Started inside each station. Tapped the gate, advanced ticket dialogue, tapped the stairs and tapped the lower display during the second shot. Both movies finished normally. Confirmed the correct direction in all three stages and that the route panel cleared. Walked out by touch to Saffron (1290,209) and Goldenrod (348,350) with the correct local map and region.
- Repeated Goldenrod without the Pass. The game returned the player to (6,8) and did not start a journey. A separate attempt targeting the stairs directly from the lobby hit the overlying location control. The verified sequence uses the ticket gate first. This does not add automated cross-region routing.
- DS adapter checks cover shot changes, cache reuse, touch suppression and cleanup. 72 Moments checks passed. Older suite has 255 passes and the same 210 baseline failures. Tests used accelerated PC game ticks and simulated input. No Android timing check.

## Pending Mystery Gifts, Recomp 0.4.23

- In Cherrygrove City, tapping the second courier already worked. The pending gift was missing from Calendar and Explorer. Added the next supported gift from the local save to both. All three delivery types share the Items tab with Mom's purchases, with no stamp credit. The action checks the courier, slot, gift and free space again. No internet connection or gift creation in the mod.
- On PC, used synthetic records in disposable game sessions through the host's receive function. With two Mom parcels waiting, chose the other courier by touch for a Potion, a Pokémon and an Egg in separate runs. Each incremented the correct inventory or party slot and left both parcels untouched. The Egg did not disclose its species. Calendar and Explorer now use the same reveal setting for unknown species.
- Filled the party to six and confirmed the blocked action. Moved the pending gift to a different slot while testing stale selection. Restored it, freed one place, collected the Egg and verified the host's Egg flag. Separately tested a full stack with only the gift courier present, removed one Potion in memory, then collected one back to 999. With gifts hidden, checked the generic calendar entry, missing pickup rows and refusal of a direct courier tap at six.
- Adapter and 72 Moments checks passed. Older suite still has 255 passes and the same 210 baseline failures. Tests use simulated touches and accelerated game ticks, and cover delivery only. No live event redemption, online access or physical hardware verification.

## Mom's Poké Mart deliveries, Recomp 0.4.23

- Used the host's shop function with staged savings in a disposable PC session. In Cherrygrove City the courier with script 10202 appeared only after a purchase. The nearby Mystery Gift courier 10201 is separate and is not included in this test.
- Calendar shows the next delivery and lists the others in order. Explorer offers the first parcel by touch. Collected Super Potion and Repel in two separate native conversations, checked both inventory increments, the remaining order after each and the disappearance of the calendar row. Repeatable pickups alone now show a plus count instead of 0/0. Stamp totals are unchanged.
- Staged a full five-parcel berry queue via the host with earlier purchases marked complete. Four free spaces refused five berries. Changed the quantity temporarily to reject a stale row. With five spaces and the normal half-second UI refresh, the action became available and the inventory reached 999, leaving four parcels. The first accelerated check sampled before the refresh.
- With gift details hidden, checked a generic calendar card, no parcel in the Items tab and a direct map tap with a full stack. Both purchases stayed queued. The guard applies to Gear actions only.
- DS adapter and 72 Moments checks passed. Older compatibility suite has 255 passes and the same 210 baseline failures. Tests used PC input simulation, accelerated game ticks and staged state. No live purchase wait or hardware test.

## Phone gifts and moving trainers, Recomp 0.4.23

- Gen 2 Calendar names phone gifts. HeartGold showed only A Gift. Read the stored item from the native call so the calendar and Explorer show the actual berry, ball or other reward. The local Items tab includes the giver, their position and a touch action. Repeatable gifts do not change stamp totals. With gift information off the calendar hides the item and the Explorer row is absent.
- Inspected the phone book separately from the incoming call scripts. The latter have 17 gift contacts. Used the host's incoming call coroutines with staged registrations and repeated trials, clearing unrelated rematch rolls. Placed the player near each contact, opened the first Items entry, tapped Go Talk, advanced the native dialogue and checked an inventory gain of one plus a cleared reservation for all 17 contacts. Kay and Tia share one entry. No natural ring wait or complete story playthrough is implied.
- Reproduced a lost Leaf Stone with Gina on Route 34. The host clears the reservation before rejecting the full stack. Gear now refuses to approach with a full compartment. Checked all 17 reservations via route planning. Tested the map tap and hidden-assistance case at 999, removed one in memory, rejected a stale selection, then collected the real stone to reach 999 again. Hardware and direct native input outside Gear are unchanged.
- Derek on Route 39 walked past the player as the host exhausted 12 replans. Gear now briefly waits for a crossing step on trainer patrols. Replayed the failed approach, collected the Nugget, then separately interrupted the wait with a simulated right key. No dialogue started and the Nugget remained reserved.
- DS adapter and 72 Moments checks passed. Older compatibility suite has 255 passes and the same 210 baseline failures. Tests used accelerated PC game ticks and simulated input. Physical Thor timing remains unverified.

## Rematch battles and Explorer, Recomp 0.4.23

- Explorer counted zero trainers in Saffron Dojo with Chuck waiting. The native map labels leaders as ordinary people. Matched each visible event script to its post-win contact clear operation. With all 16 appointments staged, the trainer tab displayed six pages and all 16 names. Only Chuck was fought in the Dojo.
- Route 44 already credited Vance as beaten, so a new invitation did not show a battle alert. Active rematches now come first in the local Explorer list with a Rematch label and a ready marker. Kept the first win in route totals and excluded temporary Dojo visits from the stamp checklist.
- In the desktop host, registered contacts and staged progression in memory. Accepted Chuck and Vance by touch on Wednesday night. Kept the phone state and repositioned the player near each opponent. Started both fights by touching the Explorer map and chose attacks via Gear with a temporary level 100 Mewtwo. Won against the native teams, finished the dialogues, checked the calendar and reopened the trainer list. Vance stayed credited at 1/7 while the Dojo went back to 0/0.
- Kenji has a separate countdown and no weekly slot. Used simulated hours and zero days remaining. A call at 08:00 booked the battle. Checked later at 09:00, open at 10:00 and 19:00, absent at 20:00. In another run called at 11:00, repositioned to Route 45, fought by touch and verified the cleared appointment. Automated tests cover the call cutoff at 17:00.
- DS adapter and 72 Moments checks passed. Older compatibility suite has 255 passes and the same 210 baseline failures. Tests used accelerated ticks and a disposable party. Physical Thor input remains unverified.

## Phone rematch windows, Recomp 0.4.23

- Gen 2 Calendar lists call windows, while HeartGold only showed appointments after acceptance. With Event Schedule enabled, Calendar now shows registered contacts and reads the native weekday and time. For regular trainers it checks the Radio Tower milestone and outgoing script. Leaders require 16 badges. A waiting gift, takeover or existing appointment can supersede an invitation. Night covers 00:00–04:00 and 20:00–24:00 on the same weekday.
- Ran native outgoing call coroutines with disposable players for 61 contacts across seven days and three periods. Beverly and Derek have no scheduled rematch. Parry and Erin use an inclusive 0–50 roll out of 100, so their details show 51%. The script inspection explains the missed Parry roll in phoneScan.log. Staged all 75 contacts, checked 43 trainers and 16 leaders over 1,416 contact-hour combinations with a controlled calendar clock. Also checked disabled assistance, badges, Rocket progress, a waiting gift and the takeover.
- At the real Wednesday night slot in the PC host, opened entries via touch, called Chuck and Vance via Gear and checked the change from Call to Battle. Declining Chuck preserved the call window. Staged Todd's time on his own Route 34 and separately removed signal for Vance. Both showed the corresponding restriction and neither call arranged a fight. Opened Parry on Friday via the week strip. No physical Thor session or completed rematch battle in this check.
- DS adapter and 72 Moments checks passed. Older compatibility suite has 255 passes and the same 210 baseline failures.

## Kurt and Buena, Recomp 0.4.23

- Gen 2 has calendar rows for Kurt and Buena. HeartGold now reads the native order, item and daily flags. With the Slowpoke Well quest staged as complete, tapped Kurt via Explorer in Azalea, gave two pink Apricorns in the native box by touch and saw two Love Balls pending. Advanced the host date in memory, collected exactly two via a second conversation and checked that the row cleared.
- Reproduced a separate radio defect. The official tuner started the station audio then immediately closed its dialogue, so the password was never heard. While the Gear radio card is active the mod now runs the native programme text with no second audio output. The host still controls station tuning and audio. No password is supplied or daily flag set by the mod.
- With both cards staged, tuned preset 4 on Route 34 during the live 23:00 slot, saw the password and checked the native heard flag. Placed the player in front of Buena on Radio Tower 2F, tapped through Explorer and answered by touch. Correct gave one point and a Poké Ball, incorrect gave no point. Both consumed the daily attempt and both reset after a simulated day change. Compared the calendar before listening, after hearing and after answering. Verified preset cycling, stop, Rocket takeover, no signal and incoming calls. Audio was disabled for these offscreen tests.
- Automated checks cover all seven ball types, 24 broadcast hours, missing cards and tower takeover. DS adapter and 72 Moments checks passed. Older compatibility suite still has 255 passes and the same 210 baseline failures. Android timing and touch remain unverified.

## Apricorn trees and walking feedback, Recomp 0.4.23

- Gen 2 Explorer had fruit cards and daily calendar counts. Reproduced two identical bare trees on Route 33 in HeartGold. Tapping the old person markers already triggered the native tree script. With Berry Information enabled, Explorer now shows the native fruit sprite and a card with the cartridge name, daily status, location and pickup action. The region detail view uses the current sprite and retains direct interaction.
- In the desktop host, used a disposable player on Route 33 at (471,477). Tapped the adjacent pink and black trees separately, walked to (471,475) and (472,475), and advanced both native scripts by touch. Received one of each. The first bare tree stayed marked picked while the second remained available. Tested the region map separately with the black tree.
- The host can remove a fruit when its colour compartment is full. Added a preflight check for Gear routes. Tested no box, 99, 98, stale script identity and same-day repeats. A simulated backwards day change kept the tree picked. Advancing to the next day restored pickup. With Berry Information off the hints and calendar rows were gone. Native tap-to-talk remained possible, with a full compartment blocked. Physical game controls still follow the host.
- With a box, the calendar counts unpicked trees with room in visited areas. Verified two on Route 33, then staged all exterior maps visited and paged through 31 trees across six pages. Filling all colours cleared the row. Leaving only pink available showed four, then three after one was marked picked. Compared live object coordinates, labels, sprites and picked state for all 31 trees and seven colours by iterating host maps. Only the two Route 33 trees were harvested through the full touch flow.
- Explorer and the region detail map now retain the reason for refused targets. Tested Need Space, Need Badge and Need Surf. On Route 34, both views stopped at (358,417) on water with the move and badge. Explorer returned to shore at (366,417).
- DS adapter and 72 Moments checks passed. The older compatibility suite still has 255 passes and the same 210 baseline failures. Tests used accelerated game ticks, simulated touch and isolated in-memory changes. Android input and timing remain unverified.

## Berry Pots and Calendar, Recomp 0.4.23

- Gen 3 already exposed harvest timing and water reminders. The HeartGold calendar showed zero berry rows with three active pots. With Berry Information enabled, it now projects the native pot clock on isolated copies, including mulch effects, ripening, regrowth and expiry. It lists pot numbers, item names, yields and moisture at or below 50%. Harvest estimates use the weekday and clock, with durations rounded up to whole hours for intervals of an hour or more. No time, inventory or pot state is written by the calendar.
- In the desktop host, tested every berry item from 149 through 212 with all four mulches and without mulch. For each of 320 combinations, checked the forecast at two minutes elapsed, one minute before ripening, and at ripening against the native update and yield. One year later the last plant had expired in both views. The harness advanced only the pot clock on a disposable profile.
- In a separate touch run planted Cheri. The calendar reported 720 minutes until harvest. Six simulated hours later it requested water while the stored plant remained at stage 1. Opening the case produced stage 3. Watered from 10% to 100%. Six more hours later the calendar predicted five berries at stage 5 while the stored stage was still 3. Opening the case confirmed five. Picked by touch, inventory went from one to six and the calendar row disappeared. A recent notification can remain on screen for its normal display duration.
- In German opened watering details, an 18-minute forecast, the next weekday's 12-hour forecast and a combined harvest for two pots. Item and case names follow the USA cartridge. Verified both Home calendar sizes switch from the earlier harvest to ready, then back to the later Clefairy event. Checked the aid switch, Saturday rollover, relative event ordering and isolation from Gen 5 in adapter tests.
- Rechecked the stalled long-trip battle driver. Both Gear and Full displayed No PP and refused the empty slot without consuming a turn. Selecting SmokeScreen spent one PP and one turn. The old driver kept pressing the same exhausted attack.
- DS adapter and 72 Moments checks passed. The older compatibility suite still has 255 passes and the same 210 baseline failures. Physical touch, suspend and real-time growth on the Thor remain unverified.

## Longer walking journeys, Recomp 0.4.23

- From Route 34 (367,417) the old search exhausted 24,000 cells before New Bark. In a diagnostic run with a higher ceiling it needed 519 batches of 48 cells. The shipped ceiling stays at 24,000. Skip isolated single-return rooms only when the return matches the entry and the room is not the destination. Prioritize progress toward outdoor destination cells. This heuristic may choose a longer path. Use the original breadth-first ordering without a known outdoor matrix.
- The Cut and Rock Smash fixture now found New Bark in 406 batches and Route 35 in 24. With Surf enabled and Sudowoodo cleared in memory, New Bark took 458 batches. With the tree still present and no Surf, Ecruteak remained blocked. These are counts of search yields in the desktop host, not frame-rate measurements.
- Reuse the next segment only on matching map, elevation band, position, lift and travel state. Replan on battle, field action or unexpected landing. Ran from Route 34 through Ilex Forest, Azalea, Union Cave, Violet, Cherrygrove and into New Bark at (672,402) on a disposable save with a level 60 lead. Started the trip via Gear's journey function, handled trainer commands and declined a phone number via simulated touch. Also ran to Route 35 after an injected Pidgey battle and a trainer fight.
- On Route 35 fast text stopped at a trainer's introduction before the number question. Allow the host to advance preceding pages synchronously. A staged multi-page prompt stayed unanswered until a touch on No, then travel resumed. DS adapter and 72 Moments checks passed. Same 210 failures as the older 465-case baseline. Long paths, scripted obstacles, alternative party setups and device performance need further coverage.

## Cross-map touch destinations and outdoor previews, Recomp 0.4.23

- Compared with the earlier generations' travel targets. Reproduced the missing action for a known indoor item in the Route 32 Explorer. Added routes to visible items and identified item gifts from Explorer, its inside and entrance views, Stamp Book locations and the region detail map. The map can also target people and readable signs across doors. Hidden item markers are excluded. Test setup staged positions, visits and unclaimed rewards on a disposable USA save. The Map tests opened the current detail view directly. Door taps, subsequent selections, Start and interactions used desktop touch input.
- From Route 34 tapped the Day Care door, then the lady in the room preview. Walked through the entrance and up to the counter at (3,7). Reached the deposit question and declined. In reverse, tapped the exit from inside and the sign on Route 34. Reached (366,411) and read the Day Care text.
- On Route 32 selected Old Rod at the entrance and inside in the Stamp Book and Explorer. Tested both accepting and declining. From the region map, Back on the departure screen kept the selected NPC and did not move the player. From the warehouse walked into Goldenrod department store basement and collected one Amulet Coin.
- Transfer stable map, object, script and item identifiers. Stop the journey before invoking the host's final approach. An altered script id or an already claimed rod stopped at the doorway without a conversation. Disabling gift hints still shows the person, with no reward or item metadata. Unit checks also cover changed permissions, identity, missing targets and waiting for the new map origin.
- A detached Route 34 preview used the flat collision colors even after waiting. Large exterior previews now use their own scene and warm one visible land cell per refresh, with a maximum of eight 256×256 canvases and twelve cached land models per preview. Compared the Day Care roof, trees, water and grass. Verified detailed Great Ball placement on Route 32 and release of the detached renderer when leaving the Stamp Book location. The schematic remains available while loading and on render failure.
- Scope limits include distant route search, event-driven warps, actors that only appear via entry scripts and changes in visibility while travelling. Android timing and physical touch remain unverified.

## Item exchanges and multi-step deliveries, Recomp 0.4.23

- Reproduced an empty Items tab in Mr. Pokémon's house while carrying the Red Scale. Added the Red Scale encounter receipt and the Exp. Share exchange, the Lost Item and Pass, the Route 34 Power Herb and both Kenya delivery rewards. Item exchanges show their required item. The Red Scale battle is tracked as optional and cannot be started from the item button.
- Used isolated desktop sessions with staged map positions and prerequisites. Tested the Red Scale story gate, missing receipt, missing scale, owning another Exp. Share and removing the reward after collection. A refusal retained the scale. Accepting gave one Exp. Share and removed the scale. The stamp changed after the exchange.
- Tapped Go Talk at the Vermilion Fan Club to receive the Lost Item. Moved the same test party to Copycat's room. Go Talk returned it and gave the Pass. Both checklist rows stayed complete. Copycat can use either of two actor ids for the same script and receipt.
- Borrowed Kenya from the guard via a map tap. With the same party, moved to Route 31, opened TM44 in Items, walked to the recipient and chose Kenya in the native party picker. Received TM44 and the party returned to two. Back in the gatehouse collected HP Up through Items. Quest variable 16660 went from 0 to 1 to 3 to 5. Tested the alternate full-bag recovery states with adapter fixtures. Walking between towns, a full bag in-game and mailbox recovery remain unverified.
- Staged the Route 34 reward at stage 2. Reading the stamp during the dialogue previously left Power Herb open even after receiving it at stage 3. Track relevant story variables, key item availability, party eligibility and time at the existing party refresh cadence. Verified a fresh done stamp after the conversation and the Exp. Share availability changes after losing and restoring the scale.

## NPC items, Violet Gym lift and Cianwood rescue, Recomp 0.4.23

- Reproduced an empty Items tab in the Route 32 Pokémon Center on the preceding build. Checked 104 field scripts with item-related commands. Matched 62 item entries to actors and scripts on 58 maps, including the 16 gym TMs. This is a catalogue check. Only the scenarios below were played. Variable prizes, repeat purchases, trades for other items and some story rewards still need separate checks.
- Used isolated desktop sessions with staged map positions, party, bag and event flags. Tapped Old Rod, then Go Talk and declined. No rod or progress. In a separate run accepted it, received one rod, saw flag 117 and the stamp change from open to done. Confirmed two Lure Balls from the second NPC, then removed both in memory and verified that flag 372 kept the row complete. Disabling Gifts hid both rows. Received Super Rod on Route 12 and TM29 from Mr. Psychic by the same touch flow.
- Only permanent key items with ownership checks use bag contents as receipts. Weekday siblings and battle-only rewards are optional. Recheck live actor identity, visibility, script, prerequisites and receipt at departure. The host handles dialogues, awards and inventory. No automatic battle from the TM button.
- At Violet Gym with no badge, TM51 was absent under the tested discovery settings. With badge and tower cleared, staged an unclaimed TM. A direct route worked upstairs but failed at the entrance. Game4 stops pathfinding at the lift and cancels walking during the ride. Gear now verifies both legs and requests a fresh path upon arrival. Walked from (15,27) via (15,20) to Falkner and received TM51. Invoking stopWalk during the ride left the player on the platform with no TM. Replaced actors are rejected in the adapter tests.
- In Cianwood Pokémon Center, checked the optional emergency Tentacool with one party member and empty storage. A stored Pokémon or second party member made it unavailable. Tapped the wandering NPC with the eligible party, declined a nickname and verified species 72 at level 15 in slot two and the caught goal complete.
- Physical Thor input remains unverified for this build. The PC runs use test saves and the USA game data.

## NPC offers, stamp receipts and trade display, Recomp 0.4.23

- Explorer and Stamps previously discarded the entire Pokémon reward category on DS. Identified NPCs by map, object and script in the HeartGold USA field events. Added 25 distinct entries across 19 interiors and caves. The two Power Plant layouts share one trade. Ten trades and two loans read species from the cartridge. Four eggs, six gift options including a single starter choice, and three repeatable Game Corner prizes use the same Explorer and stamp rows.
- Reproduced 0/0 in Violet with Bellsprout on the team. Opened the new Onix card and verified the requested species. The wandering NPC is represented once on the walking map. Turning off Gifts and Trades hid the offer without hiding the person. Tapped Onix in the prepared stamp detail list and verified the location preview.
- Used a temporary party member, tapped the moving NPC, accepted and selected Bellsprout. Previously the same film appeared twice. Now Game4 draws its main and sub screens separately. Verified Onix in slot two and event 113 changing the Violet stamp row from open to done after the film. Pokédex ownership alone does not close trades.
- Staged NPC visibility and used the field scripts via Explorer taps to receive Bill's Eevee, the Togepi egg and a loaned Shuckle. Confirmed species 133, 175 and 213, egg status, flags 149, 112 and 191, and updated checklist rows. At the Goldenrod prize counter, tested a 700-coin Ekans exchange with 2,500 staged coins. 1,800 remained. Repeatable offers are optional caught-species goals.
- Verified the female Dragonair requirement with four in-memory party variants. Steven's three starter options and subsequent trade count as two goals. A shared receipt records only one choice without assuming which species was picked. Unvisited and future offers are filtered through Discovery. Primo eggs are optional and show no hatchling identity.
- Full story paths, each individual exchange, all gate combinations and physical Thor input remain unverified. Item-only NPC gifts and the conditional emergency Tentacool are separate work. DS adapter passed. The older compatibility suite still has 210 failures out of 465, unchanged from baseline.

## Battle Bag and party controller input, Recomp 0.4.23

- Reproduced on the previous APK. After a denied Potion, Right moved the native command cursor while Gear still selected slot one. Confirm opened a different party menu. Game4 now forwards directions, confirm and cancel to the visible Gear picker. Internal BattleAPI confirmations and native party windows retain their original route. Desktop checks injected actions at Game4:action, not through a physical controller.
- Applied Embargo to the active Cyndaquil on a disposable team. Tapped Potion, then the active target. German UI showed ITEMSPERRE. Right removed the message and selected Rattata. Confirm healed the reserve from 10 to 30 HP and reduced stock from nine to eight. Retried at full health without Embargo via touch. NO EFFECT kept all nine and did not spend the turn.
- Staged a substitute and then an out-of-sight opponent. The host refused both throws. Checked the Bag titles, cursor and Back. Mixed touch, swipe and buttons from a refused ball to Ether. Back retained slot five. Rejected a full PP move, then selected Ember and restored 1 to 11 PP with one Ether. Unknown refusal reasons retain the generic fallback.
- Gear mode switched voluntarily to Rattata from the touch party list using Right and Confirm. In a separate trainer battle after recoil KO the forced list put fainted slot two first. Right selected slot one. Confirm opened native Shift, then Confirm deployed Cyndaquil. No mod errors.
- Core contracts, DS adapter, 72 Moments, 39,022 built-in language checks and 138 font checks passed. The older compatibility suite retained the same 210 failures. No Thor connection.

## Battle Bag catch estimates, Recomp 0.4.23

- Reproduced on the previous APK with a wild level 6 Pidgey and the Bag open. Simulated 19:00 to 20:00 inside the test process. Dusk Ball changed from 33.7% to 100% in the host snapshot while the Bag still showed 33.7% until a forced redraw. The battle revision and cursor stayed fixed.
- Compare item identities, counts and estimates only while Bag remains open. With the fix, Dusk Ball updated at 20:00 and returned to 33.7% at 04:00 without a tap. Setting the test foe to sleep and 1 HP updated all four visible estimates to 100%. Switching to Vanilla removed the estimates.
- Separate turn check with Leer in slot one. Tapped Bag, Back, Fight and Leer. After a normal turn, opened Bag again and verified Quick Ball went from 100% to 33.7%. In another encounter tapped the Quick Ball on turn one, verified stock fell from three to two and Pidgey was caught. No forced capture or roll changes.
- Core contracts, DS adapter and 72 Moments checks passed. The older compatibility suite still has the same 210 failing cases out of 465.

## Dark caves and Flash, Recomp 0.4.23

- Reproduced full terrain disclosure in Guide on the previous build. Placed a disposable player at Dark Cave (176, 5,25). Read the field weather and live Flash flag. Guide and Custom with the live map on now mask the Explorer. The Home widget switched from Guide to Vanilla (disabled), Everything (full) and back to Guide (masked). Verified that detached location previews invalidate cached full maps when switching back.
- On the live map a touch at (5,21) stayed put and a touch at (5,23) walked two steps. The local planner tests every step against the visible area. Tested automatic travel to (5,23) through the journey entry point. Without move 148 it stopped with NEED FLASH. With the move it lit the cave and arrived. Independently tapped Flash in Field Kit and checked the native flag, unmasked Explorer and enabled travel preview.
- Marked rooms visited in memory. Preview eligibility correctly excluded dark rooms 123, 121, 242, 108 and 452 and permitted lit room 243. Flash on 176 did not reveal the detached preview of 123. Weather 12 covered by unit test. No physical device check.

## Vs. Recorder and Battle Video playback, Recomp 0.4.23

- Follow-up to the previous Factory test. Loaded the one-win Rest save into a fresh process, placed the player in the Factory lobby and tapped the receptionist via Explorer. The field script supplied variable 16387 itself. Tapped Continue, declined a trade and verified the three rentals in battle two. Resuming consumed the suspended session in the temporary profile.
- Started a new Factory challenge at room 3. Used native rentals, unmodified battle HP, touch moves and forced switches. Won in 13 turns, tapped Record and confirmed saving to a disposable profile. Game4 validated the recorded commands. Reloaded in a new process.
- Before this fix the recorder menu appeared on both screens. Playback displayed the locked battle command grid below and a small Stop control above. Tapping the lower display did not stop playback. Split the two recorder screens and exclude its playing battle from Gear's live battle commands. Playable Frontier battles still use their command adapter.
- Opened My Video and the trainer profile, returned, started playback and tapped the middle of the lower display. Playback continued. Tapped Stop and verified the native stopped result. Replayed the recording through all 13 turns without a command grid or interruption. Exited to the field. Separately added key item 465 to the temporary inventory, opened it via Gear Bag, used playback and Stop and returned to Bag. No online recorder functions or real device audio tested.

## Battle Factory room choices and trades, Recomp 0.4.23

- Reproduced a blank lower screen under the post-battle Continue / Record / Rest / Retire menu. Exposed the room's selectable rows on the touch screen. Selections go to the host's upper-screen menu handler. Headers, margins, a changed prompt and page changes cannot confirm. A staged native twelve-row list reached the last row after forward, back and forward taps.
- Started the native room 3 script on PC with the original field team, including an egg in slot two. Chose rental balls 5, 2 and 4, declined the first confirmation and picked the last ball again. Entered combat, used Psybeam and returned to the room. Continue and Yes opened the trade. Selected Omanyte and Corsola, declined, then accepted. The initial rental already counted as one exchange. Verified the additional exchange and switched to Corsola in battle two. Fixed a false EGG label on that slot caused by the field egg. Separately declined retirement and the trade and checked that Omanyte stayed.
- Another run used the same team through seven battles. Opposing reserves were set to zero HP and leads to one HP to test transitions. The first strategy stalled against Sharpedo. Checked its immunity on the move grid and chose Mud-Slap in the completed run. Declined recording, exited and read both streak counters at 7 and the continuation flag after a process restart.
- Chose Rest after one win in a separate disposable profile. The host saved and returned to title. On cold start verified the saved challenge and supplied the reception script's resume variable 16387 before opening room 3. Continued from the three-row menu, declined trading and verified all three rentals in battle two. Direct room entry without the variable instead starts a new challenge. No reception or Battle Video storage coverage in these runs.
- In a Tower Double Battle, staged both leads at zero HP and invoked native refill. Chose Rattata, verified the reordered second replacement menu, then chose Cyndaquil. Both were active at the next command prompt. These are control tests with staged battle states, not full-difficulty playthroughs.

## Frontier battle controls and rental parties, Recomp 0.4.23

- Entered the native Tower battle command with a staged Frontier room in child state. The room remains in game.pc, so the ordinary API reported a locked prompt throughout the command phase. The adapter now uses the same Game4 BattleAPI for the active battle child and routes actions through the room. Animation, prompt, stale revision, replay and switch checks remain native. No engine files changed.
- With Cyndaquil, Rattata, Pikachu and Zubat in the temporary party, chose Pikachu, Zubat and Rattata in that order. Verified the three touch rows and switched to Zubat. Checked rejection of a stale Run intent. The Bag gave the native refusal. Declined forfeiting via the lower screen and returned to commands.
- Multi Battle with an NPC partner showed just the two selected party members. Closed the team list, chose Tackle, tapped an opponent and reached action resolution. In the Factory, used the host's generated rentals and selected indices 4, 1 and 3 (zero-based). Compared all three species and levels with the generated records and switched to the last rental. The field lead remained Cyndaquil.
- These desktop scenarios started at battle entry. Reception, partner selection screens, full streaks, trades, simultaneous knockouts and physical Thor input remain unverified here.

## Dome reception, persistence and Explorer outfits, Recomp 0.4.23

- Using the previous fa3d9e5 APK payload, placed an isolated player inside Dome 1F at (23,14) and tapped the receptionist at (23,8). Walked to (23,10), completed Whitney's introduction and tapped again after the transition. Used Join, Jump Course and Yes. Cancelling team selection returned to Explorer with zero participation and point changes.
- In the full run the desk script changed clothes, started the selector and restored normal clothes after the three events. The team won with 349 points. The receptionist awarded a further 100. Saved, restarted the process and checked 449 points, the 349 course record, one victory and three Jump medals. Tapped the receptionist again. Welcome opened without replaying the introduction. Exit returned to Explorer.
- The initial artificial team used the starter's experience and failed the game's normal save validation. Before each successful save restored the original party, retaining the native results. In a separate direct-entry run checked the 338 record after cold boot, all three medal recipients and Return on all four records screens. Used temporary desktop profiles only.
- Opened both points shops directly. With 338 points a 500-point card was refused. Declining a 200-point Apricorn did not charge. Accepted once, then verified repeat refusal and 138 remaining. Added 362 temporary points and bought card 01 for 500. The duplicate was refused. Cash stayed at 6,000.
- The public player image stayed in normal clothes during a Rocket disguise and the track suit. The map now uses the field outfit without advancing scripted handoff poses. Compared both player sprites in normal clothes, disguise, suit, restored clothes, bike and surf on Explorer, its Home widget and live travel preview. Used staged states without changing tile or forcing a redraw. These are appearance checks only.

## Pokéathlon team selection and full courses, Recomp 0.4.23

- In the previous APK dragging Cyndaquil into the first team position sent only the final tap and left the slot empty. The selector now picks up at the initial touch and uses native held coordinates until drop. Focus loss and cancelled drags return a held choice without committing. Page arrows, Cancel and Yes/No still act on release.
- Tested moves between team slots, interrupted removal, dragging back to the party, both box arrows, rejecting the last pick and quitting without points or participation credit. An Egg stayed ineligible. Took Pidgey from Box 1 slot 30 and two party members into the same team. Checked that the boxed member still occupied its original storage slot.
- Started the native course selector directly over Explorer with a disposable party. Completed all five standard courses using scripted touches and accelerated game ticks, including team selection, event intros, all 15 rounds, results and awards. Each credited exactly the returned points and one participation and returned to Explorer. These runs finished fourth. Winning medals, the Supreme option and the front desk script remain unverified.
- DS adapter and 72 Moments checks passed. Same 210 failures in the 465 older cases. Desktop only.

## Pokéathlon input, Recomp 0.4.23

- In Lamp Jump the lower screen showed the correct event but a held press and drag produced no native pointer until release. Game4 received only the endpoint. Gear now supplies live positions via the event UI's finger callback. Up to four flicks can wait for the next game ticks. Each includes its initial position, final position and a released tick. Hurdle Dash still takes a lane tap.
- Opened all ten native events directly in desktop LÖVE using a disposable three-member team and native opponent teams. Each counted one instruction. Nine stylus events reported the finger moving from y=113 to y=145 then released. Hurdle Dash counted its single lane tap. Verified the lower play areas visually.
- A single fast flick in Lamp Jump produced a jump. Flicking both outer Pokémon before the next game update produced two jumps. The shared trampoline affected the height of adjacent jumpers. For adjacent gestures checked the individual launch impulses separately. Also tested a focus change mid-press and before a queued flick was consumed.
- DS adapter and 72 Moments checks passed. Older suite unchanged at 255/465. No full course, scoring, awards, Android latency or physical touch calibration claims.

## Interrupting companion gestures, Recomp 0.4.23

- Reproduced an old release committing a walk after focus loss on Route 34. Pressed (363,417) at (367,417), hid and restored the window, then released. Before the fix the player walked four tiles. After the fix the player stayed put until a fresh tap reached the same destination.
- Connected Game4's releaseTouches to companion cleanup. A drag on the player with no subsequent release now finishes the current step and stops at (366,417). A confirmed running journey continued from there to (363,417) and reported ARRIVED. No persistent save changes.
- In the Silver battle an interrupted Fight press left the main menu on turn zero. A new press opened moves. Interrupted the native Map zoom button, Map drag and Radio knob. Each captured gesture cleared, and a fresh zoom, pan and radio drag worked.
- Desktop LÖVE used focus(false), visible(false), visible(true), focus(true), hiding the driver flag only during the pause callbacks so Game4 entered its normal paused state. Android process eviction, physical display reconnect and on-device timing still require hardware testing.

## Battle party order and free changes, Recomp 0.4.23

- Reproduced a wrong selection after switching to Rattata against Silver. On forced replacement, Game4 put the fainted lead first while Gear highlighted Cyndaquil. The Gear list now follows Game4's order and translates touch choices back to save slots. Partner rental lists keep native handling. Required replacements have no Back button.
- Played the free change after Gastly using a disposable level 60 Cyndaquil and a 1 HP Rattata. Checked rejection of the fainted lead and deployed Cyndaquil after a live knockout in both layouts. Separately forced a faint to test directional input and confirmation. Opened Summary and Check Moves from Shift and returned to the same selection.
- Cancelled by touch and via Up then confirm on CANCEL. Zubat appeared on turn one with Cyndaquil still active. Set style skipped the question. Baton Pass and U-turn each brought in Rattata on turn one. With a staged second faint in doubles, tapping the third card sent Pidgey to the second position, leaving Cyndaquil in the first.
- Desktop checks only. DS adapter and 72 Moments checks passed. The older suite has the same 210 failing cases. Frontier rentals and simultaneous double replacements still need coverage.

## Indoor Explorer framing and travel interruptions, Recomp 0.4.23

- Entered and left the Route 34 Day Care through the live door. The detailed terrain refreshed at rest on both sides. The previous indoor view spent much of the screen on empty padding. Explorer now uses the solid perimeter of a single 32×32 cell when the remaining rows are blank floor and contain no markers. It retains native coordinates, the same terrain texture and existing cache limits. Larger rooms still scroll.
- Checked six interiors on desktop. The Day Care now shows its 18×14 footprint at ten pixels per tile, up from eight. Dragging no longer pans the small room offscreen. Tapping the lady at (3,5) walked to (3,7) and opened the deposit prompt. In the Goldenrod Center the nurse at (8,11) opened the healing prompt from (8,13). Declined both via touch.
- Started a running trip from Route 34, simulated left input, checked that the player remained stopped and started the trip again. An actual night patrol trainer interrupted the route. Won by touch using a disposable level 60 test lead. Gear continued through Goldenrod and Gate 101, arrived at Route 35 (358,316), then returned to Route 34 (358,384). Checked the terrain without dragging after arrival.
- DS adapter and 72 Moments tests passed. Same 210 failures in the older 465-case suite. Device timing and other room layouts remain unverified.

## HeartGold Bag ordering and medicine, Recomp 0.4.23

- Added the missing native Move action as Order on Gear item cards. The lower display uses Game4 for placement and cancellation. The Gear list follows the destination page after a move. Antidote moved from slot 2 to 7, stayed there on cancel, then moved to slot 1. The count stayed at two and Last Used stayed empty. No ordering action on TM17 or Cheri Berry.
- Sacred Ash restored two fainted party members to 41/41 in one use. A second attempt with a healthy party kept the remaining item. Moved Sacred Ash to slot 5 while Last Used was visible. Gear returned to page 2 (four cards per page) with Sacred Ash still available from the shortcut.
- PP Up cancellation returned to the party without consumption. Chose Tail Whip from the four moves and checked a single boost. At the maximum of three boosts a further attempt did not consume another PP Up.
- Gear now distinguishes berries, key items and pure status cures using HeartGold's pocket and medicine data. Full Restore stays in medicine.
- Desktop scripted touch in isolated test profiles. DS adapter and 72 Moments tests passed. Same 210 failures in the older 465-case suite.

## HeartGold field items and evolution over the Bag, Recomp 0.4.23

- Reproduced a stuck congratulations message after Cyndaquil evolved into Quilava via Rare Candy. Game4 routes pointer events to the still-open field Bag before the visible evolution. Send lower-screen pixels to the active scene in that case. Verified both Rare Candy and Water Stone (Eevee to Vaporeon) return to the Gear Bag with one item consumed.
- On a disposable desktop party with four test moves, opened Medicine in the Gear Bag by touch, used Rare Candy, checked both Gear stat pages, attempted to forget Surf, then replaced Tail Whip with Flame Wheel. The Bag showed one candy left. Tapped Last Used, brought Quilava to 20 with the second candy and verified the zero-count item and shortcut disappeared. An Egg and a level 100 recipient both retained the initial count of two.
- Holding a finger while advancing the first stat page with A previously skipped totals on release. The native item task now distinguishes each stat page, message, question and move confirmation. A fresh tap on the bottom edge of Continue advanced normally.
- DS adapter and 72 Moments tests passed. Same 210 failures in the older 465-case suite. Desktop simulation only.

## Cancelling pending native touch across display changes, Recomp 0.4.23

- Pressed Forget a move during a native battle reward prompt, temporarily simulated another module owning the display, restored Gear and released. Before the fix, the delayed release accepted the prompt. The battle split also remained active during the interruption.
- Clear pending native taps when the field display becomes unavailable and disable the battle split on module takeover. Repeated the test both with module takeover and with separate display detection forced off before returning to combined mode. The choice stayed unchanged until a fresh tap. Desktop simulation only, no physical disconnect.
- DS adapter and 72 Moments tests passed. The older suite has the same 210 failures out of 465.

## HeartGold battle stat gains on the Gear screen, Recomp 0.4.23

- Previously Gear dimmed the battle commands during both level-up pages. The existing Gear Level Up view now reads the six actual before/after stats from Game4. The first page shows increases and the second shows totals. Both advance with a tap on Continue.
- Cyndaquil reached 19 with +2/+1/+1/+2/+1/+1 and totals 46/27/21/33/26/32 in the order HP, Attack, Defense, Special Attack, Special Defense, Speed. Continued to the move choice and replaced Tail Whip with Flame Wheel.
- Gave Exp. Share to a benched Rattata named BENCH one EXP below 19. Checked both pages against the upper display, including unchanged Defense. Gear used Rattata's icon and stats even though Cyndaquil was fighting. Standard and Full Gear tested on desktop.
- DS adapter and 72 Moments tests passed. The older suite has the same 210 failures out of 465 across Gen 2 and Gen 3.

## Evolution and move replacement in HeartGold, Recomp 0.4.23

- In isolated desktop runs, set the active Pokémon one EXP short of leveling up with four test moves (including otherwise unobtainable moves). Used Gear to win a wild battle and advance both pages of stats. Cyndaquil reached level 19, tried to forget Surf, got the HM refusal, went back and replaced Tail Whip with Flame Wheel. Surf stayed in slot four.
- Reproduced the separate evolution scene leaving a dimmed Home screen below and moving the move decision onto the top display. The adapter now splits that scene while Gear is connected, forwards touch through Game4, and shows a continue arrow when the upper text waits. A release spanning two prompts or move pages cannot commit a choice.
- Metapod reached level 10 in battle. Advanced the evolution via touch, selected Tail Whip and replaced it with Confusion as Butterfree. In a separate run backed out of the list and confirmed giving up Confusion. Both returned to Route 34 with the expected four moves. A third run using the native B action during the animation retained Metapod and the initial moves.
- DS adapter checks including disconnect and stale releases passed. Moments 72/72. Older 0.4.22 differential suite 255/465 with the same 210 failures. Desktop touch simulation only.

## Back on the second command of a HeartGold double battle, Recomp 0.4.23

- Reproduced an unusable Run key when choosing Rattata's command after Cyndaquil. Game4 rejects that request. Gear now shows Back for the second command if the first ally can fight. Touch checks the prompt, active battler and revision before tapping native B. This lets Game4 discard the queued command and restore the first ally.
- In both standard and Full Gear, opened Ember, cancelled the target picker, cancelled moves, then picked Ember against one foe. Tapped Back and verified the command queue was empty. Selected Quick Attack against the other foe, checked the new queued move, then cleared it with Back. Zero turns, no mod errors.
- With the first ally temporarily at zero HP, slot two retained Run. Tapping it triggered the native trainer battle refusal and stayed on slot two. Adapter checks reject a stale revision, a fainted first ally, a wrong command slot, a move list and an open Gear panel.
- DS and Moments tests passed. Older 0.4.22 differential suite 255/465 with the same 210 failures. Desktop touch simulation, not hardware.

## Move card controls and preferences on Recomp 0.4.23

- Disabling Extra Move Data left an arrow that appeared to open details but actually used Leer. Now the standard card only shows a detail arrow and power/accuracy values when the setting is enabled. When disabled, the whole card is the move button. The native party screen remains separate.
- Added the existing physical and special badges to HeartGold battle cards. Status moves have neither. Verified all four settings combinations for move details and type hints. The STAB star and arrow now fit together within the detail hit area. With both enabled, separate taps on the Ember star and arrow each opened the detail screen at turn zero. Tested in desktop LÖVE with temporary preferences.
- Added a DS model regression for independent controls and category names. DS and Moments tests passed.

## HeartGold move details on Recomp 0.4.23

- Reproduced generic Disabled and No details available on the lower display for Taunt and Torment. Gear now reads the same move text bank as the native Summary. With the USA cartridge and desktop Pokégear font, 1 of 467 descriptions exceeded three lines at 196 pixels. At 204 pixels all 467 wrapped in two or three lines. Inspected Volt Tackle and Ember via Party → Moves. Text follows the game language. Classic layout still has a two-line limit.
- Battle details ask HeartGold for the current reason on the selected move only. The read-only formatter avoids calling Battle:_text, which would report held items and abilities to the AI. Stale move IDs and empty PP do not request a reason. The grid retains compact status labels.
- In a wild battle, used temporary restrictions and moves. Opened Leer under Taunt, Ember under Torment, disabled SmokeScreen and Quick Attack without PP. Tested Fly under Gravity, Recover under Heal Block and Ember with Choice Band locked to Tackle. Checked the notices, move descriptions, return to moves and return to commands without spending a turn. Tested Taunt and Torment again with Full Gear. In a separate all-zero PP battle Fight selected Struggle.
- DS adapter checks, including a read-only refusal fixture, and 72 Moments checks passed. Older 0.4.22 differential suite 255/465 with the same 210 failures. No Android run.

## Finishing interrupted Store animations on Recomp 0.4.23

- Installed Steps by touch from the final Buy page. A 720 ms pause during the install animation left the green circle blank on resume until another repaint. The app opened normally. Repeated with simulated touch and a paused desktop update loop.
- The shared skin now requests a final repaint after a missed entrance or selector animation. Verified the shoe icon immediately after the pause. With motion disabled the icon was present throughout. This exercises a missed frame window, not Android suspend or device reconnection.
- Added seven checks for animation completion and idle repaint behavior. Both older Red and Crystal motion tests passed 520/520. DS adapter and Moments checks passed. Older 0.4.22 differential suite 255/465 with the same 210 failures.

## HeartGold save isolation on Recomp 0.4.23

Used a separate desktop data directory with copies of three test slots. Wrote the copies with Game4:write, restarted through Game4:restart and selected slots using the host SaveData API and openSlot. No supplied saves were edited. These checks cover the host lifecycle, not navigating the launcher.

- Reproduced two cross-profile actions. After leaving Steps open in slot 2, slot 3 could still reset 333 to zero despite having Steps uninstalled. A pending Remove in the slot 1 Store survived a switch and uninstalled Steps in slot 2 instead. Restored the package in the test copy.
- Continue now starts on Home for the modern Gear layout or Map for classic. Discard pending app actions, touch selections and Store confirmations. Verified the former Reset coordinate now opened Tools without changing 333 and the former Yes coordinate opened Map without removing Steps. Added a lifecycle regression to the DS adapter test.
- Cold started and switched 2 → 1 → 3 → 2. Verified nicknames, 222/111/333/222 steps and the notification marker belonging only to slot 2. The notes count changed to one only in slot 3. Left the Egg summary, inspected Goldenrod Center and Route 34, then changed profiles immediately after starting a trip. The next player stayed at (367,417) without a route.
- DS adapter and 72 Moments checks passed. Older 0.4.22 differential suite 255/465 with the same 210 failures. Android slot selection and suspend remain unverified.

## Step counter and custom disclosure on Recomp 0.4.23

- Seeded temporary counters near milestones. Four native Route 34 movements took Gear from 9,998 to 10,002 and advanced the target to 20,000. With Journey Counters disabled the old detail view displayed a misleading 10,000 goal and tapping Reset silently erased the hidden total.
- Hid the goal and Reset while counters are off and guarded the touch handlers in both layouts. Replayed on the Pokégear skin. A tap at the former reset position preserved 10,002. Four steps back while hidden showed 10,006 on reveal. Visible Reset then correctly restored zero.
- Mounted the bicycle via Home, rode four tiles from 99,998 and read 100K on Home and 100002 on tap. Reset, returned to Home and verified zero. DS adapter and 72 Moments checks passed. Older 0.4.22 differential suite 255/465 with the same 210 failures. Desktop simulated touch only.

## HeartGold Trainer Card and signing on Recomp 0.4.23

Compared the native TrainerCard with Gear on desktop. Used temporary flags, catch records, play time and Frontier streaks. No achievement, score or signature was saved to the supplied profiles.

- Reproduced Hoenn rank colors on HeartGold, including identical gold frames at four and five stars. Compared all six native cards. Gear now uses red, blue, green, purple, silver and black frames for zero through five stars. Kept the Gear layout. Inspected both regional badge pages with all badges enabled and shortened clipped labels by dropping the repeated Badge suffix.
- With all 493 species marked caught the old Gear card showed 256/256 from the regional Dex. Trainer now counts all recorded catches like HeartGold, independent of the Dex tab. Checked the pre-Dex placeholder, ID 00007, 16/16 badges and the native 999 hour display cap.
- Restored score, adventure start date and Hall of Fame debut time alongside the native date and link records. Checked large numbers, a missing debut and empty profile defaults, including that reading them did not initialize absent player fields. Compared dark C-Gear and Pokégear layouts. Native captions and dates follow the USA game language.
- Opened the native card from the test driver. Flipped by tapping, entered the signature pad, drew two test strokes, confirmed, then declined the overwrite prompt. The mark remained unchanged in memory. Left the native card by touch and saw exactly one point on Gear's records page.
- Adapter checks passed. Older 0.4.22 differential suite 255/465 with the same 210 failures as baseline. No physical stylus or Android verification.

## Home editing, storage and unavailable shortcuts on Recomp 0.4.23

Desktop LÖVE, synthetic touch on a disposable copy of the Route 34 profile. Only Home preferences in that copy were saved. The test moves and HP changes existed in memory.

- Holding Map and dragging onto Tools previously did nothing on the first attempt, then switched pages in edit mode. The held gesture now swaps tiles in both cases. Checked a drop over a remove badge, a rejected swap into a full row, normal swipes and two-tap swaps. Releasing a held tile over a badge does not delete the destination.
- On a second isolated profile, selected Map, swiped to page two, placed it there, restarted, and moved it back by tapping the destination on page one.
- Long-pressed Home, swiped to the empty page, tapped +, switched to Widgets, swiped and added Milk Drink. Cold started, moved the tile to the lower plus slot by dragging, restarted again and returned it to the upper slot with two taps. Removed it with the minus badge and confirmed a cold start with the original six tiles.
- A saved Milk Drink shortcut without the move in the party used to appear active. Verified the disabled gray shortcut, fallback to Field Kit, automatic activation after adding the move, healing Rattata from 1 to 9 HP and deactivation when the move was removed. Its position stayed unchanged.
- Home runtime 799/799 in both Red and Crystal fixtures, including cancel and out-of-bounds drops. DS adapter passed. Older differential suite 255/465 with the same 210 failures as baseline. Physical touch on the Thor remains unverified.

## Home widgets and field prompts on Recomp 0.4.23

Desktop LÖVE with temporary Home layouts, field moves, items and badges. Taps were injected through the touch interface. No edits to either distributed save.

- Exercised Bag, Store, Steps, Stamps, both Day Care, both Calendar, Explorer, both Shiny, Party, Team, Dex, Trainer and Map widgets. The Team heading opened Party and the second portrait opened the Egg summary. The Johto Dex showed 1/256. Phone, Clock and Radio entered their cards and Back returned to the grid. Map Card is covered separately below.
- Stamps stayed at Unknown Area for more than 1,400 frames while the background scan had yet to reach the Route 34 gatehouse and Day Care. A tap opened Goals. Gear now prepares one missing map per 50 ms background interval while the widget is visible. The location is shown immediately. Early and normal taps both selected Route 34 details. With a scripted change to Goldenrod City the 31-map group filled in without input. Returning to Route 34 required no more group reads. A single background read took up to about 3.8 ms in one desktop run. Android timings remain open.
- Milk Drink and Softboiled widgets previously showed the right picker but taps hit Home underneath. Now the two transfers took Cyndaquil from 44 to 36 to 28 HP and Rattata from 1 to 9 to 17. Back cancelled without healing. Holding an empty slot above the widget did not start Home editing. Teleport No stayed on Route 34 and Yes went to Goldenrod (352,369).
- Bicycle toggled riding on and off. Fly opened destination selection. An unusable Rock Climb fell back to the Field Kit. This run does not cover every usable move at its required terrain.
- DS adapter passed including bounded warmup. Home runtime 792/792 in the Red fixture. Older 0.4.22 differential suite 255/465 with the same 210 failures as baseline.

## Rebinding notices, PC storage limits and languages on Recomp 0.4.23

- Reopened the test slot with a fresh player record, simulated different daycare step counts in memory and ran the save UI reload. The previous APK generated two false growth notices (Ditto and Rattata, 18 to 34). Gear now resets polling history when the player changes, even if the DS save wrapper is reused. Reload produced no growth notices. Advancing only Ditto to 41 then produced one.
- Tested the native PC on desktop with temporary teams and 30 filled slots. Tapping Deposit in a full Box 1 kept the two party members and all 30 records. Confirmed the warning, selected Box 2 and deposited Rattata in slot 31. With six in the party, Withdraw reported a full team. Dismissing it returned to the selected record with six in the team and 30 boxed.
- Opened Egg details with the language option supplied in memory for English, German, Spanish, French, Japanese, Italian and Brazilian Portuguese. All displayed the estimate and ten cycles. Species names follow the USA ROM. No claim about every translated screen.
- DS adapter passed. No changed failures in the 465-case differential run (255 passes).

## Day Care notification timing on Recomp 0.4.23

Traced the blocked tab tap below to a false waiting-egg banner. The host emits breeding.egg_created when it gives the player a gift or hands over a collected egg. Gear now watches the actual pending egg in HeartGold while the field is free. Other generations retain the existing event.

- Repeated the gift test with the German UI. The first tap opened Eier, the fourth returned to Pension and the fifth reopened Eier. No banner covered the tabs.
- Temporarily boarded Rattata and Ditto through DayCare.put. Advanced the native check loop until success twice, collecting between attempts. Saw exactly one alert for each waiting egg, none for either collection and no extra alert when receiving an unrelated gift during the second wait.
- DS adapter and notice source checks passed. The older differential suite has the same 210 failures as baseline.

## Party, Day Care and Pokérus on Recomp 0.4.23

Desktop LÖVE with the Route 34 save, temporary team, date and information settings. No changes written to the supplied saves.

- Before the fix, tapping the Togepi Egg and Stats showed dashes for both steps and cycles. The summary now uses the same native estimate as Day Care. Verified 2,805 at ten cycles, 2,779 after 26 native steps and 1,504 with Flame Body. Checked hidden, progress only, species only and both settings.
- Added a Rattata Egg through Egg.give. Set three cycles, Magma Armor, December 25 and step phase 240. Both models gave 1,396 and 706. The first early tap did not change tabs. After allowing the opening UI to settle, the German Eier tab opened on the first tap and both estimates matched the visible team details for Rattata. Egg.step triggered on step 706. Ran the hatch sequence, declined a nickname and reopened Stats. Level 1, no remaining egg fields.
- Injected Pokérus values 18 and 16 on Cyndaquil. The Stats badge appeared in active and cured colors. This checks display, not infection or transmission.
- DS adapter passed. Day Care model passed 30/30. The older 0.4.22 differential suite passed 255/465 with the same 210 failures as baseline. Android hardware still pending.

## Live battle types and double targets on Recomp 0.4.23

Desktop LÖVE, controlled wild and trainer encounters with temporary moves, weather, IVs, held items and options. No edits to the distributed starter save. Multipliers describe the type chart as in Gear on Gen 3. They are not damage predictions and do not account for all abilities or field conditions.

- Before the change, Ember activated Color Change but Gear still showed Kecleon as Normal and Water Gun as neutral. Now Full Gear, move cards and Info show Fire, with Ember at ½× and Water Gun at 2×. The species record stayed Normal.
- Tapped Conversion on Cyndaquil against Magikarp. Full Gear showed Water and the same-type bonus moved from Ember to Water Gun. The Dex type stayed Fire.
- In Info, forced the second foe's types to Water during a double battle. The picker initially kept Fire even when the detail page correctly said Water. Both now show Water with Electric and Grass weaknesses. Returned by touch and selected Gastly, which retained Ghost and Poison.
- Double trainer battle with Gastly and Cyndaquil. Move cards no longer claim a single matchup for every target. Selected Ember, then Gastly by touch. Saw separate foe and friendly multipliers. Selected Tackle for the second ally. It showed 0× against Gastly and 1× against Cyndaquil. With matchup hints off the labels still distinguished sides without multipliers.
- Rain changed Weather Ball from Normal 50 to Water 100. A Flame Plate changed Judgment to Fire. An Oran Berry gave Natural Gift Poison 60. Repeated previews retained the item. Using Natural Gift consumed it once, activated Color Change to Poison, and cleared the preview. Checked Normalize, and Hidden Power with partner genes enabled and disabled. A mixed IV set produced Grass 37.
- DS adapter passed including sparse target ids, a second active ally, hidden hints, species isolation and Hidden Power permissions. Legacy differential suite remained at 255/465 with unchanged failing cases. Android remains unverified.

## Automatic escape and Safari travel on Recomp 0.4.23

Desktop LÖVE with temporary party moves, held item, abilities, speed and RNG. Started the trip through the Gear runtime and injected wild encounters on Route 34. Kept manual text for the night patrol. No test save was written to the Thor.

- Before the fix a faster Pidgey caused one failed Run despite available Teleport. Afterward Gear spent one PP, escaped and reached (363,417). With higher player speed, Run Away or Smoke Ball, the trip finished without spending PP. With no Teleport PP the forced failure returned control after just one Run.
- Shadow Tag, a hunt target and Stop if Uncaught all kept the menu open without spending a turn. In a separate chain, Teleport in slot two escaped the first battle. A shiny Pidgey spawned on the next step stayed at the menu with zero turns. A longer night trip resumed to (363,404) and waited for the officer's dialogue. This was not a completed Goldenrod trip.
- Entered Safari Zone and tapped grass at (41,52) with Both enabled. Gear previously spent a Repel there even though the Safari encounter path ignores it. Now all three remained. Normal automatic field use remains enabled outside the active Safari and Bug-Catching Contest sessions.
- DS adapter checks include switching battles between the two commands, disabling the selected move, zero PP and a shiny. The legacy runner still has the same 210 failing cases out of 465.

## Stamp Book tabs during area loading on Recomp 0.4.23

- Previously the whole app displayed only Loading Area directly after a Safari catch. Keep the three tabs clickable while the background job scans map objectives. Stale objective rows remain unavailable.
- Waited for the new-moment notification to clear. Tapped Goals → Stamp Book → Moments → Safari Catch → Back → Goals. The same background job continued during touch navigation. Goals refreshed with Route 34 and Safari Zone.
- Tested a controlled trainer loss and rematch with Silver's team reduced to Gastly. Set two allies fainted, the active Cyndaquil at 1 HP and the opponent ten levels higher. Chose Quick Attack for the loss and Shadow Sneak for the win by touch. Verified no awards on loss and four on victory (rematch, last standing, last HP and underdog).
- Reopened six independent profiles after cold launch of the 34331ad APK payload on desktop. Verified each album and tapped the first record. No Android run of this build.

## Stamp Book moments on Recomp 0.4.23

Tested with disposable profiles and controlled encounters in desktop LÖVE. Reset the Gear album only in each copy before the test. The changes preserve existing albums including entries from older builds.

- Caught 25 letters plus ! and ? using the host Unown registration functions. Seeing Z did not finish the alphabet. Catching Z did. A scripted shiny Gyarados on Route 34 earned First Shiny only. At Lake of Rage it also earned The Red Gyarados.
- A Safari capture with controlled rolls earned Safari Catch. Won the native Bug-Catching Contest with Scyther after setting Tuesday, speeding up play and advancing the timer. Read the actual scoring result before cleanup.
- Evolved Nincada with space and a Poké Ball, yielding Ninjask and Shedinja. Without a Poké Ball the party stayed at two and no stamp appeared. Triggered the host Pokérus after-battle check with a forced infection roll.
- Started a native roaming Raikou battle and tapped Bag and the only Master Ball. Confirmed capture, empty ball stock, and three entries for last ball, first throw on a legendary and roaming capture.
- Moments model 72/72. DS adapter passed. Legacy suite 255/465 with the same failing cases as baseline. The new Sinnoh legendary names and separate Safari/Sport Ball accounting have model coverage. Individual story encounters and every possible battle achievement have not all been played through.

## Route 47 terrain streaming on Recomp 0.4.23

The detail map initially had a permanent strip of flat fallback tiles on the east edge. Its viewport extended into cells 77/19 and 80/19 outside the field camera. A missing visible land model can now load via the host scene cache once per 120 ms refresh, without loading every neighbor. The preview follows the source revision. The eight-thumbnail cap remains.

- Selected the Route 47 pin by touch, opened Detail Map, picked the landing below the cliff, tapped Plan Trip and Start. The player reached (77,399) from (77,392). The earlier exact-point testing below exercised the planner separately.
- Compared the initial view before and after the fix. Both missing cells drew automatically, including the bridge, surf and boulders. Panned twice east and twice west. Only two more cold models were requested on the outbound pan and none on the return. The four isolated land calls took roughly 2–7 ms each on this desktop run. These figures exclude drawing and are not Android frame times.
- DS adapter passed including throttling, offscreen neighbors and map change. Older suite unchanged at 255/465. Fallback can still appear during loading, at distant zoom and on unsupported maps. Thor performance unverified.

## Autowalk over cliffs, whirlpools and waterfalls on Recomp 0.4.23

The map planner previously stopped at the Route 47 cliff even with Rock Climb and badge 15. It now predicts a stable landing, requests the real field action and plans again from the resulting position. Explorer sends straight taps across these obstacles through the same planner. Other taps keep the local pathfinder.

- Started exact-point journeys via the runtime using disposable positions and moves. Route 47 Rock Climb (77,392) to (77,399), Route 47 Waterfall (98,384) to (98,382), Route 41 Whirlpool (215,330) to (215,334). All three stayed at the start without their badge. All six outward and return legs reached the exact target with the badge. Both water legs kept Surf. This tests the planner, not the regional map picker.
- Opened Explorer and tapped the far side of each obstacle in separate runs. All three reached the requested tile and showed Arrived. Input was sent at normal speed after the opening guard, with fast dialogue and accelerated movement. Earlier taps sent immediately after opening at 5x were ignored. Diagonal taps, long holds, other walls, combinations on long trips and real device timing remain open.
- DS adapter passed. Same 210 failures in the older 465-case suite. Wireless ADB unavailable.

## Field Kit shortcuts on Recomp 0.4.23

Compared the Gear tool list with the native MenuMoves and WorldAPI actions. Added missing Rock Climb, Milk Drink and Chatter cards and widget definitions. Desktop LÖVE tests used temporary moves, badge flags and scripted positions. No changes were saved to the supplied profiles.

- Tapped the Gear card facing actual map tiles. Rock Climb descended from (77,392) to (77,399) on map 151. Waterfall ascended from (98,384) to (98,382) on map 151. Whirlpool crossed from (215,330) to (215,334) on map 95. Both water tests began and ended surfing. Each corresponding badge was removed first and the action was unavailable.
- Milk Drink changed HP from 44/1 to 36/9. Softboiled changed 36/9 to 28/17. Corrected level zero on the target cards and aligned touch bounds with the party cards. On a four-slot profile, selected the second donor, backed out, picked it again and healed Ditto. Only Rattata in slot three and Ditto in slot four changed from 30/1 to 24/7. The egg was absent from both lists.
- Chatter opened its field script and reached Preparing microphone. The test driver stubbed the recorder. Audio capture and playback remain untested. No automatic journey across these obstacles was tested here.
- DS adapter passed including egg exclusions. The older 0.4.22 differential suite passed 255/465 cases with its original 210 failures. No Thor connection.

## Touch search in the Gear Pokédex on Recomp 0.4.23

The criteria screen uses HeartGold's editor, text and measurement units. It is rendered in a separate canvas, leaving the field and the host Dex resume position alone. The result grid uses Gear's profiles and keeps its own index, separate from the totals used by Home. Tested on desktop LÖVE with synthetic touches and temporary seen/caught flags.

- Seven seen species in Johto. Sorted alphabetically, opened Cyndaquil and advanced to Hoothoot. Editing the search to R returned Rattata alone. Fire returned the caught Cyndaquil. An incompatible combination of two types, shape and ranges produced an empty result. Reset restored all seven. Leaving results restored the 256-slot index.
- Tested the Kanto lock before National Dex. In a separate fully caught National profile the Kanto filter returned 129 entries. Page two opened Pikachu and Back retained that page. Reset returned 493 entries. Compared the order of every row in all six sorts with the host Data search.
- Tapped and dragged both measurement tracks. A diagonal drag ending over OK stayed on the original track. Cancel restored the full height range. Both weight endpoints persisted after OK. A single tap on each height arrow moved its limit by exactly one step.
- DS adapter and 38,903 localization checks passed. The older 0.4.22 differential suite passed 255/465 cases with the same 210 failures. No connection to the physical Thor.

## Shiny Hunt and period changes on Recomp 0.4.23

- Desktop LÖVE, isolated profile. Set Rattata as target, bred Ditto with Rattata and hatched the received egg after 4,080 simulated steps. The hatch counted once. Restarted, started a forced shiny Gyarados using StaticBattle and saw one phase with the target still at one. Restarted during that battle and started a forced shiny Rattata. A third restart retained the completed hunt and both attempts. The original interface said two eggs. Mixed hatches and battles now use attempts in the app and widget.
- Held the Shiny Hunt screen open and changed the test hour through 19, 20, 4 and 10. The hint cache followed DAY, NITE, MORN and DAY. The shared clock now covers Stamp Book as well. With the app open, tested time-limited synthetic Route 34 goals at 3, 4, 9, 10, 19 and 20. Only the matching period was catchable at each hour. Checked Rattata at night in the Dex.
- Shiny model passed 71/71 and DS adapter passed. Same 210 failures in the older 465-case differential suite. Static encounters were triggered directly, without playing through the story. Physical controls and latency on the Thor remain unverified.

## Habitat map and time on Recomp 0.4.23

The visited-place list now uses the same DS clock as Explorer. The new Map key uses the host's encounter atlas when habitats and encounter details are enabled and the species is seen. The static map combines both marker phases. The location list still describes visited places and may differ from the map when unvisited places are enabled.

- Desktop LÖVE, disposable Route 34 save. Injected seen flags and set the in-game hour to 21. Tapped Rattata, Habitat, Map, Route 34, time and Back. The first list row and map opened at night. The player frame highlights a matching route beneath the sprite. Back kept the habitat list.
- With National Dex and unvisited places enabled in memory, Pidgey had seven Johto and six Kanto places by day. Tapped through Kanto night (none), morning (six), Route 1, all and Back. Disabling encounter details removed the map key.
- Compared ordered map IDs to the host for 493 species × 3 times × 2 regions, with both discovery settings. 54 rows visible in the restricted profile and 3,034 unrestricted. This checks data, not individual rendering of every species.
- DS adapter passed. The 0.4.22 differential suite passed 255/465 with the same 210 failures as the baseline. Wireless ADB reported no route to the Thor.

## Cry playback and size comparisons on Recomp 0.4.23

Gear uses the owning game's sound mixer and the host's detached Pokédex size renderer. The tests used desktop LÖVE with an OpenAL null output. Playback was measured on the source, not audited by ear. No audio or game artwork is included in the mod.

- Opened Cyndaquil from the starter save. Tapped Cry, followed the playhead and the signed sample trace, waited for Ready, replayed, muted SFX in memory and retried after restoring gain. At accelerated game speed the host's game-time wait could expire with the audio source still playing. Gear now guards against overlapping replays until the source stops. All 493 species yielded sample data. Only the test cries were played.
- Tapped Size and switched between height and weight. Checked both trainers and compared Cyndaquil, Origin Giratina, Wailord and Diglett using injected catches. Repeated the weighing animation and returned to the profile. A seen-only Mewtwo allowed Cry and blocked Size. An unseen Ivysaur showed neither key.
- Ran native scale setup and balance logic to completion for 493 species with both trainer sprites (986 cases). The longest sequence used 80 updates. Also checked motion disabled. Ten repeated size panels left reported texture memory unchanged after collection.
- DS adapter passed. Older 0.4.22 differential suite unchanged at 255/465 passing with the same 210 failures. No Thor connection.

## Recorded forms and Pokédex pictures on Recomp 0.4.23

The desktop driver opened the Gear Pokédex with forms noted by the host Seen module in a disposable session. It set the index page directly for distant species, then tapped the entry and the Forms button or portrait. No ROM graphics are bundled in the mod.

- Before the change the profiles always showed the default form. Retested with Frost Rotom, Unown Z and Spiky-eared Pichu first. The list and profile now use the first recorded appearance. Giratina uses the regular height/weight text unless the first recorded form was Origin and the species was caught. Verified 22 ft 8 in / 1433.0 lbs and 14 ft 9 in / 1653.5 lbs by changing the first form in memory.
- Compared 545 rows across 493 species against the host form list for the injected observations. Checked 130 front/back images by identity against the host's Pokédex renderer, including Spinda spots, 28 Unown, Pichu and both weather species. These are checks of this test profile, not every possible personality.
- Switched between front/back views and a two-form comparison. Checked separate arrows, skipping the opposite form on both sides, wrapping Z to the last registered symbol and back, the two-form Pikachu comparison, one registered Rotom form and an unseen species with no Forms action. Adapter tests include a slot change.
- DS adapter passed. Older 0.4.22 differential suite unchanged at 255/465 passing with the same 210 failures. No Thor connection.

## Johto and National Pokédex on Recomp 0.4.23

The desktop driver opened the Gear Pokédex from a Route 34 save. The previous index showed only National numbers even before the player obtained the National Dex.

- Gear now reads the host's ROM-derived Johto order. Compared every species against Data:number in both modes. All 256 regional entries, exclusions and all 493 National entries matched. The Johto starter Cyndaquil showed number 004 on its profile. Tapped Stats and returned to the grid, then switched between both lists.
- The game unlock selects National. Before unlock the existing National list remains an optional Gear view with Unseen Species assistance. Without that assistance, unknown entries stayed masked and could not be opened. Tested enabling and removing the unlock in memory, switching to regional, paging by touch and adding a National-only catch. It increased only the National count. No game flags are written by switching lists.
- Opened Gear before and after a Safari catch. Started the host encounter with Rattata directly, forced the four capture shakes, tapped a Safari Ball, completed registration and named it AC. The Johto counter rose from 1/256 to 2/256. Paged to the second screen and tapped Rattata, number 017.
- DS adapter passed. Older 0.4.22 differential suite unchanged at 255/465 passing with the same 210 failures. No Thor connection.

## Tap the player, talk and read signs on Recomp 0.4.23

Opened Gear Map from the desktop driver and used touches on the player pin, Detail Map, visible markers and their action buttons. The starting map and player position were set in memory. No save written.

- The native town atlas grouped indoor maps under outdoor place IDs. Selecting the player now opens the real current map. Tested the Route 34 Day Care, Goldenrod Center, Route 34, Goldenrod Department Store basement and Goldenrod City. In Fly mode the pin is excluded from selection.
- Tapped the Day-Care Lady (3,5) and Go Talk. Host pathfinding reached (3,7) and opened the Day Care dialogue across the counter. Repeated with the nurse at (8,11), reaching (8,13). Selected the adjacent sign rather than the Day-Care Man outside on Route 34 and read the Day Care message from (366,411).
- People and signs use current-map objects only. No NPCs from remote maps, hidden pickup scripts or item balls treated as people. The highlight tracks a selected actor by reference, and route planning checks the host interaction target. One exploratory driver tapped an actor's newer world tile before the displayed marker moved, selecting the empty cell. Tapping the displayed marker tracked the same moving actor and reached her Radio Tower dialogue.
- In-memory Fly setup with move, badge and Goldenrod flag. A fast input immediately after changing modes left no selection. With a pause after changing modes, all 15 displayed Johto flight centers resolved to their expected IDs. Tapped Goldenrod and flew from Route 34 to (352,369).
- Added DS adapter tests for player pin versus fly, sign identity, hidden events, trainer permissions, moving objects and replacements. Adapter passed. Differential suite against 0.4.22 unchanged at 255/465 passing with the same 210 failures. No Thor connection.

## Region detail travel through doors on Recomp 0.4.23

On desktop the driver opened the Map app and requested its Goldenrod detail view directly. Subsequent door, destination, confirmation and item choices used scripted touch. The test player started at (365,372).

- The unvisited store showed Visit First. After marking map 191 visited in memory, tapping (365,368) showed a detached room view. Tapping the exit returned to Goldenrod with no player movement. Lift return scripts are excluded from the fixed door links.
- Tapped (12,9) inside the preview and chose Plan Trip and Start. The host walked through the door and reported Arrived on map 191 at (12,9).
- In a separate basement start (24,3), tapped a visible ball in map detail and Go Pick Up. The player reached (26,3) and received one Amulet Coin. Only visible item markers in the current room with item assistance enabled are exposed. A deliberately stale object ID returned Path Blocked with no movement or item.
- DS adapter passed. Recomp 0.4.22 differential suite unchanged at 255/465 passing with the same 210 failures. No Thor connection.

## Indoor finds, entrances and room previews on Recomp 0.4.23

On the disposable desktop save the driver started in Goldenrod and marked specific floors visited in memory. Explorer previously queried only the outdoor map, even with other floors known. The walking view now counts eligible area items without placing indoor balls on outdoor tiles. The Home map, radar radius and encounter tables remain local.

- With the basement undiscovered Explorer showed 0/0 visible items. Recording just that visit changed it to 0/4. Recording the other tunnel floors raised it to 0/9, matching the Stamp Book. The driver tapped Items, Amulet Coin, Show Inside, Show Entrance and back. The separate Stamp Book run opened Goldenrod, Items and Ultra Ball, switched inside and returned to the door. Coordinates were (27,3) and (24,22) respectively.
- Both previews marked (77,48) relative to Goldenrod, world tile (365,368). The host resolved this tile to Department Store 1F, map 191. Tapping the entrance in walking mode entered 191. Further taps inside reached elevator 441. Tapped the attendant, selected B1F from the lower screen, advanced the dialogue, then tapped the exit mat and arrived on map 200 at (18,7). The index follows incoming doors and groups only confirmed lift floors. It ignores the player's dynamic return warp. The two tunnel doors, Radio Tower, Route 34 Day Care and Union Cave were checked separately.
- Added a Go Pick Up key alongside Map for visible, uncollected items on the current map. From the elevator side the host could not reach the Amulet Coin and Gear showed Path Blocked without moving. A separate run placed the player at (24,3) on the reachable side. Touching the ball and Go Pick Up walked to (26,3) and triggered the host pickup. The count changed to one coin and Explorer to 1/4. The test did not solve the crate puzzle.
- Single-cell remote buildings use one detached thumbnail per active preview. Nine rooms rendered at eight pixels per tile, including both park gates. Larger maps and caves retain a schematic fallback when remote. In a separate sweep, 24 changes between Route 34 and the basement left the field cache at three land models. After garbage collection reported texture memory returned to its pre-loop value. Player coordinates did not change.
- Desktop software rendering with scripted touch. The DS adapter test passed. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline. Android hardware remains unverified.

## Pokégear calls, map and radio on Recomp 0.4.23

Desktop LÖVE used scripted touches on Route 34. Extra contacts, card unlocks and event flags were set in memory. The phone test triggered the host's Day Care egg call and advanced its eligibility timer. No save was written by the test driver.

- Before the fix a call from the Day-Care Man left Gear on page one. Choosing Mother and Call answered the man on page two. The phone now follows the caller once per ring and clears an obsolete outgoing confirmation. Confirmed explicit Answer, native dialogue and return to page two after closing the native panel, then dialled Mother (id 0) as an outgoing call.
- Answered through the lower display from Home and Bag. Stopping a call and replacing it with another from the same caller mid-press did not answer the replacement. Stopping the second call cleared the banner and kept the pending event. Answering a subsequent call from Bag cleared the pending event. Exiting the native panel restored Bag. The banner respects the notification switch and is never added to history.
- The Map Card was suppressed even when unlocked. It now opens the native Johto map from its Home widget, the Pokégear card grid and the tab rail. Exiting returned to Home, the grid and the clock respectively. The locked card remained hidden. Opening the map cannot answer a call.
- Radio showed preset numbers and the host's programme names. Verified wrap from 4 to 1, tap to stop, station 3, a simulated Rocket takeover with a single station, then no reception via a temporary map radio flag. Verified radio state and visuals, not audio output.
- DS adapter checks passed. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline. Android hardware remains unverified.

## Weekly calendar and both Home widgets on Recomp 0.4.23

The desktop driver varied the weekday and hour returned to the game in memory. The system clock and save files stayed unchanged. The Gear header still showed PC time during these checks.

- Before the fix Monday at 19:00 showed Night. With the Route 40 gift collected the widgets skipped straight to Tuesday even though Clefairy was due at 20:00. Both widgets now show the upcoming event, then an open encounter at 20:00. The dance was still active Tuesday at 01:00 and gone at 04:00.
- Simulated each National Park gate as the only visited entrance. Both yielded one contest with the appropriate route. Touch selected Thursday and opened the contest details from Tuesday. Setting the daily completion flag removed the event from both widgets without touch after the normal clock refresh. Adapter checks also cover hidden entrances, both entrances, and future dates.
- Berry Pots follow-up. Advanced the native pot clock in memory. Planted one of two Cheri Berries by touch, watered at stage 3 (10 to 100), waited for the stage 5 growth animation to finish and picked five. The pot emptied and inventory went from one to six before returning to Gear Bag. An early tap during the animation had no effect.
- Desktop software rendering with scripted input. The DS adapter test passed. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline.

## National Park gate, Bag restrictions and judging on Recomp 0.4.23

The desktop driver started in the Route 35 gate and simulated Tuesday in process memory. Accepted the officer's prompts by touch, entering map 487 with 20 Sport Balls. Advanced the contest timer through the host and progressed text with scripted inputs. The no-catch run returned both original party members, set the daily event flag and cleared the catching flag. A preliminary check that skipped the gate lacked the required event variables and was excluded.

- Reproduced use of a Potion from Gear despite the native Bag being unavailable. Before the fix a Potion raised Cyndaquil from 1 to 21 HP. After the fix the same request produced no party picker, HP stayed at 1 and all six Potions remained. Gear now shows the inventory read-only and skips automatic Repel and bicycle use during the catching phase.
- Started a native Scyther battle directly inside the tournament and forced a successful catch roll. The time limit triggered judging. Scyther scored 362 in the development run. First place awarded one Sun Stone. Declined the nickname by touch and confirmed Scyther joined in slot three and the daily flag was set.
- DS adapter checks passed. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline. Android remains unverified.

## Bug-Catching Contest on Recomp 0.4.23

The desktop driver placed a disposable player on contest map 487 and activated the event through native code and flags. Gear originally showed only Caterpie in Explorer. A Bag button threw a Sport Ball immediately. The guide now uses the contest's own descending roll cutoffs. The battle command displays a ball and remaining quantity, and the header shows the catch being kept.

- Compared species and level to BugContest.wild at all 100 rolls and both level extremes on Tuesday, Thursday and Saturday, with and without the National Dex. All 1,200 comparisons passed. The live guide showed ten entries. Habitat lookups receive one early table or all three National Dex tables for the event map.
- Tested the throw in standard and Full Gear. Each tap consumed exactly one Sport Ball. In three successive native battles the test forced successful capture shakes, accepted Caterpie, declined Weedle and replaced Caterpie with Butterfree. The battle header retained Caterpie until the replacement. Seventeen balls remained. Called the native judging and finish routines, then opened Party and saw Cyndaquil, the original Egg and Butterfree. Entry, announcement scripts, time expiry and prizes were not tested.
- Standalone adapter checks cover contest thresholds, active and inactive tables and the command model. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline. No physical Thor retest.

## Capture, naming and storage on Recomp 0.4.23

Used disposable desktop profiles, native Safari battles, touch input and scripted dialogue advances. For reproducible outcomes only the test battle's capture shake rolls were fixed. No shipped random behavior or saves were changed.

- Caught Rattata with four shakes. Tested declining a nickname, then first registration with the Pokédex enabled, tapping through the registration, accepting the nickname prompt, typing A and B, deleting B, entering C and submitting AC. The third party member had species 19 and nickname AC. The keyboard now stays below its prompt. During locked Safari messages the dimmed panel retains Safari commands.
- With six temporary party members, the catch went to slot 31 in Box 2. With all 540 PC positions occupied, the host used one ball, entered its exit event and kept six party and 540 PC members. Did not complete the entire exit dialogue in that case. A separate failed throw with the last ball returned to gate 173 with zero balls.
- DS adapter checks include switching back to a single screen during naming. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline. No physical Thor retest.

## Safari encounters and commands on Recomp 0.4.23

- The six active Safari areas share one map identifier. Gear previously displayed the same four standard tables in every area. The local guide now follows the current area and the habitat catalogue requests the configured layout. Switching among Plains, Swamp, Meadow, Wetland, Peak and Forest changed the Explorer label and species list. The data check compared 3,600 slot results against Zone.wild across all twelve area types, five methods, three periods and ten slots with and without a synthetic aged block arrangement. Compared species, level and uniform bucket weights without lead modifiers. This checks native data, not physical access to every tile or fishing spot.
- Changed the Gear clock in memory while the Explorer stayed open on Route 34 and Plains. At hours 3, 4, 9, 10, 19 and 20 the rendered periods were night, morning, morning, day, day and night. No system time changes. The guide now refreshes even while standing still.
- Opened four independent native Safari encounters with level 15 Rattata in a temporary profile. Previously Gear showed the ordinary fight commands. Tapped Bait, Mud, Run and Ball in separate battles. Each produced one turn. Bait reduced wary to 5, mud raised grip to 7, run incremented escapes and throwing reduced balls from 30 to 29. Did not verify capture, last-ball exit, or a full PC.
- Desktop software rendering with simulated input. The adapter checks exercise action ordering, rejection of stale menu types, zero balls, alternate layouts and clock boundaries. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline. Android hardware remains offline.

## Dragging in the Apricorn Box and Dress-Up Shop on Recomp 0.4.23

- Desktop driver granted the Apriblender flag, box and three red Apricorns in memory. Before the fix a drag over the blender kept all three and queued zero. With the fix a slow drag queued one, a miss left two in the box and a press plus release in one update queued a second. Exiting retained one in the box and two in the blender. The host still owns mixing and timing.
- Opened Dress-Up via the host with one temporary accessory. Moved Cyndaquil by touch, placed White Fluff on stage, dragged it back to the tray and declined saving the design. Native confirmation and preview stayed on separate screens.
- Adapter tests cover delayed pickup and cancellation. The older suite has the same 210 failing cases as baseline. No physical stylus or new Android hardware check.

## Party, Mail and Berry Pots on Recomp 0.4.23

Desktop runs used a disposable copy of the Day Care save, injected inventory and synthetic touch. The driver invoked Gear actions directly and tapped the resulting native menus. No modified inventory was saved.

- Reproduced Oak's refusal on blank Grass Mail. Gear now selects CHECK through the native Bag. Preview and close kept both papers. The host intentionally blanks the top display on the letter itself. The sentence editor, mailbox and pots use separate native upper and lower pictures.
- Chose Rattata, moved the sentence slider in both directions, picked a word and confirmed. Exactly one of two papers became held mail (item 137). Cancelling from the editor left both papers in the Bag and Rattata empty-handed. In a separate run a seeded letter was opened from the party, read, then sent to the PC. The held item and mail cleared and mailbox count became one. Opened the mailbox through the host to inspect it.
- Replaced a held Cheri Berry with Miracle Seed. Bag counts changed from 0 to 1 and 1 to 0 respectively. Opened Berry Pots, chose the first pot and planted one of two Cheri Berries from the nested Bag. Stage became 1. Growth and harvest over time remain untested.
- Standalone checks include a slider release between updates and moving outside the track. The older 0.4.22 differential suite has 255 passes and the same 210 failures as baseline. No Thor connection for this build.

## Field choices and counter transactions on Recomp 0.4.23

The desktop driver positioned a temporary player by the Route 34 door or inside the relevant shop or Pokémon Center. Taps were simulated in the Gear display. The adapter now requests native lower-screen buttons for field questions and lists, the fishing controls and the starter machine. The upper picture keeps the scene and prompt.

- Walked through the Day Care door, tapped the lady and declined. Two team members were insufficient for a deposit under the native rules. With three temporary party members, selected Rattata from the lower screen, declined a second deposit and spoke to the lady again. Declined another deposit, requested Rattata back and accepted the fee. The team returned to three members with species 19 in slot three, no boarders left and 5,900 of the original 6,000. The driver allowed the input guard to settle before the second conversation.
- Tapped the nurse and declined healing using the large No button. Tapped the clerk, chose Buy, selected two Potions and declined. Balance and inventory stayed at 6,000 and six. Confirming the same purchase resulted in 5,400 and eight.
- Opened the starter selector directly through the host, chose the second ball by touch, inspected Cyndaquil and cancelled at confirmation. Did not start a new save. Cast the Old Rod and tapped on a bite on Route 34, entering a Magikarp battle.
- DS adapter checks cover lifting a finger after a new Yes/No question appears. The older differential suite still shows 210 baseline failures and 255 passes. Special story choices and Android input remain to be tested.

## Trainer interaction in the walking map on Recomp 0.4.23

The desktop driver positioned a temporary player on Route 1 and Route 11. The Route 11 moving-target run used Repel and raised the lead level to avoid unrelated grass encounters.

- A tap on Route 1 previously opened French's trainer details and left the player at (1031,325). With live actors on the full walking map the same tap walked to (1036,325), faced right and opened dialogue. Separately opened the Trainers tab and tapped Quinn. The detail panel still showed the trainer and distance without starting a walk.
- On Route 11 tapped the displayed walking trainer. The native route retained the targeted actor as the trainer travelled west. The player reached (1384,305), faced down and spoke to the trainer at (1384,306). Advanced the dialogue with native A input and reached the battle command screen against level 39 Exeggcute.
- The standalone regression moves and hides an actor, with another NPC occupying the initial tile. The guide snapshot stays intact and the other NPC never receives a trainer alert. This does not cover every map, scripted trainer or multi-battle.

## Queued touch events on Recomp 0.4.23

Ran the desktop game with separate display mode and an in-memory stand-in for the Android SecondScreen bridge. The driver fed pixel-space events through pollTouch and accepted frame submissions. These checks cover menu state and game data, not physical input, frame delivery or latency on Thor.

- Sent 116 events including 16 movements per drag in bursts. Before the fix the map scrolled and radio tuned, but the marker was never placed and a line left four pixels. With the new per-panel queue the icon appeared in slot one, moved to slot two and was removed. The stroke produced 339 pixels.
- Sent two complete marker drags in one poll, then held the icon over the bin and cancelled. It stayed in slot two. A deliberate drop removed it. Sent two independent V-shaped strokes in a single batch. Both reached their lower tips, the gap remained empty, the queue drained and the game recorded no mod errors. No signature was saved.
- The DS adapter test covers a cancelled drop and two gestures delivered between updates. The 0.4.22 differential run showed the same 210 failing cases as baseline.

## Companion drag gestures on Recomp 0.4.23

Ran simulated touch press, 16 movements and release on a disposable desktop profile. Enabled the map and radio cards in memory and opened the native Pokégear map from game code on Route 34.

- At double zoom a drag previously selected the release cell without scrolling. The same gesture now moved the left edge from column 6 to 11. Radio tuning changed from (128,128) to (136,121) with the same gesture that previously left the dial at its initial position.
- Entered the native map marker editor by touch. Dragged the cat icon to slot one, moved it to slot two and dropped it in the bin. Checked each corresponding mapMarks value for Route 34 and returned by touch.
- Opened an isolated Trainer Card signature pad from the host. A test stroke now drew a continuous line with 338 ink pixels instead of a single four-pixel dot. Did not confirm or save a signature.
- Standalone adapter tests check cancellation, switching panels before release and a sparse dial gesture. Physical Android motion sampling and very short strokes still need hardware verification.

## Native field menus on Recomp 0.4.23

The desktop host was configured for single-screen gameplay with Gear on its companion display. The start menu previously filled both displays. With the companion available, menus now use the native two-screen layout while the game viewport and persistent options stay in single-screen mode.

- Opened Start with the host menu action. Tapped Party, Bag, Pokédex and Pokégear, then each return button and the menu header. The upper screen showed the field or the appropriate details and the companion returned to Gear Home.
- Added medicines to the isolated slot. Tapping the sixth item on page one selected Parlyz Heal (22). On page two the first item selected Full Restore (23). Both opened the correct action panel. Used the host cancel action to dismiss those panels.
- Turned the trainer card twice and closed it by touch with badges visible above. Opened Options, backed out with the host cancel action and hid then restored the companion overlay. The main screen regained the full menu while hidden.
- Opened the native storage modes programmatically with a temporary Rattata in slot two. Touched Deposit, Box 1 and Withdraw. Party size went from two to one and back to two with species 19 in slot two. The upper display showed the selected Pokémon and moves.
- Adapter regression checks cover stale releases, display loss and exceptions during draw. The older suite still has 210 baseline failures and 255 passes. Physical display disconnects, device performance, uncommon script-owned panels and stylus dragging need separate checks.

## Field encounters on Recomp 0.4.23

Used an isolated desktop profile with injected moves, badges and starting coordinates. Actions used simulated touch. The shared Explorer and Pokédex data now distinguish common, rare and secret trees by trainer ID and include Rock Smash where the map has both rocks and an encounter rate.

- Route 34 with Headbutt showed ten species instead of six. Paging through the guide exposed Spinarak. Its Pokédex habitat record showed 30% at levels 11–12 on rare trees. A tap on Headbutt from (356,405) facing left started a level 12 Spinarak battle in the first run. Encounter rolls can vary.
- At (424,263) on map 113, tapped the new Rock Smash card. The rock disappeared and the action became unavailable. Map 36 had no rock encounter pool. Toggling badges changed the Surf and Rock Smash requirements in both the Explorer and Pokédex models.
- Compared 60 common, 60 rare, six secret and ten rock pools against native roll functions at all 100 percentiles and both level extremes. All 27,200 checks passed for the test trainer. Percentages assume an encounter and exclude lead ability effects. The sweep checks data, not physical access to every tree.
- DS adapter tests passed. The older 0.4.22 comparison suite passed 255 of 465 with the same 210 failures as baseline. Hardware checks are pending.

## Item handling on Recomp 0.4.23

The desktop driver added TM17 and two Ethers to an isolated profile, reduced PP and entered a wild Pidgey battle directly. It opened the field Bag and set the initial pocket programmatically. Selection and confirmation used simulated touches.

- Selected TM17, chose Cyndaquil, replaced Leer with Protect and returned to Gear. The host consumed one TM and the first move read Protect with 10 PP.
- With Explorer active underneath the battle, swiped from the first four items to Ether in slot five. This previously left the list at slot one. The PP selection previously presented a level-up screen. It now shows four moves and their PP. Selecting a full move or the Egg left two Ethers and the turn available. Selecting Ember changed 1/25 to 11/25 while Leer stayed at 5/30. The recent item shortcut opened the party on the following turn.
- Used Ether in the field through the native party panel. Ember again gained 10 PP. Invoked the Gear toss action on a stack of six Potions and used touch to choose two and confirm. Four remained. Cancelled at the quantity step and again at the yes/no prompt. Both kept four. All three returned to Gear without leaving the native Bag open.
- Open checks include teaching when all moves are locked, mail and swaps, embargo and uncommon battle restrictions, and real hardware input.

## Dowsing, stamps and slot changes on Recomp 0.4.23

- Gave the native Dowsing MCHN to a disposable player. From (367,417) on Route 34, the game's nearest signal was 14 tiles east. The original Gear scan missed it. The updated Field Kit and Explorer detected the Super Potion. HeartGold searches up to 17 tiles on each axis. Gear shows all matching signals and separates the closest marks from the player's glyph.
- Exercised the native pickup from the adjacent walkable position (381,418) facing up, using a simulated A press with the Gear radar open. After the item dialogue, the signal disappeared. The Route 34 goal for that potion changed to done. A second Super Potion and Rare Candy stayed incomplete.
- Used a copied three-slot test profile. Saved in slot 3, changed through slots 1 and 2, then reloaded slot 3 and cold-started another process. The detector, note, location and pickup survived. The scan result and open radar cleared on slot change. The two other slots did not acquire the note or detector. Hidden Finds showed one recorded item after restart.
- Tapped the saved Hidden Finds entry. The current-location preview now overlays the cached landscape and places its marker at local (29,33), corresponding to (381,417). Remote locations retain the schematic fallback.
- These checks use desktop LÖVE and scripted input. They do not cover the Android activity lifecycle, corrupted saves or network play.

## Field travel and terrain follow-up on Recomp 0.4.23

These desktop checks supersede the corresponding open entries below. Only the disposable tester was given moves, badges and Repels. No shipped save was edited.

- Route 34. Tapping Surf in Field Kit started the native move and carried the player from (363,417) to (362,417).
- Explorer. Tapping (358,417) without the badge left the player at (363,417). With the badge, the same tap activated Surf and stopped at (358,417). A shore tap reached (366,417) on foot. Repel mode used one of three items, with 88 steps remaining after landing. Selecting (358,417) from the region detail preview also arrived on water.
- Route 32. Started exact-point journeys from adjacent cells using the runtime API. The game used Cut at (462,320) and Rock Smash at (471,439). Each route continued onto the cleared tile. Also repeated Route 34 to Route 35 by bike.
- Stationary detail preview. Held the terrain renderer's land references back during the first draw. Restored them without touching the map. The view updated from schematic to detailed at zoom 6 on its own.
- Goldenrod. A separate fresh terrain cache took about 1.94 ms to submit the first size-8 draw. Across 80 warm draws the median was 0.008 ms and p95 was 0.030 ms with two draw calls. Desktop llvmpipe, 240 by 150 viewport, CPU submission timings only. These numbers exclude game rendering and GPU completion.
- Open checks include field moves beyond Surf, Cut and Rock Smash, wild battles from rocks, mixed transport across multiple regions, Safari, physical controls and Android performance.

## Additional HeartGold USA checks on Recomp 0.4.23

These are desktop gameplay checks with the actual LÖVE host, software rendering and simulated inputs. The temporary Route 34 save was set up with coordinates, extra party members, moves, items and flags as needed. Some tests entered native menus, battles and events directly or accelerated the game. Results describe the exercised flows only. The previous builds' observations follow below.

| Area | Observed | Remaining coverage |
| --- | --- | --- |
| Travel | Bike reached Route 35 through Goldenrod and Gate 101. Flew to Goldenrod, rode back to Route 34 and combined Fly with Bike. Directional input interrupted travel. Tapped a detail cell, started a trip and stopped on (371,419). | Long detours, moving obstacles, Surf and other field moves, unseen maps. Search is bounded at 24,000 cells. |
| Explorer | Bike stopped at (371,419), (367,417) and (364,417). Used one Repel. Fast text closed an injected message and continued walking. A yes/no prompt stayed open. Nurse and shop clerk taps opened the correct counter dialogues. | Read Along timing on device, indoor layers, edge tiles, route load times, distant zoom and moving NPCs. |
| Encounters | Fled Pidgey automatically, resumed and arrived. Stayed in battle against a scripted shiny Gyarados. First shiny moment fired. | Other protected encounters and chained interruptions. |
| Battles | Trainer double accepted two touch commands and targets. Forced replacement after scripted KO sent out Rattata. Controller commands opened Bag, pocket, party, Shift and move panels below the battle. | Physical controls, multiplayer, uncommon battle rules, all item effects. |
| PC and party | Touch deposited Rattata in Box 1 and withdrew it. Native evolution changed Cyndaquil to Quilava and updated the Dex. | Full boxes, mail, field moves and alternate forms. |
| Day Care | Native deposit of Ditto and Rattata produced an egg. Accepted the egg through game code. Remaining steps matched the 4,080 steps to hatch. Declined nickname by touch and received level 1 Rattata. | End-to-end dialogue, special dates and multi-egg parties. |
| Field Kit and Pokégear | Selected bike and Pokémon Talk. Called Mom through the host. Cast the rod and tapped a bite to enter a Magikarp battle. | Radar, other stations, incoming calls, capture and special fishing tables. |
| Home and progress | Rendered 37 widget configurations individually. Opened calendar, Stamp Book, moments and notification history. Reset 3 steps to 0. Trainer pages cycled through front, Johto, Kanto and native records. Checked 4/16 badges with two in Kanto. | Every widget action, rank changes, streaks and rewards. |
| Silph Connect | Opened offline. Allowed idle state and rejected busy state. Host profile check reports mods and lists kanto_gear as a blocker. | No online trade or battle. Host restrictions remain enabled. |

The separate Thor QA app was last verified on dfa0475. The above changes still need hardware verification. Save/slot transitions, suspend, reconnect and frame times on device remain open.

## Earlier HeartGold USA checks on Recomp 0.4.23

Comparison against the Gen 1–3 feature list in README and the shared Gear code. Desktop used the 0.4.23 LÖVE host, software rendering, a disposable Route 34 save and synthetic touch input. Setup included scripted coordinates, a second party member, direct Day Care calls and a wild battle. Opening a page checks rendering only. All 16 local apps below opened without a mod error.

| Area | Verified on desktop | Still to check or implement |
| --- | --- | --- |
| Explorer | Walked seven steps by tapping the Day Care sign and read its text. Trainer portraits visible. Old Rod showed Magikarp 85% and Krabby 15% on Route 34. Standard rod tables use time of day and native swarms. | Safari tables, Headbutt, rock breaking, moving NPCs, hidden items, building layers and frame times. |
| Map | Opened region view. See prior travel checks below. | Long trips, collision recovery, Fly and more travel modes. |
| Bag | Registered and unregistered Old Rod. Cancelled toss and kept the seed. Potion healed 1 to 21 HP. Touch opened the Bag from the native field menu. | Stacks, actual discard, teaching a TM, PC and naming screens. Native menus can also appear above. |
| Party | Gave Miracle Seed to Cyndaquil and took it back. | Swapping held items, mail and eggs. |
| Pokédex | 493 species yielded 246 evolution records and 17,632 compatible machine entries. Spot checks included trade, level, move, party, item and location conditions. | Actual evolutions, alternate forms, cry and habitat completeness. |
| Stamps | Route 34 tracker displayed trainer and item goals. | Moments, indoor goals and rewards. |
| Notes | Created title by touch. Text and checked task survived a process restart. | Drawing and device slot switching. |
| Day Care | Native deposit and withdrawal updated Rattata, level and fee in Gear. | Full dialogue sequence, eggs and breeding. |
| Shiny Hunt | One Pidgey battle counted once and persisted after restart. | Eggs, statics, phases and resets. |
| Calendar | Weekday, gift and service displayed. | Midnight and changed event flags. |
| Pokégear | Clock and phone contacts displayed. PokéNav is Hoenn-specific. | Calls, unlocked radio and card shortcuts. |
| Field Kit | Fish shown as unavailable away from water. | Actual casts, bike, field moves and radar. |
| Trainer Card | ID, money, playtime, party trainer sprite and badges visible. | Kanto badges and ranks. |
| Steps | Sign walk counted seven steps. | Reset and milestones. |
| Store and settings | Opened both pages and installed local packages via runtime. | Home layout, widgets, language switching, notification shade and remote display. |
| Battles | Switched Cyndaquil to Rattata via touch against Pidgey. | Forced switches, doubles, target selection and trainer fights. |
| Silph Connect | No online connection attempted. | Multiplayer needs a separate live test. |

The older host regression suite passed 255 of 465 cases with the same 210 failures as the local baseline. This is a differential check only. Run standalone adapter tests from the project root with `luajit mod/kanto_gear/tests/ds_adapter_test.lua`.

## Earlier baseline on Recomp 0.4.22

Use a disposable HeartGold USA slot with running shoes near the Route 34 Day Care. PC results below use the local LÖVE build of Recomp 0.4.22. Repeat on the separately signed Thor QA build of 0.4.23. A check covers only the named interaction.

| Feature | PC result | Remaining checks |
| --- | --- | --- |
| Region map travel | Walking and Running from Route 34 to Goldenrod both stopped on arrival. Running from the Day Care crossed the doorway and continued through Route 34. | Reverse journey, interrupt with D-pad, resume after battle, moving blockers and long routes. Search is bounded at 24,000 cells. |
| Travel options | Encounters and dialogue are manual. | Bike, Fly combinations, automatic encounters, field moves and detailed destination selection are unavailable in this flow. |
| Explorer terrain | With models delayed on entry to Goldenrod the map changed from fallback to detailed terrain at rest. | Repeat across several routes at each zoom. Check frame times, trees, roofs, edges and indoor layers. Unloaded land and distant zoom can still show fallback. |
| NPC touch | Entered the Day Care through the Route 34 door. Tapping the lady walked to the counter and opened her dialogue. | Nurse, shop clerk, moving NPCs, trainers, signs, objects, changed story flags and leaving the map during an interaction. |
| Wild battle | Touch opened Fight, Bag and Pokémon with the battle above. Selected an attack, used a ball and backed out of the party list. | Confirm a switch with a second usable Pokémon. Test healing, PP items, forced switches, controller-only panels, doubles, target selection and trainer battles. Native panels can bypass the visibility hook. |
| Other DS menus | Code review only. The shared start menu and Pokédex evolution view exclude DS. | Check native menu handoffs, PC storage, field items, party details, evolution, Pokégear phone/radio, map Fly, daycare deposit and withdrawal. |
| Lifecycle | Unverified | Save, reload, change slots, suspend, reconnect lower display. Confirm no stale markers, stuck inputs or lost menus. |

Keep Gen 5 separate. No HeartGold result establishes compatibility with Black or White.
