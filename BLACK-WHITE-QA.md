# Black and White integration checks

## AYN Thor with Recomp 0.4.35

- Installed separate test apps with the English USA/Europe games and isolated postgame slots. Used wireless ADB for taps, key events and screenshots of both physical displays. The test apps launch directly into their respective games.
- Black initially showed both DS screens side by side above Gear. Confirmed F6 cleared the duplicate layout. Rechecked Black after updating and restarting with this explicit preference. With a fresh White profile, confirming the test card on the second display now immediately gives the title the full top screen. The temporary layout does not write a Recomp screen preference.
- In both games tapped through Continue, opened Explorer, walked north from the Route 18 beach and tapped Backpacker Kumiko's marker. Advanced the dialogue, opened Party, Bag and Fight, then used DragonBreath against Emolga. The upper screen kept the battle visible and Explorer returned with the trainer count updated from 1/5 to 2/5. In Black a right key event also moved the touch-opened Party highlight to Dewott.

## First launch on desktop Recomp 0.4.35

- The scripted driver normally skips core.update. Routed its steps through the host's PlatformHooks.update in these isolated runs. With a pending setup and the previous code, Black and White both reached New Game without offering the display choice.
- After the fix the opening played uninterrupted. The welcome dialog paused the interactive title. Selected One Screen by touch in Black and mapped A in White. Both stayed on the title until a separate tap and recorded the setup as done. Relaunching the same profiles skipped setup.
- Tapping Start as soon as the title accepted input deferred setup until the save menu finished fading in. Selecting One Screen left New Game untouched. Separately tapped Two Screens without a second display. Confirmation stayed disabled and B returned to the welcome dialog, then to the title. No mod errors in either edition.

## Swapping views and switching input on desktop Recomp 0.4.35

- Used isolated Route 18 saves and simulated F6 in Combined. Held a touch across a swap, released without moving, then tapped from (616,757) to (618,757) and back after swapping again. Gear retained field input throughout in both editions.
- Staged wild Tornadus in Black and Thundurus in White. Before the fix, swapping views briefly put duplicate commands and moves over the battlefield in single-screen mode. Checked the first redraws after swapping at Commands, Fight, Bag and Party. The battlefield stayed clear and Gear retained control.
- With both games in single-screen mode, tapped Bag, swapped views, then used mapped keyboard input. The first Down selected the second item and B returned to commands. Tapped Party and pressed Right then A to send out Dewott in Black and Pignite in White. Checked the selection highlight on both panels. In separate runs, A in the touch-opened Bag consumed the only Master Ball and registered the catch in each game. No physical controller or handheld was used.

## Phone recovery on desktop Recomp 0.4.35

- Simulated phone startup failure in isolated Black (single DS screen) and White (dual DS screens) profiles. Before the fix the pairing card remained over the field menu and Options. In Black it obscured Video and Graphics values. Neither edition had the direct recovery row.
- With the fix the pairing card stayed visible on the field and cleared when Start opened the menu. Used directional input and A on Kanto Gear, then reopened Options to verify the temporary row was gone. Separately tapped Options, More and Kanto Gear from the field menu on both layouts. Both restored Combined with Auto layout, cleared the offline status and reported no mod errors. No external phone was connected.

## Silph Connect on desktop Recomp 0.4.35

- Populated the lobby with two local test entries per edition. Tapped each portrait and Back. The profile cards showed the expected avatars and kept Battle and Trade disabled.
- Opened Silph Connect offline on cloned Black and White profiles. White previously rendered the male portrait for a girl and built an avatar with gender 0. After matching the native Host5 mapping, the trainer plate, center portrait and Room.buildAvatar agreed in both games.
- Staged native unionRoom and unionUi ownership separately without starting an external connection. Before the fix both left Connect available. Both now mark the client in use and release it on exit. Local relay tests also cover the race between pressing and releasing Connect.
- The native capability check rejected link play with the installed mod in both games. No live invitations, trades or battles were attempted. Game5 also keeps a battle object in field mode and the native DS prep screens expect a Union Room UI. Remote DS activity handoff remains unverified.

## Shared hidden item scripts on desktop Recomp 0.4.35

- Checked 183 hidden signs per edition against the host's pickup flags. Five pairs shared both script and tile, including the two previously covered Opelucid pairs. Three more were Pearls in Undella Bay, Route 13 and Route 18. Both the lightweight checklist and map overview now retain only the first sign of each pair.
- Used isolated postgame saves staged one tile south of each Pearl. Tapped Scan, the signal and Go Pick Up in both editions. Each pickup added one Pearl and one completed item. Route 18 showed 1/8 after scanning and 2/8 after pickup instead of listing nine goals.
- Tested both Rare Candy positions on Route 2 independently in each edition. Script 8004 sets flag 904 from either location. Previously both rows scored, so Black jumped from five to seven completed items. Both pins remain usable and count as one goal. The hidden stamp section went from 0/2 to 1/2, with one candy added to the bag.
- Preloaded the Dreamyard checklist and picked up the Route 2 Ultra Ball. The cached Dreamyard sign stayed open despite flag 903. After the fix, collecting the Ultra Ball at either end immediately updated the other area's reading. Both directions passed in Black and White.
- Also checked Shiny Hunt in both editions with a staged Route 18 storm. A stale target selection was rejected after the host moved the roamer. The picker, hunt and odds views reflected the 50% encounter share on return.

## Live roaming encounters on desktop Recomp 0.4.35

- Started the native roamer on cloned postgame saves and staged it on Route 18. Before the fix the host reported storm weather 7 in Black and 6 in White, but neither Explorer showed a visitor. After the fix, tapped Wild and paged to the final two entries. Opened Tornadus in Black and Thundurus in White by touch. Both cards showed Roaming, L40, 50% and Here Now.
- Called the host's moveAll with the detail open. Both screens immediately returned to the list with 17 species instead of 18. Repositioning the storm brought the visitor back. Repel with a higher-level lead and the host's caught state each removed it.
- Only ordinary walking, dark grass and surfing share their weights with the visitor. Adapter checks cover the level cutoff, off-map state, unaffected rippling fishing spots, other zones and exclusion from permanent completion tables.

## Unova Moments and sage progress on desktop Recomp 0.4.35

- Used one isolated postgame save per edition with Rood's TM32 already collected. Staged positions near the remaining five sages and used Gear to reach them, including both Chargestone Cave battles. After Looker left, saved and restarted both games. All six rows showed RECORDED and each bag held one copy of TM01, TM04, TM08, TM32, TM69 and TM75.
- Reproduced the missing first hatch with the Route 18 Ranger egg shortened to three steps. Gear classified both games as Kanto. After the fix, walked by touch, hatched Larvesta, restarted and opened its Route 18 entry in the Stamp Book's Moments tab. Each save retained one entry.
- Staged Nincada's evolution with the host's progression routine. Without a Poké Ball, only Ninjask appeared. With a ball and room, Shedinja joined and earned Hollow Shell. Also checked a full party in White and repeated the ball tests in HeartGold and SoulSilver using their host's quick evolution routine.
- Forced the host infection roll for Pokérus. In separate staged encounters, caught Feebas and the roaming Tornadus (Black) or Thundurus (White) via the Gear bag using the last ball. Verified the corresponding Moments in both editions. These tests cover capture events, not natural encounter rates.

## Looker's remaining sages on Recomp 0.4.35

- Used independent copies of both postgame desktop profiles after Rood. Staged local starting positions with Repel. Compared the native rewards and the replayed Explorer cards. Relic Castle granted TM04 (flag 809) and Route 14 TM08 (705). Dreamyard TM75 is a step event at (51,53). Trigger 8 advanced variable 16610 to 1 and set flag 707. All three cards changed from ready to recorded.
- Entered Cold Storage from (5,8) in zone 192. Zinzolin remained at (4,18) beyond the warp instead of the original (4,8). Normal tap routing failed at (4,16). Replayed the door entry and tapped the actor in both games. Also selected the TM01 card from (4,14). Both approaches stayed inside at (4,16), started the native dialogue and received TM01 (716). The card run ended with 2/2 items. Adapter tests cover a cancelled walk, a stale receipt and single dispatch.
- In Chargestone Cave selected TM69 on page two and defeated 599 and 597 in both editions with Close Combat staged on Watchog. Checked flag 706 and item 396. Both opponents were missing from the list. Adding the two cards initially masked Bronius on the walking map. Linked their shared marker to his actual actor. Selected the first Grunt in Black and the second in White. Both taps opened the conversation and the two wins advanced the counters to 2/4 trainers and 1/4 items. Rechecked both previews from (17,49). They now show zero steps and start the conversation on tap.
- A separate level 100 input probe with eight PP and no PP Ups exceeded the move limit and left the native battle menu active. Stopped the invalid runs. Repeated with five PP and with eight PP plus three PP Ups. Fight opened the move selector in both games in each valid case.

## Twist Mountain winter rooms on Recomp 0.4.35

- On copies of both desktop saves, searched from (28,59) in zone 201 for TM90 and (24,11) in zone 202 for Metal Coat in all four seasons. Only winter opened paths through the excavation. Both spring cards disabled pickup with WINTER ONLY. Staged the player inside each room in spring and collected both items directly in both games.
- Staged winter and Repel. Tapped Metal Coat and Go Pick Up, crossed zones 201 and 199 and collected item 233 at (58,49). Replayed with the other items collected and verified 2/2 trainers and 3/3 items.
- Tapped TM90 from (28,59) with Watchog healed and Crunch PP restored. Walked through 199 and 200, beat Jordan (519) in 201 and resumed to (30,25) for item 417. Starting at (7,6) with Neil already beaten, both editions finished at 4/4 trainers and 6/6 items with no trip or mod errors.
- The field preview from (7,6) stopped at 2,400 visits while Travel succeeded. Raised the ceiling only for same-map mountain previews with the search confined to four zones. Both games found the approach in 116 coroutine resumes. Desktop time per resume averaged 1.35 ms in Black and 1.56 ms in White, peaking at 4.52 and 6.95 ms respectively. These timings exclude drawing and do not measure handheld performance.

## Twist Mountain terrace detours on Recomp 0.4.35

- From (14,47) checked all four field preview jobs in both games within the original 2,400-visit budget. Selecting Full Heal in Items still used the direct 33-step route to (39,49) and awarded one Full Heal.
- The spring Full Heal was reachable from (14,47) but blocked from (48,50) on the opposite terrace. The map-local planner cannot leave the excavation. Checked each warp and used Travel to find the return via zone 200 to (33,53). The Max Potion and Ether require another pass through 200 and 201 to (45,42).
- In both desktop editions, tapped the Full Heal and Go Pick Up from (48,50) with Repel staged. The Detour card led to (40,50), the inventory increased to one and the first item was checked. White interrupted the walk for a Grass Gem and continued.
- On separate copies staged at (48,50) after Rob, opened Items and selected Max Potion, Ether and Revive (page two). Verified the pickups at (50,36), (16,34) and (20,13) respectively in both games. Each run ended at 1/4 items with no trip or mod errors.

## Winter pickups on Recomp 0.4.35

- Compared the four adjacent tiles of visible and hidden items across all seasons in zones with seasonal replacements in both desktop editions. Six more items had no open side outside winter. Three other Twist Mountain items retained at least one approach and were left unchanged.
- In spring, the Icirrus Rare Candy list entry and detail card showed Winter Only. Pickup was disabled at (171,208). The four hidden winter items stayed out of the initial count. In winter, the 36-step walk collected the candy at (168,190) in both games.
- On separate winter saves staged near the targets, tapped Scan, the marker and Go Pick Up in both editions. Collected the Max Potion at (173,190), both TinyMushrooms and the Big Mushroom along y=223, and the hidden Rare Candy at (47,33) in Twist Mountain. All returned to the field without mod errors.

## Dragonspiral winter ledge and east bank on Recomp 0.4.35

- On the desktop profiles after N's departure, tapped the Nugget at (174,147) from (179,146). The same-map route stopped at the cliff in all four seasons. The field search found a winter path via Icirrus at (177,163) and back into zone 205 on the other side. Spring now displays WINTER ONLY and disables pickup. With winter and Repel staged, tapped Go Pick Up on the Detour card. Both editions walked through zone 113, stopped at (174,148), increased the Nugget stack from three to four, set flag 1410 and displayed 2/2.
- Entered zone 206 and selected TM63. Both cards showed NEED SURF. Supplied Surf in slot four of the second party member on these disposable saves and used Repel. Gear offered a 35-step walk and crossed to (42,31) for TM63. Restored Crunch PP for Jamie. Tapped the lake to start Surf, used the radar, collected the hidden Heart Scale from (33,25), then landed near Jesse. Beat both trainers. Both panels showed 2/2 trainers and 2/2 items.
- Tapping the displayed SCAN hint originally gave PATH BLOCKED while tapping the player worked. Replayed from the east shore (39,27) with Surf. Tapping the painted label at (34,26) revealed the Heart Scale without movement in both games. Selected its marker and Go Pick Up. Item 93 rose to one and Surf remained active. No mod errors.

## Population-dependent doors on Recomp 0.4.35

- On disposable desktop profiles, reduced both populations from ten to zero in single steps and advanced the city day for each change. The static overview kept all seven Black City entrances visible, including four doors on bare pavement when empty. White Forest kept its four valid exits.
- Matched each door to the host layout, removed unavailable pins and restored the underlying walkability in both overview grids. Remote water checks now retain the city population. Unbeaten market trainers show LATER when the market is missing. Day changes invalidate the market reading as well as the outdoor reading.
- Replayed 121 door checks (11 populations across seven and four doors). All overview pins, rendered pins and ordinary grid door cells agreed with the host, including ten closed cases. In Black, tapping (19,45) walked onto pavement with no residents. Restoring the population and tapping the same tile entered zone 3. Preview counts went from three to seven and the two market trainers became available. In White the count stayed at four and tapping (19,46) entered zone 426. No mod errors. Tested one resident removal order per edition.

## Black City market and White Forest house on Recomp 0.4.35

- Walked from the outdoor checkpoints to (27,38) in Black and (19,46) in White. The Black City market's central clerk gave PATH BLOCKED even from (13,20). The old model 77 rule always looked west. The central desk is south of the clerk and the two left desks are east of their clerks.
- Used the native counter attribute and retained final facing and actor checks. On separate staged approaches inside the market, tapped all five clerks, opened Buy and returned to the field. The central clerk showed Oval Stone and Green Shard. The lower right clerk sold two Max Repels for 11,000 on the disposable profile (311,352 to 300,352 and one to three units).
- Both interiors showed 0/0 trainers. Checked the actors and battle commands in members 10 and 852 against their four separate win flags. Added Johnny, Kiyo, Shaye and Briana to the local and remote scans. Declining Shaye did not start a fight. Tested Briana's individual target menu with Crunch and selected Chandelure.
- Set the first three Pokémon to level 100 with Rock Slide on temporary teams for the combat controls. Rotated from Watchog to Dewott in Johnny's battle and used Surf. In Shaye's Triple Battle selected Shift, backed out to Watchog, then confirmed spread targets. Both fights returned to the field and the corresponding counters advanced to 1/2.
- Beat Kiyo after a forced replacement with Reshiram followed by a rotation to Dewott. Beat Briana with spread attacks and tapped her again for the post-battle conversation. Both interiors showed 2/2 with zero mod errors. The test did not require a physical second screen.

## Black City and White Forest daily markers on Recomp 0.4.35

- On the desktop postgame profiles, continued east through Route 15. Fled wild encounters, switched from fainted Watchog to Reshiram or Zekrom via the companion party screen, beat Keith and received the Sitrus Berry. Travel resumed through gate 379 and reported ARRIVED at (10,52) in Black City and (9,52) in White Forest. Each town had ten residents. Explorer incorrectly reported zero trainers in Black and zero items in White.
- Gear now uses the native daily actor generator for local and remote scans. Black reads the individual battle bit for each resident. White includes collected finds in the daily total and hides a stale ball in the host's completed animation after its pickup flag is set.
- Restored HP on disposable profiles at the gates. Opened Trainers, selected Marie, tapped Map and then her pin. The native opponent was Marie (469). Victory changed 0/10 to 1/10 and her next conversation did not repeat the battle. In White, opened Items and tapped Go Pick Up on Big Mushroom. After fleeing a level 5 Gastly, the walk resumed to (21,39). Flag 2729 was set, item 87 rose from zero to one and Explorer showed 1/1. Confirmed the ball disappeared on the upper screen.
- Reloaded both profiles. Simulated the following day with the host's city visit routine and cleared the daily pickup flags in the White test copy. Previously both panels retained yesterday's results. Retested with the day change invalidating the cached readings and local view. Black showed 0/10 with one cumulative win and White showed 0/0 for an empty roll. This did not test a real midnight rollover, population transfer, or every resident battle.

## Route 1 planning and Marvelous Bridge on Recomp 0.4.35

- Both desktop postgame profiles had ten residents. Tapping the same Town Map position selected Black City (0) or White Forest (424). From Route 1 at (781,709), both walking plans failed at 32,768 states. A diagnostic search found the destinations at 41,757 in Black with Surf and 35,615 in White without it. Raised the trip limit to 49,152 with the same 24 states per yield and unchanged previews. Replayed both trips to the first encounter at (789,682).
- Staged Fly on the test leads to start nearer the destinations in Nimbasa. Travel continued through Route 16 battles but repeatedly triggered the same native placement error at (64,31) on Marvelous Bridge. Member 526 entry 1 reads a variable as a literal direction at +0x1B5 and +0x219. Resolving variable directions for that entry let the native placement routine run. A separate replay with only the first placement fixed confirmed that Gear cancelled travel on the second error instead of repeating it.
- Replayed from (63,31) in both games. Verified all three Orb receipt and pocket messages, then watched travel resume across the bridge to the Route 15 battle at (597,441) with zero mod errors. These runs do not establish arrival or resident interactions.

## Route 18 collector and vertical Bag scrolling on Recomp 0.4.35

- Tapped the collector at (7,2) with no Rare Bones and saw his refusal. Added two to each disposable save. In White's dual-screen field Bag the first six items were accessible, but dragging over the list left the cursor at 17 and the bone was at 42. Black's single-screen picker required tapping through individual items from 20 to 45.
- Replayed with vertical swipes. Dragged up five rows and down again, then scrolled to the Rare Bone. White stopped at the bottom of the same pocket. Neither release submitted an item. Tapped the bone and confirmed the selection in White, or tapped Confirm on the highlighted bone in Black.
- Replayed both answers from the same save. No kept both bones and the original balance. Yes sold one for 10,000 (306,728 to 316,728 in Black, 307,780 to 317,780 in White). All four runs returned to Explorer with zero mod errors. The DS adapter tests cover pocket limits, changed cursors and changed selection modes. Both regression suites passed 465 cases each.

## Interruptions on the way to a person on Recomp 0.4.35

- The ranger's egg started at 40 cycles. Gear matched the native estimates of 10,086 steps in Black and 10,080 in White. The default summary hid both progress and contents. In the isolated saves shortened the countdown to three steps. With only progress enabled the summary showed three steps and one cycle. With only contents it showed Larvesta. With both enabled after one step it showed Larvesta and two steps.
- Walked by touch to trigger the native hatch, dismissed the nickname question and checked that both Party screens replaced the Egg with level 1 Larvesta (12/12 HP, Bug/Fire). Both Dex entries switched from unseen to caught.
- Before the fix a hatch on the final approach to the healer at (6,7) left both players at (5,7) without starting her dialogue. Repel expiring on the approach to Rood also lost the tap. Replayed both interruptions after the fix. With a single tap on the NPC and normal dialogue input both teams healed (111 to 173 and 131 to 170 HP for the leads) and both Rood conversations gave TM32. No mod errors.
- With one step left, both hatches interrupted the same walk at (4,6). Both resumed to (5,7) and healed. Adapter tests reject stale actors, replaced scripts, unrelated events and manual steering. Regression suites passed 465 cases on each of 0.4.22 and 0.4.35.

## Route 18 ranger's egg on Recomp 0.4.35

- In zone 388 tapped the ranger at (3,5) from (4,9). Both games printed his question then aborted with "choice without prompt" at member 776, entry 1, offset 0x6a. The introduction flag is set between the dialogue and the choice. Gear now supplies the displayed question to this native choice only when the prompt is missing. The host still handles the answer, party check, receipt and egg.
- Replayed with five party members in Black and six in White. Black opened the Egg card under Wild and tapped Go Talk. Tapping No kept the card ready. White's full team hid the unavailable gift in the active discovery settings. A direct tap and Yes triggered the full-party message. Only flag 314 was set. Removed the staged Oshawott from the disposable White team and repeated the conversation with a free slot in both games. Each received one egg (636), set flag 315 and recorded the gift. The card uses the egg icon and hides the species.
- After reload, talking again gave only hatching advice. Both Party screens showed one Egg in slot six with no species reveal. DS adapter and core contract checks passed. Regression suites passed 465 cases per host on 0.4.22 and 0.4.35.

## Rood and Waterfall on Route 18, Recomp 0.4.35

- Walked inland from (663,756) on both desktop saves, defeated Jeremiah and followed the ridge west. Repel expired on the final approach to Rood. Dismissed the prompt and tapped him again at (616,758). Looker escorted him away and the games added TM32 (359), but Gear still showed 0/5 items.
- Replayed with the gift card. Both pre-clear saves had flag 708 set and correctly showed LATER in the Route 18 data. Both post-clear saves had that flag clear and showed READY. Tapped Items, next page, TM32, Go Talk. Both games delivered one TM32, set flag 708, removed the actor and showed 1/6. Reloaded both previously completed saves with the new code and verified Found on page two.
- With 180 temporary Repel steps, tapped HM05 above the beach at (613,753). Both cards showed 42 steps. Go Pick Up reached (613,752), received Waterfall and advanced the count to 2/6. Zero mod errors. Regression checks passed 465 cases on each of 0.4.22 and 0.4.35.

## Postgame coastal travel on Recomp 0.4.35

- White's five team members could not learn Surf. Selecting Watchog and picking Rock Slide in the native replacement screen left the move intact. Added a level 20 Oshawott to the disposable White team and used Gear Bag HM03 by touch. Replaced Water Sport with Surf (57), saved and reloaded. Black kept its Dewott. Restored lead HP and set 250 Repel steps on both copies.
- Replayed from Route 1 (781,709) on 19b0803 with trainer flags intact. Tapped Route 17 in the region map, started the trip, and saw the correct Surf user in both editions. Travel paused at (760,723) for Brenda. Both won via Gear, advanced the Persim Berry dialogue and continued automatically through gate 318 to (734,748).
- Selected Route 18. Both used Surf at (728,748), (718,748) and (709,748) and arrived in zone 387 on water at (671,759). Tapped (663,756) on Explorer and confirmed dry ground on both copies. Zero mod errors. These were desktop runs with simulated touch.

## Capture ball pocket on Recomp 0.4.35

- On the Route 1 postgame saves, opened the Gear Bag by touch. Smoke Ball appeared between Heal Ball and Ultra Ball in White. Light Ball and Iron Ball also had the BALL category. All three are held items with native kind 1.
- Switched classification to native item kind 4. Reloaded both desktop games and checked all 606 resolved records per edition against the capture ball ranges 1–16, 492–500 and 576. Reopened the pocket by touch and saw only capture balls on the first page. Zero mod errors. The DS adapter test covers all three held items plus renamed and special balls. Both regression suites passed 465 cases each.

## Basculin habitats after first clear on Recomp 0.4.35

- Opened National Dex page 62 before fishing. Both profiles had an unseen Basculin. Cast normally on Route 1, tapped the bite and fled. Both Dex entries refreshed, red-striped in Black and blue-striped in White. The first test harness used zero for expired Repel, which the host rejects on save. Repeated from the shore checkpoint with the native absent value, saved and reloaded both games. Form masks 1 and 2 persisted with the corresponding sprites.
- The White habitat list showed “Zone 155 - Pinwheel Forest” after reload. The loaded town map lacked the entry even though the ROM supplied its name. Replayed on both editions with the fallback fixed. Checked 36 habitat rows per game across 12 pages and tapped Map, Back and next page. Both showed Pinwheel Forest without a zone number. Victory Road still has two similarly named rooms (215 and 220).
- Matched Route 1 against the native slots. Fish was 95% at levels 35–55 and Fish Ripple 55% at levels 35–70. Surf and Surf Ripple were 100% at levels 5–15 and 5–20 respectively. White correctly required a Surf user. These are species odds, not a breakdown by stripe. Zero mod errors. Regression suites passed 465 cases each on 0.4.22 and 0.4.35.

## Route 1 after first clear on Recomp 0.4.35

- Walked from Nuvema to (781,709) using temporary Repel steps on both desktop saves. Cleared Repel and used the gifted Super Rod from Field Kit facing left toward (779,709). No bite or encounter overrides. White returned to Field Kit after an empty cast. Tapped the companion on a bite on the first cast in Black and second in White. Both reached the battle menu against level 48 Basculin, red-striped in Black and blue-striped in White. Escaped using Run.
- Gear opened the unlocked National Dex in both editions. Tapped Unova (156 entries, Victini first), then National Dex (649 entries, Bulbasaur first), then next page (010–018). Both reached page 2/73 with zero mod errors.

## Looker's visit after first clear on Recomp 0.4.35

- Reloaded each automatic first-clear save in the bedroom (5,6). Tapped (9,2) and accepted Looker's request on the companion. Both received the Super Rod, but the original Explorer still showed 0/0 items. Replayed both saves with the receipt fix. Item 447 went from absent to one, and the home checklist in zone 390 showed 1/1 with the rod marked Recorded. Looker left, with no lingering interaction pin or mod errors.

## Throne room and first clear on Recomp 0.4.35

- Both desktop editions entered zone 278 at (16,59). Tapped (16,47) then (16,42). N called Zekrom in Black and Reshiram in White. The two event actors have no standard texture. Before the fix a tap at (16,39) walked past the dragon to (16,38). Replayed from the entrance with the final marker code. The event pin moved from (16,47) to (16,42), then gave way to the two live icons. The same tap started a level 50 Reshiram encounter in Black and Zekrom in White. Both trainer lists changed from the original 0/0 to 0/2.
- On the dragon interaction build, used the Bag and two swipes to select the Master Ball. Each catch consumed one and added the dragon to slot five. The game moved it to slot one for N (587 in Black, 586 in White). Tested forced switches and Max Revive. After struggling against Zoroark, replayed from the awakening with Earthquake, Rock Slide and Brick Break staged on the QA Watchog alongside Crunch. Both defeated N. Variable 16566 reached 4, then 5 as Ghetsis (232) entered. Watchog fainted against Eelektross in both. Switched to the second slot, used Max Revive on slot five and switched back. Both defeated Hydreigon with Brick Break, reached the credits and THE END and saved automatically in the bedroom.
- Reloaded both first-clear saves with the final trainer tracking code. Both had postgame enabled, the correct level 50 dragon in the lead and N and Ghetsis recorded as defeated. Verified both field and checklist transitions separately from the continuous battle run.

## N's Castle side rooms on Recomp 0.4.35

- Both desktop copies showed the six Sages and eight Gym Leaders in their final positions. Tapped Lenora and took the upper corridor to zone 265. Visited all three rooms off each of zones 265, 269 and 273. Tapped both grunts in 266, Concordia and Anthea in 267 and both grunts in 268. Anthea restored the lead from 73 to 189 HP in Black and 72 to 188 in White. Crunch went from 2 to 15 PP. Picked up Max Potion (1 to 2).
- Tapped both scientists in 270 and the PC at (8,17). Opened Move Pokémon, selected Box 2, viewed the party and closed storage to Explorer. In 271, spoke to the grunt and picked up Max Revive (3 to 4 in Black and 2 to 3 in White). In 272, tapped the Pokémon and all three grunts, declined the teleport and then accepted it. Returned from the League Center via (4,14) to (9,8) in 272.
- The gift at (5,6) was missing from the item list. Both copies set flag 362 and incremented inventory slot 2 from 14 to 15. Replayed from the doorway via Items and Go Talk. The card showed 16 steps, reached (6,6), delivered one Ultra Ball and changed from 0/1 to 1/1.
- Zone 274 initially had 43 visible sign pins. Replayed with one pin per script. Both copies opened all nine dialogues plus a second train interaction at the unmarked (10,16). Picked up Rare Candy (1 to 2). In 275, talked to the grunt and picked up Full Restore (3 to 4). Both adjacent grunts in 276 gave distinct conversations. Both copies entered zone 277 at (41,15) with zero mod errors.

## Castle Rise on Recomp 0.4.35

- Climbed the long stairs after the Elite Four. Dismissed the Repel expiry on the companion and reached the Champion's hall (zone 144). In both editions the cutscene changed block 557 to 617 without leaving the map. The original Explorer drew the new staircase over the old collision rows. Tapping the stairs stopped at (14,8) and reported Path Blocked even though the native route had eight nodes to the exit. Reloading the same room after the scene allowed the walk.
- Replayed both copies from (16,28) before the scene. The closed northern exit was hidden. Tapped through the dialogue, watched the castle rise and checked that the ruined room exposed its new staircase. Without reopening Explorer or reloading, tapped (14,5) then (14,0) to reach zone 139 at (30,32). Walked across to (30,11) and reached the opening dialogue in N's Castle at (25,15) in zone 264 with zero mod errors.

## Elite Four on Recomp 0.4.35

- On both desktop copies, declined entry, visited the League Pokémon Center and tapped the nurse (7,10). PP recovered from 11 to 15. Accepted at (31,48) and entered the courtyard. The separate statue models now appear even when loaded after the terrain. Checked that the lit emblems matched progress after one, three and four wins.
- Beat Shauntal, Grimsley, Caitlin and Marshal through companion controls. The scripted battles previously showed 0/0. Each now counts the current challenge's individual win flag. Replayed Shauntal from before the fight to confirm 0/1 to 1/1. After the first Grimsley attempt failed, restored the test lead and gave it Brick Break. Used Crunch against Caitlin and restored HP and staged Zen Headbutt for Marshal.
- Returned via (18,8), (18,8), (18,9) and (17,8) respectively. Replayed Marshal's return on both copies with the new green pad overlay and reached (31,48) in zone 137 with zero mod errors. Tapped the statue (31,44) and reached zone 138 at (30,83) on both. The adapter test checks activation and reset of the pad without changing rooms.

## Victory Road to the Pokémon League on Recomp 0.4.35

- From the long slide landing, tapped (52,16) to enter zone 227. Restored the test lead, Strength PP and Repel. After White lost its lead against Martell, replayed both editions from the cave entrance. Watchog fainted against Eelektross in both. Picked the second party slot on the companion and used a Max Revive. Black reached it with five upward bag swipes. White used the Last Used shortcut. Both restored Watchog to 186 HP, consuming one Max Revive each. Switched back after the second Pokémon fainted and won with Crunch.
- Scanned for the hidden Full Heal at (20,24) and Carbos at (16,12). Both games received both items and showed 2/2. Went through (12,12) and (9,10) to the summit. Tapping the exit at projected (32,-3) from rail 61 took both games to the League entrance at (32,57) in zone 136 with zero mod errors. This checks the main climb. Optional branches and remaining terrace items are still outstanding.

## Long cliff slides on Recomp 0.4.35

- After picking up Full Heal, returned through (28,8) and took the other exit at (23,22). Walked to projected (40,11) on rail 55. The next step down is a native slide to rail 63 at (44,22), outside the companion viewport. Tapping (40,12) previously reported Path Blocked. Both replays took the native slide with a single tap and landed at distance 1, lane -1 on rail 63. Gear only requests this step when the field confirms a slide directly below the current player.

## Victory Road upper terraces on Recomp 0.4.35

- Both desktop editions climbed through zone 219, beat Dwayne, exited zone 221 and crossed the terrace to zone 223. Defeated Tyrone and took the stairs to zone 224. Restored the QA lead and Strength PP before the battles with Tyrone and Logan. Doctor Logan healed the party after his defeat. Scanned from (7,7), tapped the hidden Revive at (6,9) and picked it up from (7,9). Used Strength and pushed the boulder twice from the north, opening the shortcut. Climbed through 225 to 226. White lost its lead against David on the first attempt with Crunch. Reloaded both test checkpoints, won with Strength and exited at (13,22).
- Full Heal at projected (28,10) showed Path Blocked in both games. From rail 53 at distance 1, lane -1, the native path approached from rail 53 and faced right. Interaction requires the actor's rail. Gear now checks alternative adjacent positions and verifies the final facing step. Both replays stepped to rail 52 distance 0, lane -1, picked up Full Heal, and advanced from 0/6 to 1/6 with zero mod errors.

## Victory Road pickups across water on Recomp 0.4.35

- On the two desktop copies, restored the lead's HP and Strength PP and set Repel to 250 steps. Initially staged Surf on the second party slot, Dewott in Black but Pignite in White. Restored Ember on the continuing White copy and repeated both pickup checks with Black's test Dewott in both editions. The Max Revive at (4,5) in zone 215 originally reported Path Blocked even with Surf. The native pickup planner cannot embark. Explorer now looks for a dry approach across water when that planner fails. Travel handles the crossing and the native planner checks the live item again on arrival.
- Without Surf, both cards showed Need Surf and no pickup action. With Surf, both showed 39 steps from (12,39). Go Pick Up boarded at (11,31), landed at (5,5) and added exactly one Max Revive (3 to 4 in Black and 2 to 3 in White). Both checklists reached 1/1. Tapped back across the water and took the stairs to zone 216. Both defeated Shanta and exited at (5,-1) on rail 13.
- Triggered the slide lesson at rail 13 distance 6. Tapped the cliff edge (40,47) and the lower path (41,53) and landed on rail 2. Continued to (49,52) and entered zone 220 at (57,48). Its Rare Candy required two separate Surf crossings from (5,24). Both cards showed 21 steps. Both games reached (10,4), added one Rare Candy (0 to 1) and displayed 1/1 with zero mod errors. Replayed both pickups using the final adapter. Tapped back across the northern pool and entered zone 219 at (10,14).

## Route 10 through the badge gates on Recomp 0.4.35

- Both desktop editions defeated Bret and Corey and picked up the Hyper Potion and Dawn Stone. Used the item list to walk 58 steps from (455,99) to the Full Restore at (492,121). Used Repel and restored the QA lead and its Strength PP on the test copies. After losing the lead against Cheyenne, reloaded the checkpoint at (491,121) and used Crunch against Cheyenne and Chester. Each companion showed 8/8 trainers and 8/8 items. The wild list remained 0/10.
- Tapped the northeast exit, passed the eight badge checks in order through zones 356–363 and entered Victory Road via (15,3) in zone 364. Both games displayed the outdoor map in zone 214. Tapping the rock above the door marker at screen (850,345) returned Path Blocked. Tapping the marker at (850,353) took both players to (12,39) in the first cave, zone 215, with zero mod errors.

## Route 10 rendering crash on Recomp 0.4.35

- After Cheren at (477,118) in zone 355, selected TM05 in Items and started the 71-step pickup walk. Both editions stopped at (478,109) in Scene.lua line 287 with "Unknown Black building". The renderer requested block 254 with area 54 in season 1. Its building bank lacked models 5 and 6.
- Removed Gear from both isolated desktop test installations and loaded copies of the same checkpoint. Set x to 478 and decreased y one tile every 12 frames. Both editions failed with the same error at y=110. This control tests rendering directly, without pathfinding.
- Matrix cell (15,2) has no owner. The renderer defaults to Route 10's area 54. Substituting area 138 during diagnosis made the walk possible but introduced unrelated houses. Gear instead retries only the missing-building failure on this block with a private lookup. The original terrain and three valid props rendered in each of four seasons in both editions at (478,109) on isolated copies.
- Replayed Items → TM05 → Go Pick Up in both editions with the adapter installed. Both reached (455,113) and stored TM05, advancing the counter from 3/8 to 4/8 with zero mod errors. Reloaded each checkpoint and tapped (442,110) to receive the Dusk Stone from (443,110).

## Route 10 bridge on Recomp 0.4.35

- Both desktop editions crossed the north gate after Juniper. Its scene advanced variable 16568 to 3. The next trigger at (477,117) spans three tiles. Initially neither Cheren nor the reward appeared among the seven trainers and six regular items. In separate copies started at (476,118), the central tile started Cheren 590 in Black (starter 2) and 589 in White (starter 1). Setting starter 0 in isolated copies and choosing Items → Max Revive x2 → Walk started Cheren 588 in both.
- On the paired reward replay, used Strength on the QA lead and confirmed the challenge. Winning advanced 16568 to 4, added two Max Revives (1 to 3 in Black, 0 to 2 in White) and changed the lists to 1/8 trainers and 1/7 items. The fixture checks all three team choices and that reverting to stage 3 restores both entries.

## Juniper's Master Ball on Recomp 0.4.35

- Both desktop editions received item 1 when leaving the gym but only the two hidden finds appeared in the city checklist. Replayed from the leader, tapped the return pad, exited the gym and answered No at the gate. Variable 16568 advanced from 1 to 2 with the gift. Both showed one recorded Master Ball and 3/3 items. After healing at the Pokémon Center, the north gate advanced that variable to 3. The fixture checks that a ball in the bag before the scene is insufficient and that using it later does not undo the receipt.

## Dragon path taps on Recomp 0.4.35

- Started both editions from Clyde's gift at the gym entrance with Slam restored to 20 PP. Beat Webster and walked to (44,44). An ordinary ground tap could not board the dragon, although the native route planner could reach rail 2. Explorer now looks up the projected rail cell and uses the native route if the current dragon settings allow it.
- Tapped (38,37) from the approach and reached rail 2, distance 1 in both editions. Continued via (46,32) to solid ground at (52,29), beat Olwen, and touched (48,22). The native switch animation landed at (47,22) and changed dragon 1 from state 1 to 2. The newly connected path via (42,16) and (38,12) led to (31,13) and Jose.

- After beating Jose, touched (36,22), climbed to (42,0) and reproduced PATH BLOCKED on the elevated walkway. Using the native upper plane allowed walking to (53,17). Tapping Clara at (52,19) initially failed. Native planning returned one node with no facing direction on the ground and three nodes facing left upstairs. After the fix the tap started trainer 266 in both games.
- Touched (33,27) upstairs and crossed Hugo's trigger. The original list omitted him. On replay his pin moved from (32,37) to (32,35) along rail 40 and his win advanced the checklist from 4/9 to 5/9. Left rail 62 for the upper walkway, beat Kim, touched (21,27), and crossed to the stairs above Tom. Replayed a tap from (24,8) to (20,9) across floors. Tom approached and both games reached 7/9.
- At (24,27) the upper and lower paths overlap. Comparing exact routes avoided an 81-node detour to the nearby (18,29) switch. Touched that switch twice via the north loop, beat Dara at (3,27) and activated (6,29). Followed the southern path above the entrance and touched (33,27) again. All three native dragon states were 0. Both editions reached the leader with 8/9 trainers and 1/1 items.

- Followed the final path north from the last switch. The first White driver stopped during the last battle because its field-position diagnostic ran while still in battle. Replayed both from the switch with a longer battle timeout. Both games won with Slam and party switches, including White at 14 HP. Verified all eight badges, item 409, flag 125 and trainer 274 in each save. The companion displayed 9/9 and 2/2. An ordinary tap used to stop beside the green pad. Requesting the final warp step sent both from the leader to (26,46) and tapping (27,50) started Juniper's street scene.

## Opelucid Gym leader and gifts on Recomp 0.4.35

- Both desktop editions followed the city introduction, entered zone 121 from the street and obtained Fresh Water from actor 8. This set flag 125 and added item 30. Replayed on the patched build and saw the item go from READY to RECORDED and 0/1 to 1/1.
- Separate boss tests started on copies at (27,3), facing up, with Watchog healed and Slam restored. The original tap on (27,2) walked around the leader onto (27,1). Native A confirmed actor 4, script 1, with trainer 133 in Black and 132 in White. The model slot 162 has texture 0. The Explorer now resolves the version-specific sprite and accepts the tap. Both battles won via Gear, including forced switches and returning Watchog after teammates fainted. Both received badge 8 and TM82 (item 409). A separate diagnostic replay substituted Dragon Claw for Slam.
- Reopened both post-victory copies with the TM receipt fix. Both showed 8/8 trainers and 2/2 items and tapping the leader opened the version-specific follow-up dialogue. The badge marks gym trainers cleared even when skipped. These staged tests do not demonstrate a full puzzle traversal or wins against each trainer.

## Opelucid City hidden items on Recomp 0.4.35

- Both desktop editions displayed distinct city streets and the local map followed the version. Entered from Route 9 via zone 131. Followed Iris through both street triggers and completed the dragon story in zone 123.
- Zone 120 exposed four hidden rows. Signs 6 and 9 shared script 8083 at (428,179), and 7 and 8 shared 8084 at (419,148). Both games resolved live interactions to 6 and 7 respectively. Kept those IDs for touch routing and suppressed matching duplicates in both overview paths. The fixture retains nearby or different items and verifies that the source list stays intact.
- Tapped the player to scan, selected the Max Repel and used Go Pick Up in both games. Repeated with the Ultra Ball after leaving the house. Each item was obtained once and the checklist advanced to 1/1 and then 2/2.

## Route 9 and recorded gift pins on Recomp 0.4.35

- Both desktop editions crossed Tubeline Bridge with Explorer taps, completed the Ghetsis scene and received TM56 on entering Route 9. The original Items panel showed 0/2. With the new receipt it showed 1/3, but an item pin at (337,171) initially intercepted the pitcher. With the actor linked, tapping him from (337,175) walked to (337,172) and opened his follow-up dialogue in both games. TM56 remained recorded once.
- Reproduced the same stale item pin on the seventh gym leader's tile in the earlier TM79 run. Replayed both editions with the Explorer visibility guard. The marker at (17,14) was a person, tapping it from (18,14) started Brycen's post-battle dialogue, and both checklists stayed at 7/7 trainers and 2/2 items.
- On the first attempt at Phillip, Watchog fainted and the companion party screen switched to Dewott in Black and Pignite in White. Replayed with the lead healed on isolated saves and used Slam. Both marked Phillip defeated.

## Chargestone return trip and Route 8 on Recomp 0.4.35

- Both desktop editions previously exhausted the walking search from Dragonspiral Tower to Nimbasa. On isolated saves with Crunch restored to 15 PP and Repel set to 1800, selected Map → Nimbasa → Plan Trip → Running at (179,146). Beat Orville and observed stone 8 move from (40,12) to (38,12) and stone 9 from (60,42) to (60,45). Both runs crossed B1F, exited to Route 6 and reported ARRIVED at (385,438) in zone 62. The adapter fixture also checks that planning leaves the live stones untouched and a failed push stops the trip.
- On Route 8, selected the Full Restore in Items and walked from (242,180) onto Bianca's trigger. Won against trainer 496 in Black and 495 in White. The counters changed from 0/5 to 1/6 and 1/5 to 2/6 across the fix and collection. The hidden Full Restore at (224,166) remained available. Both editions entered Tubeline Bridge at (16,158).

## Long walk to Nacrene and museum return on Recomp 0.4.35

- Both desktop editions reported PATH BLOCKED when planning a running trip from Desert Resort to Nacrene. A separate search from (61,32) first reached Pinwheel Forest at visit 24,505 and zone 154 at 25,026. The old limit was 24,000. Replayed Map → Nacrene → Plan Trip → Running on both post-castle saves with Repel set to 950. Traversed Castelia and Skyarrow Bridge, beat Sammy (30) in the forest and resumed to ARRIVED at (608,588) in zone 16. The journey fixture checks that a long search yields before pressing a direction. The Dragonspiral-to-Nimbasa failure exhausted its queue below this limit and remains separate.
- On other copies temporarily staged Fly in party slot four and restored the move after landing at the Center (637,599). Walking to (644,586) started the museum return. Both checklists showed 2/2 even after Lenora handed over the stone.
- Replayed Items → Light Stone (Black) or Dark Stone (White) → Walk from the Center. Both cards showed 28 steps. Accepted the confirmation. Variable 16530 advanced from 6 to 7, only item 616 or 617 respectively was granted, and both checklists showed 3/3 with no pending trip. Checked the list and detail views with cached ROM icons for the two stones, Dowsing MCHN and Chesto Berry. Also opened Items on Route 34 in HeartGold and SoulSilver and verified Nugget and TM63 sprites and the Nugget detail view.

## Lower Relic Castle on Recomp 0.4.35

- Used the Max Potion through the companion bag in both games. Selected TM30 via Items at (20,11). Grunt 225 interrupted the pickup. After winning, both games resumed automatically, obtained TM30 at (15,20) and showed 2/2 trainers and 2/2 items.
- Tapped (11,22) and landed at (21,19) in zone 163. Selected Max Revive and then PP Up, refreshing Repel on the test profiles between trips. Both pickups resumed after Grunts 223 and 226 respectively. Verified 2/2 for each checklist. Tested the southeast pit separately and landed at (26,26) in zone 164.
- The southwest pit (8,23) reached (15,21) in zone 164. Used the Max Elixir to restore Crunch to 15 PP and obtained the Sun Stone at (20,14). Returned via the stairs in zones 164 and 163, tested the alternate drop at (16,13) in zone 162, then retraced the route through (11,22) and (8,23).
- In White against Grunt 224, Watchog fainted. Used the forced switch screen to send out Pignite. Swiped through the battle bag to Max Revive, restored Watchog to 171 HP and switched back via Pokémon. Verified Watchog was active at 150 HP after the opposing attack and won.

- In both games beat Grunts 224 and 227, tapped the final pit at (9,21), advanced Ghetsis's dialogue and the museum call, and regained control in the desert at (61,32). The hidden Super Potion is still uncollected.

## Relic Castle fossil choice on Recomp 0.4.35

- The backpacker at (9,17) was tappable but did not appear under Items. Added one Fossil card because both choices share flag 145 and the fossil can later leave the bag.
- In Black and White at (13,16), selected Items → Fossil → Go Talk. The six-step preview led to (9,16). Chose Cover Fossil in Black (572) and Plume Fossil in White (573). Both went from READY to RECORDED and showed 1/1 with no further interaction. Separate Cancel replays kept the card READY in both editions.

## Relic Castle quicksand on Recomp 0.4.35

- Both desktop saves had no Fly user. Plan Trip from zone 205 to Nimbasa returned PATH BLOCKED. A separate search exhausted 13,700 and 13,746 states, reaching Chargestone Cave without reaching Nimbasa. Raising the search limit did not help. This long walk remains unresolved.
- Temporarily put Fly on party slot four in each QA copy, flew via Map to (406,469), restored the original move before saving, and healed in zone 65. Walked through Route 4, defeated Zack and crossed into the desert. Staged 250 Repel steps. Entered via (370,488), triggered Cheren at (61,30), entered zone 160 and beat Perry and Dua.
- With Running selected, tapping (21,15) from (13,16) dropped both games into zone 161 at (15,11). With walking paths around the center and running released on the rim, the same tap reached (21,15) on the original floor. Tapping the center (16,15) on separate copies still dropped both to (15,11). A fixture checks the regional planner avoids the center, releases B on the rim and resumes running on dry ground.
- Tapped the backpacker across the sand at (9,17), arrived at (9,16) and chose Cover in Black and Plume in White. Both set flag 145. Took the stairs at (7,20), spoke to Ryoku, defeated Grunt 221 and tapped the next pit (26,16). Both landed at (22,17) in zone 162, collected the Max Potion and defeated Grunt 222.

## Dragonspiral Tower rings and Giallo on Recomp 0.4.35

- Both editions resumed on 4F with four Grunts defeated. Used a Hyper Potion through the companion bag (different slots on the two saves), restored Watchog from 9 to 172 HP and 8 to 171 HP, beat Grunt 302, and picked up the Dragon Fang at (23,7). Explorer showed 5/5 trainers and 1/1 item.
- On the circular floor walked to Stardust and Revive from Items, then tapped the Star Piece at (15,23). The route crossed several rings and arrived at projected (14,23) with 3/3 items. Tapped (23,16), (21,10), then (13,2) and entered zone 212 at (16,28).
- Crossed the tremor trigger and picked up the Max Elixir at (23,7). The checklist still showed 0/0 trainers. Walking into the corridor started battles 305, 306, 313 and 307 in both games. Variable 16551 stayed at 7 between fights and reached 8 after the last victory. The fixture checks the preceding stage, the common marker, all four results and a return to the pending stage.

- On the patched checklist selected the first Grunt, opened Map, tapped the alert and won all four battles. Checked 4/4 in both games and climbed via (9,18) and (9,24) to zone 213. On fresh copies selected the third Grunt, previously missing the Map action. Both games displayed one alert, walked to (13,11) and started Giallo's dialogue.

- Triggered the summit at (16,21), advanced N's scene and the dialogue outside via companion, and regained control at (179,146) in zone 205 in both editions.

## Dragonspiral Tower columns on Recomp 0.4.35

- Both editions crossed zone 207, fled wild encounters, triggered the tremor at (25,2) and entered zone 208 through (25,0). Restaged Repel on the QA copies. Cheren spoke at (15,24) and the Stardust pickup finished on the ledge at (6,19).
- In both games the map reported PATH BLOCKED when tapping (12,9) from the west landing at (5,9). The host supplied eight nodes including the start. Replayed with native deck routing and verified (12,9) and (22,9) on the upper grid. On separate copies walked from (12,14) through the same (12,9) to (12,6) below. Checked the map cutaways against the two walkable ground spans at x=11..14 and 18..23. The solid piers remain visible.
- At (22,9) above the Hyper Potion, the card incorrectly said Here and Go Pick Up turned in place. Retested with a base-grid approach. The preview showed 18 steps, both games arrived at (23,8) on the ground, collected the potion and showed 2/2 items. Returned via (25,9) over the column to (13,9) and (5,9), then exited at (0,13) into zone 209.
- In zone 209 used Items → Shiny Stone → Go Pick Up (52 steps). Both games received it and marked 1/1. Repel expired while walking to the upper stairs. Dismissed the message, tapped the curve at (7,21), then the door at (1,13). Reached zone 210, triggered Brycen at (22,15) and Cheren at (21,15), and verified variable 16551 reached 6.

## Dragonspiral Tower approach on Recomp 0.4.35

- Crossed north from Icirrus (179,160) into zone 205 at (179,156). Both spring saves had variable 16551 at 1. The event at y=146 awarded Old Gateau (54) and advanced the variable to 2, but only the Nugget was listed.
- Replayed both editions from before the event via Items → Old Gateau → Walk. Verified the ten-step preview targeted (179,146). White encountered a wild Tranquill along the way and fled. Both completed the scene at (181,146) with one Gateau, one recorded entry and no pending walk message. The fixture checks that using the Gateau cannot reopen its card.
- Entered zone 206, spoke to the Plasma grunt at (23,46) and reached the tower through (21,34). The east bank and Nugget were tested in the later winter ledge pass.

## Icirrus City and Freeze Badge on Recomp 0.4.35

- On the ongoing Black and White QA copies, entered the Center at (184,195). Retried the woman at (3,15) after Repel expired, received TM31 and verified RECORDED. Tapped the nurse across the counter, accepted healing and checked 169 HP and 15 Crunch PP. Walked to the gym at (171,167).
- At first the gym showed six trainers and zero items. Replayed Clyde at (18,61) with the fix, verified flag 124 and Fresh Water going from READY to RECORDED. The new checklist includes Brycen (131). Won against Grant (215), Miriam (212), Kendrew (216), Mikiko (213), Chandra (214) and Thomas (217) in both games.
- Tapped the first ramp (17,60), first switch (23,53), (22,53) and the east crossing (29,47) to (45,47). Used (60,44) and slid north from (59,49) onto the second switch (59,41). Took (54,39), crossed west from (41,38) to (25,38) and used (16,38) and (12,34) to reach (13,40). Triggered the last switch at (15,29), toggled it back after Thomas, then reactivated it and used (18,29) and (22,32) to reach (21,26). Verified the new overlay against live pivot positions and red/blue switch changes. Covered all eight switch combinations without allocating another terrain canvas in the fixture.
- Used the Elixir from Twist Mountain to restore Crunch from 4 to 14 PP. Tapped Brycen at (17,14) and beat him. Replayed the battle in both games and verified 6/7 trainers and 1/1 items became 7/7 and 2/2 with badge 7 and one TM79 (406).
- From (9,22), the visible return slide at (8,22) incorrectly reported PATH BLOCKED. After the fix (8,21) still stopped at the wall and (8,22) took the full curved ride to (15,61) in both editions. Exited via (16,63) and completed the outdoor scene at (171,169). Verified the gym entries remained complete from the city with Brycen away (flag 580) and no mod errors.

## Twist Mountain interior on Recomp 0.4.35

- Replayed Neil in both games with driver pacing and speed 1. After declining the switch, the first Fight tap at 424 ms in Black and 420 ms in White opened moves. A separate fast run also passed. The previous intermittent burst failure remains unconfirmed at normal speed. The input guard is unchanged.
- In zone 202 beat Teppei (110), collected the Ultra Ball at (7,7), then used Fresh Water once from Medicine and twice via Last Used. Verified HP 23 → 73 → 123 → 169 and quantity 5 → 2 in both games. Scanned and collected Protein under the mound at (16,18) and beat Rich (123). Both checklists showed 2/2 trainers and 2/3 items. Entered and exited the hut, took (25,36) and restaged Repel on both QA copies. Talked to the worker at (5,50) and collected TM91 in zone 203.
- In zone 203 the Ice Rock rendered as eight yellow signs around an empty center. Verified a single ice marker in Black and White. Tapped the center and each of the eight perimeter tiles in both editions. All 18 taps walked to a valid adjacent tile and opened the Ice Rock dialogue. TM91 stayed checked and the final mod error counts were zero.
- Returned through the excavation to (40,22), triggered the Plasma scene at (52,14) and spoke to Cheren. Exited at (61,14) and answered Cedric with Yes in Black and No in White. Both branches returned to the local map in Icirrus City at (171,208) with no mod errors.

- In both editions collected Stardust under the mound at (60,59) in zone 201, beat Rob (122) and crossed the worksite via (46,53) and (17,42). The Full Heal on the disconnected terrace remained blocked. Restaged Repel and Crunch PP on the test copies. Scanned and collected the Elixir at (3,59), beat Cairn (38) and picked up PP Up at (4,41).
- The hidden Revive at (13,47) correctly showed PATH BLOCKED until collecting the Nugget at (14,47). In White a dust cloud awarded a Steel Gem en route. Verified the Nugget stayed unchecked, then selected it again. In both games Go Pick Up reached the Revive from the vacated tile. The item counter reached 5/6 with TM90 outstanding.
- Walked back around the one-way ledge and crossed (26,42) into the excavation. Beat Hank (151), checked 3/3 trainers, full HP and PP, then tapped him again for another healing sequence. Took (22,15), beat Neil (195) and reached zone 202 at (24,11). In single-screen Black rapid scripted Fight taps after declining a switch sometimes needed a retry with a pause. White used dual screens.

- In spring entered the excavation from (17,48), spoke to the worker at (15,43), and returned inside via (33,54). Used Hyper Potion from the Medicine pocket on Watchog in both games. Verified 166 HP and a single item consumed. Fought Darrell (242), verified the disabled Crunch at 0 PP remained unselectable, won with Slam and picked up the scanned Hyper Potion at (43,55).
- Restaged Repel on both QA saves. Fought Caroll (518) via (49,47), checked blocked Full Heal across the gap, returned through (48,51), fought Sharon (159) and took (53,36) to Brand (241). White required a forced switch to Pignite against Sharon and declined Rollout. Tested one staged Revive in White (0 to 83 HP), one staged Ether per edition (Crunch 0 to 10 PP), and Last Used Hyper Potion. Returned through (49,18).
- At (41,7) scanned Stardust at (44,10). An immobile mound (8200, script 2000) masked sign 8072 and the detail card incorrectly reported PATH BLOCKED. Replayed in both editions with the fix, verified Go Pick Up showed five steps, arrived at (43,10), received Stardust and checked 2/3 items. Added coverage for movement, changed actor identity and an already claimed flag.
- Reloaded the saves in both editions and verified Stardust stayed collected. Beat Heath (124) and picked up the Moon Stone at (60,8). Both checklists showed 3/3 trainers and 3/3 items for zone 200.

## Twist Mountain entrance on Recomp 0.4.35

- In both PC editions used Scan at (143,216) and Go Pick Up on the hidden Ultra Ball (150,213). The entrance checklist originally only contained Terrell and the hidden item. With Crunch restored to 15 PP on the test saves, walked north to (144,208) and won against Cheren. Alder handed over HM03 (422) and variable 16564 advanced from 1 to 2.
- Verified starter variants 2 and 1 on the ongoing Black and White saves (541 and 540), and 0 on a separate copy (539). The new HM03 card and rival share the trigger at (144,207). The first reachable tile of the three-tile trigger can start the scene a step earlier.
- Replayed Items → HM03 → Walk from (149,213) in both editions. Verified both entries complete after the win. On separate copies with a single 1 HP Patrat and starter choice 0, both losses returned to the Mistralton Center with both entries open and no journey pending. On the ongoing saves defeated Terrell (243), checked 2/2 trainers and 2/2 items and entered the mountain at (140,202).

## Route 7 east on Recomp 0.4.35

- In Black and White fled a wild encounter, fought Mikey (142), used Go Pick Up on the Ultra Ball at (116,268), then fought Parker (143). Tested the west walkway with Repel staged after a wild Tranquill. From (105,262) tapped (105,259), (110,259) and (114,259). Both games reached each point.
- Open host issue. At (110,259) the player appears under the plank even when approaching from the ramp. Block 60 has terrain 8 below and 190 above, but no deck or log transitions. Field:tile returns the ground plane. The lower map shows the plank and position. Do not rely on the raised path to avoid encounters.
- Crossed (130,245) to (136,245), finished Mom's Xtransceiver call and verified variable 16615 at 1. Tapped Pat (146,248), won trainer 503 and saw 7/9. Picked up TM81 at (155,244), reaching 5/7. Fought Ian (504), checked 8/9 and reached Twist Mountain via (143,222).

## Full Mistralton Gym run on Recomp 0.4.35

- Starting outside Celestial Tower on the ongoing Black and White PC saves, returned via Route 7, healed in the Center, walked to (78,268) and entered through the previously guarded door. No positioning or battle edits during this run. The earlier test Repel expired on the runway.
- Claimed Fresh Water from Clyde, used flights 9, 12 and 11, then fought Cliff (125) and Brady (127). Used flight 13, fought Ted (70), used flights 14 and 16 and fought Chase (71). Flight 17 led to the western platform. Arnold (128) interrupted the approach to the next cannon. Tapped the same arrow again after winning and used flights 18, 19, 20 and 21 to arrive at (15,6).
- Checked the trainer count after each win in both games. It rose one at a time from 0/6 to 5/6 before Skyla. Tapped her, won battle 25, verified badge six, 6/6 trainers and 2/2 items including TM62. Tapped (15,2) to ride flight 22 back to (15,32), then exited into N's dialogue at (78,269). Both returned to the field with variable 16537 at 3 and zero mod errors.

## Mistralton Gym checklist on Recomp 0.4.35

- On copies of both post-bell saves placed the player at (15,37) inside the gym. The Explorer omitted Clyde's Fresh Water and Skyla. Replayed after adding them and checked 0/6 trainers and 0/1 items, then tapped Clyde (17,37) and verified item 30 and flag 123.
- Staged the player at (15,6), tapped Skyla (15,5) and won battle 25 in each edition. Received badge six and TM62 (389), variable 16537 advanced to 2. Verified 6/6 and 2/2 with no mod errors. The game itself marks the five other trainers defeated on this win. These copies did not fight them individually.

## Celestial Tower summit and Mistralton cannon controls on Recomp 0.4.35

- On both PC story copies staged Repel and refilled Crunch PP after Micki. Defeated Bryce and nurse Sachiko, verified the nurse healed Watchog to 160 HP and 15 PP and checked 3/5. Climbed to 4F, beat Beckett and reached the roof. Optional trainers and pickups remain.
- Triggered Skyla at (16,17), tapped the bell sign (16,10), declined, closed the dialogue, tapped again and accepted. Verified the invitation, flag 676, variable 16570 at 2 and Skyla gone in both editions. Returned to 4F.
- On separate copies placed the player at each cannon entry and tapped the adjacent directional arrow through the Explorer. Verified all fourteen landing positions in both games including a trainer dialogue at (20,25) on flight 15. The adapter test rejects a substituted direction for an explicit arrow while allowing the center to use the reachable side. These isolated checks do not cover a full gym traversal.

## Celestial Tower on Recomp 0.4.35

- In Black and White, tapping the first staircase exit at (13,7) from (13,10) stopped on the ground directly below it. Replayed this tap with the mixed grid and rail route enabled. Both games walked around the graves, climbed the stairs and arrived at (16,23) on 2F with zero mod errors. Tapping the player while already standing on the projected marker still takes precedence.
- Tapped the next exit (19,23) from the landing, fled two wild Litwick and tapped again after each interruption. Defeated Jude (138) and verified 1/4 trainers in both games. After further wild encounters tapped the same exit from the east side and arrived on 3F at (16,9) with five trainers and one item listed.

## Route 7 rotation and triple battles on Recomp 0.4.35

- In both PC editions healed at the Mistralton Center, activated the Pokédex upgrade at (103,302) and checked the closed Gym. The attendant explained Skyla's absence and tapping the blocked entrance did not bypass him. Entered Route 7 and received TM57 (item 384) at (106,281).
- On the ongoing story saves tapped Elmer at (119,259) and fled a wild Zebstrika on approach. Black opened rotation trainer 607 and White opened triple trainer 606. Won both battles. In White selected Swoobat from the left, Liepard from the center, replaced the fainted Pansage, backed out of ally-only targeting and used Shift. Both returned to Route 7 with Elmer recorded once at 1/9.
- The level-up questions switched from Gear to the DS Yes/No panel. Replayed both battles with Gear prompts. Selected No on Fury Swipes, then Yes to skip or No to reconsider. Confirmed the original question reappeared and Yes opened the host move picker. Tested stale releases between questions and the gap between buttons in the adapter suite.
- Independently accepted the prompt and confirmed slot two in the native detail screen. Verified Leer (43) changed to Fury Swipes (154) for Pansear in Black and Pansage in White, with zero mod errors.

## Chargestone Cave B1F and N on Recomp 0.4.35

- Pushed the crystal at (47,45) north to (47,40). Defeated Wayne (150), verified healing to 158 HP and 15 Crunch PP on both PC saves, and tapped him again to heal without a rematch. Fought Grunts 298 and 299, returned to Wayne, then fought 310, 611 and 300. Pushed (45,14) west and (43,12) north, beat 311 and 301, verified 8/8 and returned upstairs via (53,5).
- At (64,13) the roster omitted N. Both editions started battle 218 after tapping (66,13) and answering Yes. Won using Slam. Variable 16539 advanced from 4 to 5 while defeatedTrainers[218] remained unset. Fled two encounters on the way out and entered Mistralton City at (103,310).
- Replayed Trainers → page 3 → N → Map and tapped the marked cell in both games. With Crunch PP replenished on test copies, won and verified 3/7 → 4/7 and no pending trip. Replayed the same actions with only a 1 HP Patrat. Both losses returned to the Driftveil Center at stage 4, with N still open in the remote checklist.

## Chargestone Cave bridge and Nugget brothers on Recomp 0.4.35

- In Black and White on PC triggered Juniper at (33,24), pushed the crystal at (34,26) east to (37,26) and reached the Shadow Triad at (38,41) after wild encounters. Both ended the scene at (58,41), stage 4. Used Go Pick Up on Hyper Potion (59,38), pushed (60,42) south to (60,45), beat Naoko (117) and descended via (66,50) to B1F at (60,50).
- The brothers gave two Nuggets but Explorer stayed at 0/2. Replayed from the stairs via the southern path, fleeing two wild Klink. Selected Items → Nugget x2 → Go Talk. Both editions stopped at (42,52), received two Nuggets (item 92), set flag 169 and showed a single completed card at 1/3. Reloaded both saves and talked again. The card stayed recorded and the bag still held two Nuggets.

## Chargestone Cave 1F on Recomp 0.4.35

- In both PC editions entered from Route 6, triggered the Shadow Triad at (7,54), answered N's question via touch and walked to (15,42). Replayed Items → page 3 → Lucky Egg → Walk from there. Juniper handed over item 231, variable 16539 advanced to 2, and Explorer changed from 0/7 to 1/7. Checked that this card only appears after N.
- Game5's floating stones had no marker because they have no script. Render their live positions and use the native stone route. The initial NPC-sized hit area also pushed the crystal when tapping its neighbour. Replayed on the smaller hit area in both games. Tapping (16,39) stopped alongside the stone. Tapping (15,39) pushed it west to (12,39) and left the player at (16,39).
- After a wild Klink interruption approached the next crystal at (8,26), tapped (9,26) to push east to (15,26) and walked north to (9,24). Tapped (9,22) and Go Pick Up for Parlyz Heal, confirming 2/7 and no mod errors.
- The SCAN hint covered both a crystal and Parlyz Heal on the approach. Replayed (9,24) and checked both screenshots for the unobstructed pickup. After wild Joltik and Ferroseed interruptions, defeated Ronald (240) and confirmed 1/6 trainers.
- After defeating Jared (105), a tap from (20,15) to (25,16) kept triggering a failed push at (23,16). Replayed with live crystals treated as obstacles. Both editions approached via the north side without pushing. Tapped (24,16) to push left to (18,16), entered the vacated square, fled Klink and tapped (24,17) to push down to (24,23). Both ended in the field with 2/6 trainers, 2/7 items and zero mod errors.

## Chargestone Cave entrance on Recomp 0.4.35

- In Black and White on PC, tapped the bridge NPC at (103,364) and walked north to the cave. Before the fix a tap at (107,339) from (107,341) stopped in front of the web and another tap reported Path Blocked. Pressing A worked. The static warp occupied the same marker cell as the web.
- Replayed in each edition by tapping the web and independently via Items → TM78 → Go Talk. Both actions started Clay's dialogue. Confirmed variable 0x409a advancing from 1 to 2, flag 583 set, item 405 count one, 1/1 in Explorer and the warp replacing the web. Reloaded an open entrance, tapped the door and arrived on 1F at (7,59) in both games with no mod errors.

## Route 6 and Ranger rewards on Recomp 0.4.35

- Crossed the bridges in Black and White on PC. Fled a wild Karrablast and approached William again to start his battle. Spoke with the NPC on the bridge at (145,393). The route to TM84 across the water remained blocked without Surf.
- Shanti gave a Cheri Berry in both games but Explorer showed 0/5. Replaced four fixed Pinwheel Forest gifts with the item field from the Ranger trainer records. Checked all 615 records in each game and found the same 20 Rangers with gifts. Replayed after Shanti and Nicole and verified 3/7 trainers, 1/6 items, one Cheri Berry in the bag and one recorded gift. Adapter tests cover duplicate markers, other classes and changing saves.
- Tapped (113,371) for a wild Foongus in both games and fled. On separate copies tapped the Leaf Stone at (108,373) and used Go Pick Up. Both stopped at (109,373) with 2/6 items and no mod errors.
- On separate test saves gave Watchog Crunch to hit the Ghost type in Tihana’s party. Beat Tihana, fled the second Foongus at (104,376) and beat Richard. Both games ended at (102,370) with 7/7 trainers, 2/7 items, two separate Ranger entries and two Cheri Berries in the bag.

## Driftveil west exit and Fly on Recomp 0.4.35

- In both PC editions tapped the nurse across the counter (7,10) and confirmed 157 HP and 35 Tackle PP. Tapped (1,6) upstairs for three Repeat Balls and verified flag 147 and 1/1.
- The Explorer missed Bianca and HM02 after the Quake Badge. Replayed from (168,405) using Items → HM02 → Walk. The marker was four steps away and shared the trainer location at (164,405). Defeated Bianca (493 in Black, 492 in White). Verified item 421, variable 16527 changing from 4 to 5, no pending trip, 1/1 trainers and 1/3 items. Both games returned to the field without errors.
- With a lone 1 HP Patrat and starter choice zero on isolated copies, lost to Bianca (491) via the same card. The trip ended at the Pokémon Center, stage stayed at 4 and remote scans showed both entries still open. Earlier story stages have neither card.
- Walked across the seamless boundary to Route 6 at (155,405). Both games reached (137,405) after fleeing a wild Deerling along the way.

## Quake Badge and mine roster on Recomp 0.4.35

- Originally the counter showed 3/3 on the middle deck, 0/0 on the lower platform and 0/2 upstairs. Kept all five regular trainers plus Clay in the checklist, with only live opponents marked. Replayed (17,24) and (8,20) in both games and verified 3/6 across the three decks. Checked Isaac's Other Floor card without a misleading distance or compass.
- Defeated Felix (201), Don (203), Isaac (168) and Katie (95) on both PC saves. Tested Sterling (202) separately via the second lift at (18,20). The main runs descended via (16,20) to height -944. Tapped Clay (24) at (15,5), confirmed badge 5, variable 16527 at 4 and 6/6 in both games. The host also set defeatedTrainers[202] upon winning the badge.
- Reloaded after the badge, tapped (14,20) to return to the upper deck and (13,24) for the lobby. Both exited into Driftveil at (212,401) with zero mod errors.

## Driftveil Gym lift controls on Recomp 0.4.35

- In both PC editions the Fresh Water from Clyde (9,9) set flag 122 but was missing in the Explorer. Verified the new 0/1 to 1/1 count and item 30. The invisible event at (9,3) had no pin. A tap walked behind the panel to (9,2). With the panel exposed, the same tap led to the mine at (17,25). Returned via (13,24) and verified the gift stayed complete.
- On the first platform, the up control (18,24) returned Path Blocked after descending via (22,24). Refreshed the overview on deck changes and limited controls to present platforms. Retested the round trip in both games at heights 800, 640 and 800. Also took the third platform down via (12,24) to 480 and the fourth up via (13,24) to 640. No mod errors.

## Cold Storage Team Plasma on Recomp 0.4.35

- Entered the container in both editions after Cheren's prompt. The Explorer showed 0/0. Battled actors 9, 10, 7 and 5 by touch. Trainers 276, 610, 278 and 81 set flags 284, 285, 283 and 282 respectively. Variable 16523 only tracks the overall stage. Cheren handles the opposite side.
- Replayed the tap on (7,11) first and last. Both games counted 0/4 to 1/4 and 3/4 to 4/4 respectively. Clay's scene set flag 626 and removed all eight actors. After picking up NeverMeltIce, reloaded and verified 4/4 trainers and 1/1 item. All four entries stayed complete and absent on remote scans from the warehouse.
- Back in the warehouse, used Go Pick Up for Hyper Potion, TM55 and Net Ball. Both games reached 5/5 trainers and 4/4 items.

## Cold Storage ice stops on Recomp 0.4.35

- After Filipe, tapping (15,16) from (19,21) sent both editions back and forth along x=19 between y=12 and y=18. The overview allowed turns halfway across the ice. Replayed using the host's ice route. Both reached (15,16) and stayed there for 420 more frames with walking released.
- From (19,18) tapped (19,15) and slid through to (19,12). Tapping the unreachable (16,14) returned Path Blocked without moving. Rechecked a second line from (17,18) through (17,14) to (17,8). The exit at (8,31) led outside to (164,473) in both games.
- Tapped Glenn then Ryan and verified 5/5 warehouse trainers. Walked to (8,6) then (6,9) for Cheren's question. No mod errors. Other seasonal ice surfaces and the Icirrus Gym still need live checks.

## Drawbridge and Cold Storage travel on Recomp 0.4.35

- Crossed Driftveil Drawbridge westbound in Black and White with fourteen 12-tile map taps from (211,47) to (43,47). Entered Driftveil at (245,432), triggered Clay and Cheren, then continued south across the seamless boundary at (177,448).
- Tapped Ice Heal (17,29) from the warehouse entrance (8,30) and selected Go Pick Up. The card estimated 53 steps. The trip crossed ice, paused for Victor and Patton, resumed after both wins and ended beside the item at (18,29). Verified item 20 in the bag, flag 1135, 2/5 trainers, 1/4 items, no pending trip and zero mod errors in each edition.

## Route 5 story trainers on Recomp 0.4.35

- Entered through the west gate at (376,438) on both PC saves. The Explorer counted only six regular trainers. Tapping the trigger at (372,439) started Cheren (92 in Black, 91 in White), then Sarah and Billy (401 and 402) with Cheren as partner. Selected the left and right targets by touch. Variable 16531 stayed at 1 between fights and reached 2 on return to (358,437). Both Explorers advanced from 0/9 to 3/9 with zero mod errors.
- On separate profiles staged the third starter choice and a lone 1 HP Patrat. Lost to Cheren (90) in both editions. After the blackout, remote Route 5 scans still showed all three trainers open at stage 1.
- Opened trainer page three and checked both preschooler portraits. Sarah in Black and Billy in White show the same five-step story location with only one marker on the map.
- Reloaded both saves, walked to (339,433) and finished the drawbridge scene. The count stayed at 3/9 on return to (336,433) at stage 3.

## Musical Theater Prop Case on Recomp 0.4.35

- Followed Bianca into the theater on both PC saves, picked Watchog by touch and confirmed the outfit. The Explorer omitted the Prop Case. Flag 578 was already set before the lesson, so the receipt checks inventory item 578.
- Replayed from (14,16) after the lesson. Both editions showed 1/2, then 2/2 after tapping through (20,12) to (23,9) for TM49. Verified flag 267, items 376 and 578 and zero mod errors.

## Bolt Badge and coaster battles on Recomp 0.4.35

- Walked both PC saves through all four switches and back to the entrance using the return car from (22,8) to (5,39). Exited to (39,11) in the amusement park. The initial counter stopped at 2/2 after Magnolia and Cody. It omitted Rolan, Colette and Elesa, and neither reward appeared.
- Replayed from the entrance via Items → Fresh Water → Go Talk. Clyde set flag 121 in both editions. Replayed Ride at (16,15) and (49,40) from the respective pre-battle saves. Trainer 67 set flag 116 and advanced the count from 2/5 to 3/5. Trainer 69 set 117 and advanced it to 4/5. The adapter now reads the boarding positions and trainer state from the host coaster module.
- Replayed the leader tap at (28,4) from (34,8). Both games selected trainer 23, awarded badge 4 and TM72 (item 399), advanced variable 16531 and returned to the field at (29,4). Checked 5/5 trainers, 2/2 items and no mod errors in each. The fixture keeps the TM hidden until the post-battle story update.
- After the Colette fight the old cached map could still show Scan or a blank panel after the player reached (49,40). Included live boarding availability in the redraw check. Both editions showed Ride on the first check after returning from (49,42), then tapped through to (34,8).

## Nimbasa coaster boarding on Recomp 0.4.35

- In Black and White at (14,39), tapping (14,38) reported Path Blocked because the track is solid. At an active platform Explorer now hands the north step to Game5, which checks the switch state and runs the actual ride or trainer encounter. Other maps and ordinary floor tiles keep their existing controls.
- Rode from (14,39) to (22,39), defeated Magnolia and pressed the switch at (29,33). Returned to (22,39) and rode to (16,27). The first track no longer served (14,39). Replayed with the Ride button in separate copies, both from the initial platform and from (16,27) after the change. Both trips ended at (22,39) without an error or warning in both editions.
- The adapter test covers both tap targets, stale closed stations and a player moving or standing off the platform.

## N at the Nimbasa Ferris wheel on Recomp 0.4.35

- In Black and White entered zone 64 from Nimbasa. After a Repel expired, tapped (22,14) and advanced the ride and confirmation through the companion. N used trainer 89. Tackle ran out after two opponents. Finished with Slam and returned to the park at (55,15). The original trainer total was 0/0. Also picked up X Attack and scanned and collected the hidden Super Repel near the southeast hedge.
- In disposable profiles with one Patrat at 1 HP, losing to N returned to zone 41 with variable 16526 and flag 553 unset. Replayed the alert tap in both games with Tackle PP restored. The vertical entrance strip now shows one open battle. Winning advanced 16526 to 1, set 553 and showed 1/1 with no mod errors. The test checks that unrelated trigger shapes do not count.

## Day-Care rescue in Nimbasa on Recomp 0.4.35

- Entered from Route 4 in Black and White. The Explorer originally showed 0/0 trainers and 0/0 items even after beating Grunt 279 and getting the Bicycle. The seven-tile event at y=471 advances variable 16521 after victory. Both cards now use the same event, with a single alert at (430,471) and a gift pin when the Bicycle is selected.
- In separate copies with a lone Patrat at 1 HP, lost the fight and returned to the Pokémon Center in zone 41. Neither card was complete and the Bicycle was absent. Tapping the alert in both profiles started the dialogue with both counts still at 0/1.
- The first successful walk from the Bicycle card retried the completed event and reported TARGET UNAVAILABLE. The route now observes the story variable before retrying after a battle. The adapter tests cover the shared trigger, later stages and interruption handling.
- Replayed Items → Bicycle → Walk from (430,478) in both games. Won the fight, received one Bicycle and saw flag 153 set. Both returned to the field at (430,469) with 1/1 in each category, no active trip, no warning and no mod errors. Reloaded completed saves, picked Bike in the Explorer controls and rode to (424,469) by touch in both editions.

## Nimbasa Gate on Recomp 0.4.35

- In both PC profiles defeated Jerome on Route 4, reached 5/13 and entered Nimbasa Gate. The original 0/0 item count missed Professor Juniper's ten Ultra Balls. Crossing (5,10) set 16578 to 1, hid both actors with flag 697 and added ten of item 2.
- Replayed from (5,13) via Items, Ultra Ball x10, Walk. Both profiles showed three steps, started the dialogue, received exactly ten balls and returned to Explorer at (4,8) with 1/1 and no errors. The test verifies an empty inventory does not make the reward available again.

## Route 4 underpass on Recomp 0.4.35

- In Black and White, tapped Burn Heal at (435,557) and selected Go Pick Up. A wild Darumaka interrupted the approach. After fleeing, walking resumed and the item was collected. Tapped Keane beside the fence and won. Staged 100 Repel steps in the disposable profiles, walked north through Jill and Waylon and saw 4/13 trainers including Cheren and 1/7 items.
- At (430,532) SCAN covered the diagonally adjacent pedestrian. At (430,526) the highway obscured the northbound path. Compared the same saves after clearing the hint and cutting the highway deck over the sidewalk and road. The shaded lower path is visible in Explorer in both editions. Taps reached (430,526), (430,520) and (430,514) without errors.
- Staged Skyarrow rail 1 in separate copies and crossed to (107,275) on rail 0 and back to (116,275) on rail 1 in both editions. Inspected both crossings. The adapter test checks the two cutaway axes, the adjacent highway block and reuse of the cached canvases.

## Castelia Gate and Route 4 rivals on Recomp 0.4.35

- In both PC editions the two mandatory fights were missing from Explorer totals. Replayed the gate and Route 4 from separate checkpoints using map taps and a level 60 Watchog. Bianca advanced variable 16556 from 1 to 2. Cheren advanced 16540 from 1 to 2 and left after the Xtransceiver scene.
- Confirmed trainer IDs 509 and 405 in Black, 508 and 404 in White. With starter variable 16432 staged at 0 in separate copies, the opening battles selected 507 and 403 in both. The adapter test checks all three selections before unlock, when available and after victory.
- After the change, tapping the alert on the gate strip started Bianca's scene. The gate went from 0/1 to 1/1, Route 4 from 0/13 to 1/13. Both returned to the field with no mod errors. Reopening the post-Cheren saves showed both wins in both games.

## Street conversations in Castelia on Recomp 0.4.35

- In both PC editions a tap on a stopped pedestrian at (16,37) originally moved the player onto their tile. After the fix, tapping the marker opened dialogue from (16,38). Repeated from (14,38) with a pedestrian approaching from the south. In all four runs the player stayed put and the marker cleared after the conversation.
- Checked that the scan hint leaves the northern sprite visible. The adapter test covers background walkers, expired scripts and reused actor slots. Replayed the Day-Care Lady head tap in HeartGold and SoulSilver and saw her greeting in both.
- Walked north through the Castelia exit into zone 51 at (5,13) in Black and White.

## Top edge of the Explorer on Recomp 0.4.35

- Starting at (15,3) on the fountain map, tapping the middle of the northern exit at (15,0) twice reproduced a return to Home in both versions. The map starts at Gear pixel 24 while the drawer and page controls still owned part of the top row.
- Replayed from the same saves with the header hit areas corrected. Both taps reached (16,62) in zone 32 and kept the Explorer open. The actual back button still returned to Home. The notice runtime test checks the boundary at 23, 24 and 28 pixels.

## Castelia dance team and alley Flash on Recomp 0.4.35

- In both PC profiles battled Mickey at the fountain, Edmond in Narrow Street and Raymond on the pier. Each map formerly showed 0/0. Replayed all three fights from checkpoints and saw each counter advance from 0/1 to 1/1. Mickey sets trainer win 600. Edmond and Raymond use flags 700 and 701. Confirmed all three stayed complete after reloading at the fountain and the two recruits were absent on their original maps. The alternate recruitment order is fixture-tested.
- Walking into the alley event yielded TM70 and changed variable 16574. Replayed from (15,38) via Items, TM70 and Walk. The preview measured 12 steps to the center of the event. The story started on the first covered tile at (15,49), awarding one TM70 and advancing the counter to 1/1 in each version.
- After recruiting both dancers a tap from the curved street at world (11,22) to Mickey (15,17) initially reported Path Blocked. Replayed the direct tap with a grid probe that clears the starting rail. In both editions the player stopped at (15,18) and received an Amulet Coin. Also replayed from the same saves via Items and Go Talk, verified the eight-step preview, one coin, variable 16580 at 5, and 1/1 items with the journey cleared.

## Castelia terrain and return to Gym Street on Recomp 0.4.35

- The floor by Burgh was solid white on the Explorer in both editions. The room mesh uses seven vertex colors on material c03_09_1. Checked the colored fan pattern against the upper screen after including the mesh tint. Also checked the forest ledge from (61,34) to (71,38) and the curved waterfront from (72,39) to (67,67) in both PC profiles. No terrain fallback warnings.
- The room mesh shows identical tracks when the doors are locked and unlocked. Gear now shows closed passages using the host's CasteliaGates data on the live map. Replayed both versions from (39,31) with only the first switch active, checked the barrier at (38,29), touched the second switch at (44,29) and walked through to (38,27). The adapter test checks both required switches, reclosure and canvas reuse. Detached map previews omit the live barriers.
- Reloaded both profiles after badge three. All seven passages were open. Walked back from (32,5) through the middle and east rooms, talked to Kerry, took the southern exit at (32,48) and advanced the Xtransceiver invitation to Route 4 on the companion in both editions.

## Castelia Gym on Recomp 0.4.35

- In both PC profiles walked through the honey walls, activated the switches and defeated Jack (196), Kerry (199), Rick (200), Louis (198) and Burgh (22) with the level 60 Watchog. Originally only Jack and Louis counted. Verified the right switch battle at (38,25) set flag 130 and the left at (20,29) set 131. Their wins did not appear in defeatedTrainers.
- Replayed from the street via the hideout exit in both versions. The Fresh Water offer showed READY with three steps at the Gym entrance. Starting the pickup reached (33,45), talked to Clyde and raised the bag count from one to two, setting flag 120. An earlier synthetic reset of the flag after loading a cleared room left the cached receipt visible, so this verification used the actual first entrance.
- Replayed both switches from checkpoints. The Explorer advanced from 1/5 to 2/5 and 2/5 to 3/5. Tapped Burgh from (32,10) in each version, completed the team choices, verified badge three and one TM76 (item 403), and checked the visible counters changed from 4/5 and 1/1 to 5/5 and 2/2.
- A tap from (26,18) to the switch at (26,17) originally started a scan. Staged both saves back at (26,18), checked that tapping the player still started a scan, then tapped one tile north. Both reached (26,17) and set variable 16384 to one.

## Castelia streets, Prime Pier and Plasma hideout on Recomp 0.4.35

- Walked both PC saves from the Pokémon Center around the waterfront to Gym Street. Tapping the Gym entrance at (25,48) started Cheren and Burgh's scene. Followed Burgh to Prime Pier, checked Bianca and Iris against their markers at (15,12) and (16,12), then walked back. The pursuit interrupted the route at rail 4, distance 24. After dialogue a fresh tap reached Gym Street.
- Before the fix the street showed 0/0 trainers even after winning. Replayed both saves from (12,37), tapped the middle Grunt at (9,33), accepted the challenge and defeated trainer 552 with the level 60 Watchog. The street variable 16559 changed from 2 to 3, flag 796 hid the group, and Explorer went from 0/1 to 1/1. No regular trainer win was written for 552.
- Entered zone 56, returned Munna and received a Yache Berry in each edition. The Smoke Ball was counted as a person and tapping it produced a missing animated actor 9 error in both games. With the fix, tapped the ball at (5,4) and used Go Pick Up from (7,9). Both games showed six steps, stopped at (6,4), gave one Smoke Ball via the native script and set flag 843. The sprite disappeared and the count changed from 1/2 to 2/2.
- Staged a second start directly adjacent at (6,4). The zero-step action worked, but tapping the pin itself triggered the scanner. After changing the hit priority, repeated the marker tap and Go Pick Up in both editions and verified the same bag and counter results. These tests cover the Gear Explorer path on PC.

## Pinwheel exit, Skyarrow Bridge and Castelia on Recomp 0.4.35

- In both PC profiles the Miracle Seed approach ended at (61,34). Before the fix a map tap on (71,38) reported Path Blocked. Replayed from the same saves and saw the eastbound jump from (63,34) to (65,34) followed by arrival at (71,38). In reverse Gear took a detour and encountered Millie instead of jumping west. Rechecked the upper log from a staged (25,48) to (25,43) in both games.
- Crossed both gatehouses, got the Quick Claw from the man at (3,2) and walked the full bridge via Explorer. Verified the lower and upper crossings, the curved approaches, all three pedestrian conversations, the northern stairs and the gate at (113,16). Both editions reached Castelia via zone 252 with no mod errors.
- The entrance board formerly showed seven pins for script 11. Verified one rendered marker at (71,38) and successful dialogue at both edges (70,36) and (72,41) and the middle in each edition. The adapter test distinguishes nonadjacent panels, scripts and rails. The detached travel view uses the same visibility flag, but only the live city view was checked in game.
- Tapped the Pokémon Center entrance at (64,66), talked to the visitor blocking the nurse and watched the marker move from (7,12) to (9,12). Tapped the nurse across the counter, accepted healing and checked all four party members at full HP in each save.

## Pinwheel Forest pursuit on Recomp 0.4.35

- Played the pursuit in both isolated PC profiles with the level 60 Watchog. The twins shared trainer 32. The four Plasma encounters used trainers 295, 309, 296 and 297. Each advanced variable 16554 without setting a normal trainer win. The shared hide flag 549 only changed after returning the Dragon Skull.
- Replayed the encounters from checkpoints. The twins changed 0/10 to 1/10 and the first Grunt brought it to 2/11. The second battle advanced Explorer from 2/11 to 3/12, the third from 6/12 to 7/13 and the last from 8/13 to 9/13. Staged the third replay one tile from the trigger. After the last dialogue all four actors disappeared and the Moon Stone took the item count from 3/12 to 4/13. Verified Chesto Berries from Forrest and Audra and Pecha Berries from Miguel and Irene in both games. Irene used a separate adjacent start.
- Both profiles got stuck at (25,48) on the upper log. Confirmed the game's own plan crosses the wall at (25,46). Repeated from that upper position with Gear touch, walked north to (25,43) and verified the player returned to ground level.
- Oshawott reached level 17 in Black during the double battle. On the lower screen picked Water Sport, opened the move details and replaced it with Razor Shell. Checked the stale Watchog command prompt was gone on both selection pages, the battle finished, and slot four held move 534 with 10 PP.

## Pinwheel Forest radar pickup on Recomp 0.4.35

- Walked west from Nacrene in both PC profiles. Tapping the NPC at (596,583) obtained TM94 and recorded flag 271. Scanning from (597,583) revealed the hidden Super Potion at (603,582). The local route correctly stopped at the fence. Walked back into town and used the northern path through (615,586) to reach the other side.
- The initial native approach faced the floor sign but ordinary interaction left the bag unchanged. Gear now checks the live sign and flag at arrival and dispatches the game's sign event. From (606,586) scanned, tapped the signal, checked the six-step preview and pressed Go Pick Up. Both editions stopped at (603,583) facing up, displayed the pickup dialogue and gained exactly one Super Potion. Flag 941 was set, Explorer went from 1/7 to 2/7 and the route cleared with zero mod errors.
- Returned via town and crossed the two Burgh triggers by touch. Verified both profiles reached (75,71) in zone 155 after the fork dialogue. The hidden pickup action is local to Unova and requires a revealed signal or hidden-item visibility. Tests cover disabled discovery, an occupied tile, a stale pickup flag and an incomplete approach.

## Museum theft and Dowsing Machine on Recomp 0.4.35

- Walked back from the second badge through the library in both PC profiles. A tap across the story trigger stopped the walk at (12,9). Advanced the dialogue on the companion and checked that all six Plasma actors had left at (11,12). Took the west aisle around the exhibit to the museum exit.
- Before the fix both editions had item 471 and a working finder check but only Chesto Berry x3 in the Nacrene list. Replayed the exit from the museum save. Stage 3 had no receipt, stage 4 had exactly one recorded Dowsing MCHN at (644,587), the Scan prompt and 2/2 items. Zero mod errors. The adapter test checks later stage 6 as well.
- Reloaded both city saves, tapped Items and opened the Dowsing Machine card. Both gifts showed Found. The machine card offered the map without a repeat pickup.

## Nacrene Gym on Recomp 0.4.35

- In isolated PC saves for both editions, used a level 60 Watchog to speed up fights. Replayed the gym by touch from the entrance through the second badge. The library counted Carter, Satomi and Lydia as the puzzle unlocked their battles. Verified 0/1, 1/1, 1/2, 2/2, 2/3 and 3/3 in sequence. Fresh Water was recorded on entry.
- Checked the shelf before and after the switch. The stair marker stayed hidden until the shelf moved. Read a book at its new position (16,10), tapped the stairs (12,9) and beat Lenora. Both runs ended at 1/1 trainers and 1/1 rewards in the basement with TM67 recorded and zero mod errors.
- Adapter tests cover the Stamp Book refresh on unlocking a trainer without a fight, repeated scans, trainer movement and the hidden stair marker.

## N outside the Nacrene Museum on Recomp 0.4.35

- In the ongoing Black run answered yes and lost to N. In White answered no and won. Neither run set the normal trainer defeat entry for trainer 65, whose team matched the three level 13 opponents. The city still showed 0/0 trainers before the fix. On reloading those saves, story variable 16530 was 1 after the loss and 2 after the win. The new trainer entry was open in Black and beaten in White.
- Observed temporary actor 251 with model 103 in the live scene. Verified the portrait in the trainer list and card. In separate high-level staging runs in both editions, a map tap on (644,582) started the event from (644,588). Won both fights, advanced the remaining dialogue and verified 0/1 changed to 1/1 and the alert disappeared. No mod errors.

## Nacrene welcome gift on Recomp 0.4.35

- In both editions staged the eastern entrance at (670,599). Tapped Items → Chesto Berry x3 → Walk in Explorer. Gear showed five steps and walked to (665,599). The native scene moved the player to (645,599), added three berries and advanced story variable 16530 from its default to 1. Gear recorded the gift once, cleared the trip and rejected the old row. Removing all three via Inventory.remove on disposable profiles preserved credit.
- Repeated the approach from Stamp Book via the item location and Walk in each edition. Reopened the existing continuous saves at the Nacrene Center and checked the detached city row was already recorded. Both showed 1/1 items on returning to the street. No mod errors.

## Free switches and Nacrene City on Recomp 0.4.35

- In both continuous runs defeated Edgar on Route 3 and went through Nacrene Gate. Gear showed Route 3, the gate, Nacrene City and its Pokémon Center with the correct local terrain and pins. Passed the Cheren introduction, received three Chesto Berries and healed all three party members by touching the nurse. Both saved at zone 20 (7,12).
- The free switch after Edgar’s Pidove used to show only Party. In separate staged runs in both editions the header showed the native Keep Battling answer. Tapping the text kept the lead. Tapping the clock left the question open, then tapping slot 2 sent in level 20 Snivy in each game. No mod errors. The adapter regression checks that forced switches clear the answer.

## Dreamyard touch navigation on Recomp 0.4.35

- In each edition started at (28,27), selected the gift in Explorer Wild and tapped Go Talk. Walked to (31,27), talked to the actor at (32,27), accepted the level 10 gift, declined a nickname and confirmed the receipt in Gear. Black received Pansear and White received Pansage.
- Repeated the approach from Stamp Book via the Dreamyard Pokémon list, page 5, location card and Go Talk. Both reached the same dialogue with no mod errors. These tests cover local routes.

## Dreamyard gift on Recomp 0.4.35

- In isolated PC profiles, tapped the gift NPC via Explorer. Black offered Pansear and White offered Pansage for story choices 2 and 1. Both Gear rows changed from READY to RECORDED after acceptance.
- With story choice 0 and six party members, both games offered Panpour and declined the handoff. Both rows stayed LATER with noRoom set. Variable 0x4083 was 1 after refusal and 2 after successful receipt. No mod errors.

## Standard NPC item gifts on Recomp 0.4.35

- Scanned the field scripts for all available zones in Black and White. Found 25 actors on 24 maps per edition with a complete unconditional common event 2800 call. The adapter matched all 25 in each edition. The scan omits conditional gifts and unrelated events. Bianca's three Heal Balls use a separate story check.
- Used disposable stage 10 profiles. Placed the player beside each of the 25 actors, started the pickup from the corresponding Gear row in code and advanced dialogue by simulated companion touch. Verified the expected inventory increase, receipt credit and rejection of the old pickup row after each handoff. Both games passed all 25 with no mod errors. This checks local interactions, not 25 long-distance routes.
- Covered the Route 1 Potion, three Repeat Balls, TM28, TM31, TM42, TM45, TM49, TM57, TM94, HM04, HM06 and other rewards. Adapter fixtures also exercise moved actors, the legacy Potion receipt, missing operands, variable quantities and a different common event.
- Separately checked the Route 1 Potion from Accumula Town at (790,668). The target was unavailable before visiting Route 1. After a visit both games walked south across the connection to (793,703), started dialogue, gained one Potion and set both flag 132 and potionGift. The row changed to done with travel disabled.

## Bianca's Route 3 gift on Recomp 0.4.35

- Replayed both story saves after Wellspring Cave. Before the fix the inventory went from zero to three Heal Balls, but Items stayed at 1/8. Actor 6 uses script 9 and shares hide flag 572 with the girl. Variable 16533 advanced from 4 to 5 when the gift was received.
- Selected Items, the last page, Heal Ball x3 and Go Talk at (710,563). The preview showed seven steps. The story started at (716,565) and both teams received three balls. Items changed from 1/9 to 2/9 without another map press. Removed all three balls in disposable copies, saved and reloaded. Both Stamp Book item sections still showed 2/9 and the completed row had no active travel target.
- Also started the reward trip from its Stamp Book row in code at (24,9) inside Wellspring Cave. Each edition encountered two wild Pokémon. Fled by touch both times. The route continued outside, resolved the moved actor, started the dialogue and cleared itself after the gift. Both runs ended at 2/9 with three balls and zero mod errors.

## First terrain press after a Unova door on Recomp 0.4.35

- In both editions walked from (6,10) through the Day Care door to Route 3 (749,556). The first terrain press after the map change used to restart the guard. With the shared DS arrival check, tapping (748,561) with 89–94 ms remaining walked there in both games. A separate early tap on the adjacent NPC at (748,556) kept the normal guard and started neither a walk nor a conversation. Zero mod errors.

## Fast Explorer recenter on Recomp 0.4.35

- Staged both editions at (713,563) on Route 3. Tapped the Super Potion at (715,558), then the crosshair during the 250 ms guard. Repeated after opening Map from the card. Before the fix both views ignored the first press. After the fix both returned directly to the centered map. Neither test moved the player or picked up the item.
- Dragged from the card crosshair into the terrain and released back on the crosshair. The card stayed visible, the player stayed in place and neither game reported a mod error.
## Upper screen during party selection on Recomp 0.4.35

- Replayed Route 3 against Al and Blitzle. Black used the saved Oshawott at 21 HP in single-screen mode. In a disposable White run set Tepig to 1 HP to trigger the same replacement prompt in dual-screen mode. After each knockout, the battlefield retained the foe gauge without asking what the fainted Pokémon would do. Tapped Pansear in Black and Patrat in White and reached their command menus.
- Tested the single-screen Medicine picker in both games with a damaged Snivy. The route stayed on top while the party appeared on the companion. HP changed from 18 to 38, Potions from 3 to 2 and the held item stayed in place.
- Placed disposable copies in the Day Care at (6,12). Tapped the attendant, picked Leave Pokémon and chose the second member. In White the initial party triggered a refusal, so repeated after restoring party HP. Confirmed the room stayed visible through selection and Store. Pansear and Pansage were deposited respectively. Both runs returned to Explorer with two party members, cleared backdrop references and zero mod errors.

## Local exit after repeated encounters on Recomp 0.4.35

- Tapped TM46 at (27,9) from the fight area in Wellspring Cave. The 27-step detour collected it in both games and advanced Items to 1/3. Tapping the exit at (30,5) then lost the route during a wild encounter. Traced the cancellation to tick 241 of the encounter animation, before battle.started.
- Replayed the same saves at (24,9) in Black and White with the fix. One exit tap and two Run taps per game were enough to leave the cave. Both reached Route 3 (680,555) with the detailed map, trees, grass and markers visible before another map touch. No mod errors. The adapter test also checks manual cancellation and the stall limit outside the animation.
- Returned to Bianca by tapping her marker from (710,563). Advanced the dialogue, received three Heal Balls in each edition and saw both story markers disappear at (716,565).

## Route 3 and Wellspring Cave on Recomp 0.4.35

- In both story runs tapped the Super Potion at (715,558) from (721,563). Cheren interrupted at (717,563). Switched to Pansear in Black and Pansage in White. After Pansage fainted, used the companion to send out Tepig, replace Odor Sleuth with Flame Charge at level 15 and use it against Purrloin.
- The pickup survived the battle and story dialogue in both games and a further wild Lillipup encounter in Black. Fled by touch. Both games reached (716,558) without a second destination tap and gained exactly one Super Potion. White also resumed walking after fleeing on the way out of the grass.
- Used the Super Potion through Medicine on the lead in each game. Both regained 21 HP to reach 43/43 and 46/46, consumed the item and returned to Medicine. Tapped Cheren and entered Wellspring Cave at (29,5).
- Won the first Plasma fight in both editions. Reached the partner command screen with Cheren against two level 12 Patrat. Chose opposite targets by touch in the two runs. After one Patrat fainted, the surviving target stayed on the right in Black and left in White. Cheren acted automatically. Both won (three rounds in Black, two in White), returned to Explorer at (24,6) with no Plasma actors and advanced variable 16533 from 3 to 4. Saved both profiles.
- Separate controlled trainer fights against Elmer in both games. Set the first foe to sleep (code 2) and the second to healthy (0), then cleared sleep. Verified the first ball changed from yellow to red, the second stayed red and Gear logged zero errors.

## Route 3 twins on Recomp 0.4.35

- Continued both normal story profiles after collecting Patrat. Tapped from (749,556) to (749,562) and then toward (738,563). The twins interrupted at (741,563). Used companion touch for dialogue, both allied commands and individual targets. Kumi & Amy had two Purrloin. After the first faint the target picker kept the surviving Purrloin on the correct side. Both teams won in three rounds.
- Before the change the trainer list missed the twins entirely and stayed at 0/10. Their shared fight uses trigger 15 and variable 16510, which changed from absent to 1 without a trainer win flag. Replayed both battles from the pre-fight saves. Explorer and the Stamp Book section went from 0/11 to 1/11 without moving. Both markers lost their ready badges, each sister opened her own post-battle dialogue, and the final Trainers page had one beaten Kumi & Amy entry. Reloaded both saves at (741,563) and checked 1/11 again before walking west.
- Compared fast and full reads for 427 map IDs in each edition. All 1,698 markers per edition matched, including both new actors. One no-tiles fallback per edition. Zero mod errors. Adapter and contract checks passed, plus 465 regression cases per host on 0.4.22 and 0.4.35.

## Route 3 Day Care on Recomp 0.4.35

- Continued both normal story profiles from Fennel’s lab. Used the stairs, healed at the Striaton Center, crossed the park by the fountain, went north into Route 3, returned to Striaton and crossed again. Both reached (751,571) without panning and showed detailed terrain. The first unvisited travel destination briefly used Unknown Area. Tapped the door at (749,555) and the attendant at (6,7), then deposited Patrat via companion touches.
- The counter only offered Take Back and Cancel, while Gear incorrectly suggested a second deposit. Traced the counter script and temporarily toggled flag 153 in memory. Both games added Leave Pokémon. Restored the original flag. Gear now shows the single boarder with fee and current moves until the second slot is unlocked. Checked the Eggs tab and unlocked view independently.
- On separate test copies staged experience close to the next learned move, then walked in the room to trigger native growth. Black’s Patrat grew from level 4 to 6, learned Bite and cost ¥300. White’s grew from 7 to 8, learned Bide, lost Tackle and cost ¥200. Both previously said No New Moves Yet. Checked the NEW labels, forgotten move, notices, actual withdrawal charges and team moves. Both returned to an empty Day Care.
- Reloaded both grown boarders after saving and restarting the host. Gear retained the changes via the mod save bucket. Also loaded grown boarders without a deposit record and checked that current moves and fees remained visible without claiming no moves had changed. Adapter checks include another PID, changed boarder order and a second stay.

## Blocked move explanations on Recomp 0.4.35

- In staged wild battles on disposable profiles, Disable and Taunt both previously displayed only “Disabled”. In both editions checked native text for Disable on Tackle, Taunt on Tail Whip, Torment on Tackle, Encore forcing Tail Whip and Choice Band forcing Water Gun. Ember at zero PP still displayed No PP. These checks staged the battle effects in memory and exercised the touch UI, not the moves that inflict those effects.
- Tapping blocked Tackle stayed in the move list at 35 PP. Allowed Water Gun advanced the turn and went from 25 to 24 PP. In the Jim and Cas double battle selected Snivy’s move and target, staged Disable on Oshawott’s Ice Beam and opened the second battler’s info. Both showed the correct user and move. Back returned to Snivy’s commands with both PP counts intact.
- In HeartGold and SoulSilver the same touch path still showed Cyndaquil’s disabled Psychic with no turn spent. Zero mod errors on desktop. Adapter and contract tests passed, plus 465 regression cases per host on 0.4.22 and 0.4.35.

## Team selection and move details on Recomp 0.4.35

- On both isolated Striaton Lab profiles, opened the first slot's action menu and swapped the first two native party records in memory. Before the fix Gear still offered actions on slot one under the old starter's name. Now the menu closes and the list shows Patrat first. Used the Gear Swap button and touched slot two to restore Oshawott in Black and Tepig in White.
- With Tackle's summary open, changed its native PP from 35 to 22. Both displays updated without closing. Replacing the move ID in the existing record dismissed the old description. Adapter tests distinguish PP changes and equivalent move records from a different move, a changed item or team order.
- Tackle previously showed “No details available”. Checked all 559 move IDs per edition against the same text bank as the native Summary. Visually checked Tackle in both party menus, Water Gun in Black and Ember in White. This covers data availability for the full set, not line wrapping for every move.
- In staged Route 1 wild battles, checked the physical and special icons for Tackle, Water Gun and Ember and no damage icon for Tail Whip. Opened Tackle details, returned and attacked in both games. Only the selected move needs its description wrapped. Desktop simulated touch, no mod errors.

## Pokédex size and weight on Recomp 0.4.35

- In Black and White the native profile provides measurements without a trainer comparison table. Gear compares a caught Pokémon's selected form with a party member. Bar lengths use the displayed US/EU ROM measurements in inches and pounds. Portraits identify the Pokémon and are not scaled silhouettes.
- On isolated Striaton Lab profiles, opened a staged Deerling entry. Previously the Size tap left the profile unchanged. Tapped Size, switched to weight, cycled all three members, switched to height and wrapped in both directions. Checked equal heights against Pansear and Pansage. Back returned to the profile.
- Staged an egg in slot two. Both profiles skipped the egg and offered two comparisons. Selected Origin Forme Giratina and verified 22 feet 8 inches and 1433.0 lbs. Reordered the team while the comparison was open. Both returned to the profile and reopened with the new lead. No mod errors.
- Parsed positive sizes and weights for 705 species/form records per edition. This validates data coverage, not the layout of every individual entry.
- Rechecked Cyndaquil in HeartGold and SoulSilver. Both opened the trainer comparison, switched to the native balance and returned to the profile. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.

## Seasonal habitat maps on Recomp 0.4.35

- Previously the Gear habitat list had three known locations for Patrat and no Map button. In both disposable Striaton Lab profiles, opened the new map by touch. It listed Dreamyard, Route 1 and Route 2. The fourth native location was unvisited. Cycled the visible locations, then returned to the habitat list with the research panel cleared.
- Staged a Vanillite entry. With none of its locations visited, spring showed Area Unknown. Marked Cold Storage, Dragonspiral Tower and Route 6 visited in the isolated test. Summer and autumn showed one area, winter showed three. Tapped Dragonspiral Tower and Route 6 on the map and checked their captions. The native seasonal arrows wrapped winter to spring and back. The actual game season stayed at spring.
- In both editions checked 649 species × 4 seasons × 61 location masks against the host area records, hidden locations and the profile's known maps. Each sweep checked 158,356 values and retained 245 nonzero masks. This checks data filtering, not the appearance of every map. No mod errors. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.

## Pokédex cry playback on Recomp 0.4.35

- Checked availability against the loaded audio archive and host playback functions. In disposable Black and White profiles, opened a staged Deerling entry and tapped Cry. The live source played, Gear drew a changing waveform from 11,592 bytes, and trying to play while active left the host call count at one. Once it stopped, tapping Play started a second playback. Back returned to the profile and cleared the research panel.
- Checked readable cry data for species 1 through 649 in both editions. Muted effects in each temporary process. The panel displayed Not Available. Restoring the previous gain and tapping Play started playback without reopening the panel.
- Repeated the touch and replay checks on Cyndaquil in HeartGold and SoulSilver (3,448 bytes each). All four runs reported zero mod errors. The desktop backend used a null audio device. These checks cover source playback and rendering, not audible quality on hardware.

## Pokédex forms on Recomp 0.4.35

- Staged seen and caught records in disposable Striaton Lab profiles. Previously the Gear profile for Deerling had no Forms button, even with five native entries. Opened Forms by touch, compared spring with shiny spring, paged the right side through summer, autumn and winter, then flipped the left sprite. Checked both Black and White.
- Selected Zen Mode as the native Darmanitan preference. Compared it with Standard Mode and returned to the profile on Standard Mode. The display changed from Fire/Psychic to Fire and the stat total changed from 540 to 480. The saved preference stayed on Zen Mode.
- In both games staged full normal, shiny and gender masks for 649 species. Matched 2,471 look rows per edition against the native form list, checking form ID, gender and shininess. For the 72 forms of 16 multi-form species, checked attack, primary type and level-up list length against native personal records. These are data checks, not a visual review of all sprites.
- Verified Giratina's alternate height and weight against record 696. For seasonal Deerling and Zen Darmanitan the alternate records contain question marks, so Gear uses the species measurements. Added English labels where the US/EU ROM lacks alternate names. Adapter tests check newly recorded forms, changed preferences and switching saves.

## C-Gear from the Field Kit on Recomp 0.4.35

- In Black and White Dreamyard profiles from before Fennel's gift, only Cut appeared and opening C-Gear directly returned false. After the gift in Striaton Lab, tapped the new Field Kit card in single-screen Black and dual-screen White. The companion uses the native idle panel, including its existing art cache.
- Tapped the logo through shapes 1, 2, 3, 4 and 0. Dragging from Power to the logo and back left communications off with no question. Back returned to the Field Kit. Declined the native power prompt, confirmed it on the next attempt, checked the lit display and confirmed power off. Both ended in the field at (11,7) with communications off. Pressing Start over the panel handed control to the pause menu.
- Recomp's Gear.tap changes the local shape and power fields. The IR, Online and Wireless graphics have no corresponding actions in that routine. No network session was tested.
- Both profiles reported zero mod errors. DS adapter and core contract checks passed, alongside 465 regression cases each on 0.4.22 and 0.4.35.

## Word entry on Recomp 0.4.35

- Opened the native two-word editor directly in disposable Striaton Lab profiles. Held the Pokémon category on the companion and opened its list with A. Before the fix releasing the same finger selected Patrat in Black and White. The editor reuses one object across these views.
- After the fix releasing left the list open in both games. Selected Lillipup by touch. Held a result in the second list and pressed Y to page forward. Releasing at offset seven left the second slot empty (65535). Tapped Cloud Nine and Confirm. Both scripts received 506 and 1242 and returned to the field.
- Verified the instruction panel above the companion controls in single-screen Black and the unchanged native dual display in White. Reopened the editor, searched for A in ABC mode, selected a result and tapped Quit. Both scripts returned no answer and zero mod errors.
- Adapter checks cover changed lists, page offsets, stages, search prefixes and sentence templates. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.

## Musical Theater desk on Recomp 0.4.35

- Moved copies of the Striaton Lab profiles directly to the Nimbasa lobby at (14,16). Played the entrance scene, collected the Prop Case and completed the lesson in Black and White. This covers the theater scripts independently of the journey to Nimbasa.
- Walked away and tapped the receptionist on the Explorer. Gear approached the counter at (14,12). Chose Info and pressed Down five times. Previously the last press switched to a second page showing only Cancel. Now all five topics stay visible, and the footer selects the actual sixth script row. Tapping it returned to the participation question.
- Entered Stardom with Pansear in Black and Pansage in White. Dragged the parasol and racket to the two hands, accepted the outfit, used both appeals and chose to display the final photograph. Both games returned to the desk after judging.
- In single-screen Black the photo previously covered the main display as well. Verified backstage stays on top and the photo appears on Gear. White retained the native dual layout. Tapped the visitor in both games. Black received a comment and White received the Toy Cutlass (Prop 40, previously unowned). Tapped the wall photo at (14,1) and reopened the saved image in both editions. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.
- Adapter tests cover translated Cancel labels, scripts that disable B and paging back from the final row.

## Musical touch controls on Recomp 0.4.35

- Launched the native Dress Up and solo performance routines directly in disposable Striaton Lab profiles. Black used a single game screen and White used both DS screens. This checks the controls independently of the theater's story scripts.
- Previously the companion showed a dim Explorer during Dress Up and the performance. Tapping the two hand positions while the show was accepting appeals left the counter at zero in both games.
- Dragged Prop 89 from (128,128) to the body of Oshawott and Tepig. Both placed it on marker 12, released the pointer and reported one accessory. Tapped OK, returned to the ring, checked the outfit again and accepted. Both dress sessions returned 1 and resumed the field. Clipped the moving cloth to the DS touchscreen.
- Staged Stardom with Pansear and Pansage holding a Red Parasol and a Top Hat. The stage stayed on the primary display and Gear showed the two controls. After the opening, the left and right taps raised the appeal count to one and two. Both shows completed, returned a result and resumed the field without mod errors. Repeated the opening, dragged off Back without leaving and tapped Back to stop. Both returned to the Explorer.
- Repeated with the first-time Dress Up lesson enabled, then ran Forest Stroll, A Sweet Soirée and Exciting Nimbasa in both editions. Each recorded two appeals, returned a result and exited to the field with no mod errors. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.
- Unit checks cover dragging, releasing, cancelling the gesture, tapping OK near the bottom edge, sending a single timed press, and keeping a drag distinct from a request to stop.

## Vs. Recorder and Battle Videos on Recomp 0.4.35

- In disposable Striaton Lab profiles added the Vs. Recorder to the temporary inventory. Generated a Single Train recording in each edition using the host battle engine with a copy of the starter against Subway trainer 1. The native checker accepted both six-input recordings. This did not test earning the Recorder or completing a Subway run.
- Before the fix a tap at the position of Quit on the companion left both videos playing. Black showed the playback controls over the battlefield. Both companions showed the dim Explorer. Game5 playback now uses the native lower controls and rejects live battle submissions. Recording a live battle remains distinct from watching one.
- Opened the recorder via Gear's useItem action, viewed the recording and tapped Quit on the companion. Both tapes stopped and returned to their menus. Played both again to their recorded loss, checked all six inputs were consumed, opened Profile and backed out to the lab. Actual starter HP stayed at 18 in Black and 24 in White. Both returned to the Explorer without script or mod errors.
- On a single display, compact service lists duplicated the list above. The upper view now keeps a still of the loaded field while the companion draws the native list. The adapter test checks one field render per list, rejects an unrelated map and leaves dialogue boxes alone. Dual display continues to use the native upper view.
- In fresh copies, a slide from View to Delete did not open a prompt. Tapped Delete, slid from No to Yes and verified both prompts remained open on No. Tapped No and verified both recordings were retained. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.

## Pal Pad touch controls on Recomp 0.4.35

- Reloaded both Striaton Lab saves with the C-Gear owned and communications off. Opened the Pal Pad from the native Bag using Start and companion taps. Previously the companion kept a dim Explorer while the primary display showed the controls.
- The upper screen now shows the registered friend count and the companion shows the menu and keypad. In Black (single screen) and White (dual screen), tapped Register Friend Code, advanced the prompt, entered 1, 2 and 0, erased all three digits and backed out to the menu. Back returned to the field with no active script or mod errors. No code was submitted or registered.
- Repeated the keypad and cancel sequence after opening the item via the Gear adapter in each edition. Both returned true from useItem and cleared the global panel on exit.
- Dispatch uses the host terminal app's pointer only for the matching native paint and pointer methods. Adapter tests cover both display modes, page and question changes during a press, movement outside the tap tolerance, and fallback for a nested detail view. Other terminal services and network transactions were not verified by the Pal Pad test.

## Stale ground items on Recomp 0.4.35

- Reproduced in Black and White after picking up the Poké Ball at Dreamyard (17,10). The counter was 4/7 and the tile returned no object. Pressing A gave no second item, yet the upper screen still drew it. Reloading cleared the sprite.
- The retained animation contained both the old Potion and Poké Ball copies. After script completion Gear now hides only copies matching a visible pickup script with its collected flag set. Replayed both pickups on each edition. The ball was visible before pickup and gone immediately afterward on single and dual screen, without moving or reloading. Checked that the zone actor, other uncollected items and non-item actors remain unchanged in the adapter test.

## Fennel and Amanita on Recomp 0.4.35

- In both editions walked back from Dreamyard to Striaton, tapped the door at (789,594), the stairs at (8,2) and Fennel at (11,8). Declined communications via the companion, confirmed the restriction and declined the tutorial. Received the C-Gear and Pal Pad, returned to the Explorer and checked that cgear was true and cgearActive false. Start opened the touch menu in both editions. Wireless features were outside this test.

## Dreamyard Cut and interrupted pickups on Recomp 0.4.35

- From the healed post-Gym saves tapped the tree at (23,26). White declined once and confirmed that the tree was still tappable. In both editions chose Yes, watched Patrat use Cut and checked that the tree marker disappeared and the host tile became floor. Continued past Bianca through the opening, then collected X Defend from (37,21).
- The Parlyz Heal card originally reported five steps from (37,21) to (35,18) by coordinate difference alone. The ruins require a detour. The local item compass now counts native planned movement steps to the adjacent pickup position and keeps the arrow pointing at the item. Unknown routes show a dash. The estimate is reused while the card stays open at the same position. Go Pick Up still checks the current object, permissions and route.
- Replayed from the Center on Black and White. X Defend showed five steps from (33,22) and reached (37,21). Parlyz Heal showed 62 steps before any route was installed. Both installed paths had 62 steps ending at (35,17). The count represents the initial plan. Story movement and later replanning can change the distance actually walked.
- Beat both Team Plasma grunts and resumed the trip to collect Parlyz Heal after Fennel collected the Dream Mist. Reloaded both saves at (35,17). Repel at (45,12) had no route, so the card showed Path Blocked and suppressed Go Pick Up. Tapping the old button did not move the player. Map still centered on the target. For Potion (22,17) and Poké Ball (17,10), both estimates matched the installed paths of 32 and 10 steps. Collected both and reached 4/7 in Black and White. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.

## Trio Badge and Gear Trainer Card on Recomp 0.4.35

- Loaded the two story saves after the Gym puzzle. In Black triggered the three-leader introduction from the stairs, then tapped Cilan. Switched to the Dreamyard Pansear against Pansage and won with Incinerate. In White defeated both Dreamyard trainers, accepted Pansage, healed, returned and beat Cress with Pansage as the last Pokémon standing. Both games awarded the Trio Badge and TM83.
- In Black the original Gear card counted 1/8 but showed a generic medal. The native case displayed the vertical Trio Badge. Gear now loads the eight centered case cells from the active game and selects their palette using the native read-only polish calculation. Separate caches per palette avoid changing the Pokédex art.
- Relaunched both profiles and opened the Gear Trainer Card. Confirmed UNOVA, 1/8, the colored Trio Badge and seven dimmed silhouettes. All eight draw calls succeeded on each cartridge. Opened the native case, tapped the first badge to verify the receipt date and obedience message, then closed it and returned to Explorer with 2/2 trainers.
- Walked back through the open Gym to trigger Fennel outside. Advanced to her lab and received HM01 by touch. Used the field bag to teach Cut to Patrat in both editions. Verified move 15 in slot three in Black and slot four in White. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.

## Striaton school and Gym on Recomp 0.4.35

- Tapped the guide blocking the Gym, entered the school and reached Cheren at the board in Black and White. White won with Tepig. After losing in Black and returning to the Center, defeated both Dreamyard trainers and accepted Pansear from (32,27). Declined the nickname, verified species 513 in slot three and used it to beat Cheren on the rematch. Tapped the leader outside the Gym and received Fresh Water inside in both editions.
- Before the fix, the main view showed a closed curtain and the minimap showed a clear path with no switch markers. In White, tapping beyond the first curtain walked into the barrier. Even after the curtain opened, repeat taps at (12,31) and (11,32) reported Path Blocked. The static terrain rows still showed floor at y=34.
- Gear now draws the seven-tile curtains and highlights all three active floor switches equally. The route planner excludes closed curtains. In both editions a tap to (12,33) stopped at (12,37) without approaching the barrier. In White (12,36) left the curtain closed. Tapped (15,36) in both games and walked to (12,31) without reloading. The second switch at (9,26) opened the next passage. Left White to heal, returned with stage 3 intact and walked through both open curtains.
- Beat both Gym trainers in both games. Used Fresh Water in combat in White and from the field bag in Black. Declined Focus Energy in Black, and used the forced replacement in White to win with Patrat. Both counters reached 2/2. Tapped (12,16) to open the last curtain and walked to (12,10) at stage 4. Regression checks passed 465 cases on each of 0.4.22 and 0.4.35. The terrain fixture verifies switch updates without new canvases.

## Route 2 to Striaton City on Recomp 0.4.35

- Both editions blocked the uphill tap over the ledges. Walked through the eastern grass at (783,624), tapped the third trainer at (784,620), won and saved. Fresh launches retained 3/3 trainers and the last Potion. Used it by touch and verified the count fell to zero.
- Tapped (786,613) to trigger Bianca. Defeated her first Pokémon, declined the optional switch with the Gear back arrow and confirmed both starters stayed in. Won against Tepig in Black and Snivy in White. The trainer counter stayed at 3/3.
- Tapped across the northern boundary to (787,606) in Striaton City. The city terrain appeared without panning. Walked to (787,599), then (787,592) and tapped the Center entrance (781,587). Tapped the nurse from (7,18), reached (7,12) and chose Yes. The starters recovered to 34 HP and 36 HP respectively and Patrat had 18 HP in both games. Saved inside the Center.

## First Bag open after loading Route 2 on Recomp 0.4.35

- Reproduced a host crash in both editions after a cold launch in single-screen mode. Opened Start and tapped Bag while the first item was a Poké Ball. View.lua:355 tried to draw Trash before Back had created the shared buttons. Creating them when the bag panel appeared was too late for the first frame. Gear now prepares the native renderer ahead of time. Dual-screen White already worked with its separate layout.
- Relaunched both single-screen games. The bag opened on three Poké Balls. Tapped past the Town Map to Potion, chose Use, tapped the starter and acknowledged the result. The inventory dropped from two Potions to one. Oshawott went from 3 to 23 HP and Tepig from 9 to 29 HP.
- From Explorer tapped (763,634) then the trainer at (774,633). Both games reached dialogue at (773,633), won via Water Gun or Ember and returned to Explorer with 2/3 trainers. Regression checks passed 465 cases each on 0.4.22 and 0.4.35.

## Running and forced replacement on Route 2 in Recomp 0.4.35

- On both desktop saves selected Run and tapped the Potion at (748,641). Step time dropped from 0.267 to 0.133 seconds. Fled from a wild encounter, resumed running and confirmed the bag count rose from one to two. Tapping the first trainer also resumed after a wild battle. B was released during battles and dialogue.
- In single-screen mode let the starter faint. The native party previously covered the field above Gear's party picker. After the fix the field stayed visible and tapping Patrat on Gear switched it in. Black won and White returned to the Center after losing. Neither retained movement input.
- Replayed with Water Gun in Black and Ember in White. Both won and saved at (754,637) with one of three trainers and one of six items recorded.

## Gate bulletin board and script pictures on Recomp 0.4.35

- In Black and White healed at the Center after N and walked west through the gate at (768,647). Tapping the information sign at (8,3) opened the scrolling board. The lower screen stayed dim and a tap did nothing. After the fix, used Continue on both editions to leave the board at (8,4) and regain Explorer without a hardware key.
- On the same disposable profiles invoked native subway map, Unova diploma and Institute results scripts directly, using a sample score for the results. Verified the button stayed inactive during the reveal, then closed each view by touch with no mod errors. This tests each view independently of unlocking the underlying activity.
- Tapped the west exit at (1,5), arriving on Route 2 at (760,648). Advanced the call and gift sequence via touch and confirmed the running shoes flag in both test saves.

## Route 1 to Accumula Town on Recomp 0.4.35

- Continued both desktop saves from the Potion gift on Route 1. Fled from Lillipup and the walk continued to (790,681). Accepted Bianca's comparison and advanced the Xtransceiver scene by touch. At (790,673) the main view showed paving ahead, but Explorer stopped at Route 1.
- Live Explorer now uses the neighboring outdoor matrix cells within the existing terrain rendering budget. On both editions tapped through the north edge to (790,668) in Accumula and south to (790,675) on Route 1. Repeated with a held touch. The lens showed five and seven steps respectively and release reached both targets. The next map's name and markers follow discovery settings.
- Walked to Professor Juniper, followed the Pokémon Center tour and confirmed healing via the nurse across the counter. Both party members returned to full HP. Exited, tapped the gathering, advanced the speech and won the first N battle with the bottom screen in both games. Saved at (786,658).
- Reloaded those saves. From Route 1 tapped the Accumula resident at (773,666) and reached dialogue at (774,666). Returned to Route 1, tapped the Accumula sign at (796,664) and read the town description at (796,665). No additional touch was needed after crossing.
- Probed 148 directed outdoor block adjacencies per edition on the desktop test profiles. Each resolved to its expected neighboring zone and the actor and sign probes completed without errors. This verifies ownership, not passability or story conditions for every boundary. Indoor, rail and detached previews keep their previous framing. Regression runs passed 465 cases on each of 0.4.22 and 0.4.35.

## Continuous opening story and interrupted Route 1 conversations on Recomp 0.4.35

- Loaded separate stage 1 test saves in both desktop editions after the two rival battles. Walked downstairs, accepted the gift from Mom, left home, visited Bianca and tapped Cheren outside the lab. Declined the nickname, accepted the Pokédex, received the Town Map and walked into the Route 1 tutorial. Both saves reached stage 5 at (788,725) with five balls. No story flags were injected for this sequence.
- Tapped the person at (794,703) in both games. A wild Patrat interrupted at (793,705). Caught it with the second ball using the Gear bag. The Explorer count became 1/5 but the character stopped. Tapped again and received a Potion. Saved and reloaded these isolated profiles.
- Game5 discards the native route before battle.started. Gear now keeps the destination from the interrupted step and rechecks the player, map, position and target before resuming. Tests reject a changed script, a trainer fight and displacement.
- Repeated the approach from (790,709) on copies using a forced native wild encounter in the same grass. Tested fleeing immediately, fleeing after failed throws, and catching a weakened opponent. Both editions resumed at (793,704) and opened the conversation at (793,703) without another tap or mod errors.

## Explorer label placement on Recomp 0.4.35

- In both desktop editions, tapping the P2 Laboratory sign at (3,1) from (6,8) used to open travel controls. The label now moves to the lower left. Opened and closed the controls there, then tapped the sign and reached its dialogue at (3,2) with zero mod errors. Tested English Gear in Black and German Gear in White.
- Added a temporary exit marker at (3,9) in the test harness to occupy both left corners. Both editions moved the button to the upper right, opened and closed the controls there and still read the sign. Checked the Day-Care Lady via Explorer in HeartGold and SoulSilver as well.
- All 465 regression cases passed on each of 0.4.22 and 0.4.35, including both Explorer skins and touch ownership after the button moves.

## Detached terrain sweep on Recomp 0.4.35

- Built all 426 tile-bearing previews per desktop edition. Rendered a 128 by 128 sample at the floor tile nearest the initial focus. Initially three maps failed in each game. P2 Laboratory included an unrelated building bank in its disconnected lower block. White Forest zones 295 and 424 reused generated Black City block numbers from the active field. The preview now shares only static ROM block IDs and excludes the disconnected block from the lab.
- Ten gatehouses using block 514 had a mostly blank sample. The collision grid labels unused space as floor. Cropped the trailing space without changing door coordinates and centered the room. Sampled in forward and reverse map order. All 426 samples per edition rendered without errors and had identical PNG hashes between runs. This checks one view per map on a disposable profile, without testing every season, population or camera position.
- In both games tapped the P2 Laboratory exit at (6,9) and reached the island at (725,712). Tapped the Nacrene Gate exit at (15,5) and reached Route 3 at (679,599). With Route 3 trainers cleared, tapped both entrances again from outside. Both editions returned to the gate at (14,5) and the lab at (6,8). Visually checked the gatehouse, lab and outdoor terrain.

## Pokémon League terrain on Recomp 0.4.35

- Both desktop editions still showed schematic terrain well after arriving through the summit. The League entrance (zone 136, block 120) was the only single-room mesh wider or taller than 32 tiles in the scan. Its 64 by 64 floor now uses the same source mesh for all four canvases.
- Repeated the summit tap and inspected the map at (32,57) after the field script, then again 120 frames later. The path, pillars and cliff were visible without a pan. Tapped (30,54) and (34,54) across the canvas boundary and reached both exact cells in both games with no visible seam or mod errors.
- Automated graphics checks cover all four offsets, two new canvases per draw and reuse when only the lower right remains visible.

## Rail doors and summit trigger on Recomp 0.4.35

- Checked 214 rail doorway cells across 19 rail-enabled zones per desktop edition. Compared projected links with the game's reverse step from each entrance landing. 210 cells led to another map. Four had no direct room destination, including the three-cell scripted summit. Two cells of the Victory Road cave lacked projected coordinates. Its marker now sits one tile above the landing at (16,30).
- On both editions tapped the cave and arrived in zone 222 at (18,20). Tapping the side of Skyarrow Bridge's gate at (89,273) now enters zone 251 at (13,1). Before the fix the approach stopped on the bridge.
- On both editions tapped Victory Road's summit from rail 60 at (3,-2). Previously blocked, the field script now takes the player to the Pokémon League. Waited for the fade and automatic movement to finish at (32,57) in zone 136. Observed schematic terrain there, tracked separately.

## Regional doorway coverage on Recomp 0.4.35

- On both desktop editions, visited Castelia and its Pokémon Center, opened Castelia on the regional map, panned and tapped the Center at (64,66). Tapping the middle of the exit at (7,19) previously displayed PATH BLOCKED. Only (6,19) worked. All three cells now link back to Castelia, with a single centered door icon. Repeated the center tap on both editions and visually checked the centered room and restored city view.
- Built detached previews on disposable stage 10 profiles. Of 427 zones, 426 supplied tiles and each edition produced 397 sign markers. Zone 300 returned the host's no-tiles response and had no doors, actors, signs or Town Map point. The initial scan found 750 missing touch cells per edition on wide doors whose corner was active.
- Compared 1,552 non-rail doorway cells per edition with native field queries after the fix. Black had 1,492 active and 60 unavailable, White had 1,488 active and 64 unavailable. All matched, including 753 active non-corner cells in each edition. The gates in zones 375 and 379 led to zone 0 in Black and zone 424 in White. These are destination checks for this story state, not walkthroughs of every building or checks of all rail landings.

## Reading signs on Recomp 0.4.35

- Route 1 previously showed PATH BLOCKED when tapping (791,725) on both desktop editions. Rechecked through the regional detail view and independently through Explorer from (788,732). Both stopped at (791,726), faced up and showed the Route 1 text. Only the four ordinary signs appeared. The hidden item at (760,756) was excluded.
- Reproduced a separate remote failure on Route 3 from inside the Day Care. The host treated an explicit false rail as a rail and classified all three signs as walls. Clearing the detached probe's rail and deck restored the signs. On both editions panned to (719,561) and selected Read Sign. The player exited the building, walked to (719,562) and opened Trainer Tips. Used disposable profiles with trainers cleared, progression flags set and Repel.
- Checked the projected street coordinates in Castelia. The pedestrian at (60,75) opens a conversation from (61,74) in both games. The rail sign at (71,56) opened the Castelia Street directions from (72,57) in both games. Tests cover moved signs, actor overlap, excluded pickup scripts and keeping the live rail intact.

## Regional conversations on Recomp 0.4.35

- Both desktop editions showed an empty Day Care preview before the actor pass. Rechecked from inside the room and from Route 3 at (747,557) after visiting. Opened the door on the regional preview, tapped the attendant at (6,7), chose Go Talk and confirmed. All four attempts reached (6,9) facing the counter and opened her native dialogue with zero mod errors.
- The room now shows both the attendant and guest. Outside the room it omits the player. The interaction resolves object 0 and script 2201 again after the warp. The adapter test rejects hidden, changed-script and wrong-map targets.

## Regional detail maps on Recomp 0.4.35

- Both desktop editions previously returned no travel action for Route 1 while standing there. Selected Route 1 by touch and opened the detail view. Tapped (788,728) from (788,732), selected Run and started. Both reported ARRIVED on the correct tile.
- Visited Route 3 before entering the Day Care on disposable profiles with trainers cleared, story flags staged and Repel. Opened Route 3 remotely, dragged the preview and tapped (716,558). Both left the building and continued past the map boundary to the exact pin. Repeated with the adjacent Super Potion marker. Both stopped beside it, collected one and returned to the field after manual dialogue confirmation.
- Panned to the Day Care entrance, opened the room and used Back. Both restored Route 3 at the same offset with zero mod errors. The host labels this interior ROUTE 3. No Thor performance measurements yet.

## Detailed Stamp Book previews on Recomp 0.4.35

- Reproduced a schematic Route 3 preview on both desktop editions. Selected the Max Ether pin through the Stamp Book, then placed the temporary player inside the Day Care with the same location open. Compared the 313 by 137 pixel map interior locally and remotely, at two capture times each. All four samples per edition matched exactly, including the pin, trees, water and grass.
- Switched between Antidote, Awakening, Great Ball and Max Ether by selecting the corresponding model entries. Both profiles stayed in the Day Care at (6,12), the live scene retained one mesh block, the previous preview released its renderer each time and Back returned to the list. Zero mod errors.
- Tests cover a two-cell rendering budget, all-or-nothing preview overlays, isolated player and mesh state, and releasing the detached canvases. Hardware timings remain unverified.

## Resuming pickup routes after story battles on Recomp 0.4.35

- On both desktop editions, started the Route 3 Super Potion trip from inside the Day Care on a disposable profile with the story triggers active. Used a high-level lead, staged moves and Repel. Initially the twins interrupted the final leg at (741,563) and the player stayed there after winning with zero Super Potions.
- With route tracking enabled, defeated Kumi & Amy and then Cheren using simulated battle inputs. Advanced dialogue with the normal confirm key. The game resumed walking after each battle without another map tap. Both editions finished at (716,558) with exactly one Super Potion, no active trip, no native route and zero mod errors.
- On separate runs, pressed Right during the pickup approach after leaving the Day Care. Both controllers stopped and stayed stopped. Unit tests cover a changed pickup flag on the same actor, cancellation, a repeated interruption at the same position and an already-collected item.
- Retested the Explorer item action via companion taps on Route 3 and Victory Road in both editions. Max Ether and TM12 each went from zero to one. Repeating the action did not start a second route.

## Stamp Book item trips and Flash on Recomp 0.4.35

- Reproduced the missing Go Pick Up action from the Route 3 Stamp Book in Black and White. Used simulated companion taps through Album, Route 3, Items, page 2 and Max Ether. Started at (688,582) and approached the object at (681,582) from (682,582). Advanced the pickup dialogue with the normal confirm key. The host set flag 1149 and incremented item 39 from zero to one. Gear showed 1/8, marked the object found and rejected a second pickup.
- Started the same pickup action directly from inside the Day Care with a known Route 3 Super Potion target. The normal event at (741,563) interrupted the route with the Kumi & Amy battle. With trainer wins and story variables 16510 and 16533 staged past those events, both profiles exited the building, walked to (716,558), collected one Super Potion and returned to the field. This does not verify resumption after a story battle. The native route could not reach Max Ether from the building exit and reported Path Blocked without taking an item.
- On Challenger's Cave map 352, verified a restricted Explorer view before Flash and a full view after using Flash in the Field Kit in both editions. Separate unit checks cover detached cave previews while the live map is lit and withdrawing item permission during a trip.

## Stamp Book marker scans on Recomp 0.4.35

- Opened Goals and Stamp Book and inspected the Accumula Town entry in both desktop editions. The full scan initially spent several hundred frames loading. On the changed build the scan was complete at the first check 75 frames after the initial app capture.
- Compared every marker in order, including all fields and local coordinates, across zones 0 through 426 on Black and White. Each had 1,696 equivalent markers and one fallback to the full overview. Zero mod errors.
- Ran both orders to check for cache bias. Reading full overviews first took about 694–702 ms versus 19–20 ms for the subsequent marker scan. With the new scan first it took 73–75 ms versus 657–679 ms for full overviews. These are aggregate desktop read times and exclude UI, encounter data and rendering.

## Seasonal calendar on Recomp 0.4.35

- Staged a Friday with Royal Unova and Black Empire unlocked in isolated Black and White profiles. Checked each hour at minute 15 in all four seasons against the native clock. Gear previously switched from Day to Night in the middle of Evening and put a missed cruise above a still-open battle.
- All 96 samples per edition matched after the change, including the remaining minutes to boarding, closing times and ordering of open versus missed events. The clock offset was local to the test player.

## Poké Transfer controls on Recomp 0.4.35

- Opened the native catching screen directly with six temporary party records and muted test audio. The lower display initially stayed on Explorer and dragging produced zero shots in both editions.
- Verified meadow above and full deck on the companion in Black with the host in single-screen mode and White in dual-screen mode. Dragging beyond the companion cleared the grip and pointer with zero shots. Dragging from (128,70) to (152,125) and releasing fired exactly once at (80,75). Quit returned the native quit result and the test script returned to the field with zero mod errors.
- No source save was opened and no Pokémon were transferred. This verifies the controls only.

## Script portraits, Musical photos and numeric entry on Recomp 0.4.35

- Reproduced a missing touch target for each of these screens on Black and White desktop. Used native script command 0x227 twice in the same event. One simulated touch dismissed Snivy and a separate touch dismissed Oshawott. Both profiles returned to the field. A unit test replaces the portrait during a press.
- Opened a staged Stardom photo with four actors. Inspected the companion image and closed it by tapping. This does not exercise a performance.
- Opened the local number pad with four digits. Early OK after entering 0 kept the pad open. Entering 917 then OK returned 0917. Exit on a new twelve-digit pad returned nil. Zero mod errors. No request to a network service.

## Town Map and team selection on Recomp 0.4.35

- Opened the native Town Map and Entry services directly in isolated Black and White profiles. Both previously showed a dim Explorer. Checked the upper and lower displays after enabling touch.
- Zoomed in, dragged from (150,80) to (209,127), verified the offset changed from (104,42) to (44.8,-4.4), zoomed out and closed the map. In Fly mode marked zone 397 visited, dragged from the selected destination and verified the map remained open. A subsequent deliberate selection returned 397. This run covers the destination picker only.
- Requested two party members and excluded Oshawott. Confirming too early produced message 88. Inspected the banned slot, cancelled its menu and chose Tepig then Snivy. Both scripts received slots 3,1 and returned to the field with zero mod errors.

## Move Reminder on Recomp 0.4.35

- Reproduced the dim Explorer under the reminder on both editions. Ran Game5 script command 0x1e9 with a staged level 50 Snivy. The command built the list from native level-up data. This tests the reminder interaction, not the NPC or Heart Scale payment.
- Moved down twice and up once by touch. Declined Vine Whip, selected it again and confirmed. Verified move 22 in slot 2 and a successful script result. Repeated with a full moveset and selected Wring Out (378) for replacement. Verified move 22 in slot 2 with four moves in total.
- Cancelled a separate attempt by touch and confirmed the exit. Result 1 left the original single move intact. All profiles returned to the field with zero mod errors.

## Y shortcuts on Recomp 0.4.35

- Reproduced the missing lower menu with seven registered shortcuts. In both editions paged forward and cancelled a move on entry 6, moved the Pokédex search shortcut from 5 to 7 to 1, selected the Bag on page 2 and tapped again to open it. Back returned to the field.
- Staged all 25 numeric shortcut slots on disposable profiles to check paging limits. Paged to the final entry, moved Options from 25 to 1, opened it and returned to the field. Checked the first and final IDs and zero mod errors. This verifies list handling, not the availability of every registered item.
- Verified visible arrows on the native skin and guarded release after list or insertion cursor changes in adapter tests.

## Native pause menu on Recomp 0.4.35

- On both stage 1 story profiles, opened the menu with Start and used the companion to close, choose Save and decline, enter and leave the Bag and party, and cancel Exit. Held a touch over Save while closing and reopening the menu with controls. Releasing it left the menu open. Black kept the field above the buttons in single-screen mode. White retained the native dual screens.
- Staged a six-button layout, the first badge and a late seen species on disposable copies. Tapped the badge and rubbed it from zero to eight polish points. Flipped the trainer card and drew a continuous stroke with 596 ink pixels. Confirmed that lifting cleared the pen. No changes were saved to disk.
- Opened the native Pokédex, dragged from cursor 1 to 135 and back to 1, opened the first species and backed out twice. Opened Options, paged from 1/12 to 12/12 and returned to the menu. Both editions reported zero mod errors.

## Early field control and saving on Recomp 0.4.35

- Played from opening to the end of both rival battles using fresh profiles without party or battle edits. Used native movement to approach the gift, companion controls for the opening, prompts and both battles. Black chose Oshawott, White chose Tepig. Both defeated Bianca and Cheren and returned to free movement at stage 1.
- Reproduced an inactive home screen even with no event running. Game5 WorldAPI reports script busy until stage 5. Restricted the exception to free local movement between scenes on the active profile. Native checks on world operations remain in effect.
- Repeated the full opening and both battles after the fix. On return to the field, the home tutorial was visible and Gear matched the healed party at 23/23 HP in Black and 24/24 HP in White.
- On both stage 1 profiles dismissed the home tutorial, tapped Explorer and walked in the bedroom. Tapped the staircase at (9,2), advanced the downstairs event by touch and verified stage 2. Tapped the front door at (5,10) and arrived in Nuvema Town at (782,749) with the detailed map visible, no dimming and no mod errors.
- On separate test profiles opened the native field menu and focused Save via game controls. Selected No on the companion and verified 2,468 money on disk. Selected Yes with 3,579 money in memory, advanced the success message by touch and verified 3,579 on disk. Repeated in reverse in both editions. The companion displays the native prompt only for the boolean Game5 save window.
- Restarted the host and loaded both test profiles from disk with 2,468 money. All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Title screen and save selection on Recomp 0.4.35

- Reproduced the missing companion menu in Black and White. Tested fresh profiles separately from isolated desktop profiles written by Game5 persistence with name TestAZ and 2,468 money. Black used a single game screen and White used dual screens.
- Tapped through the opening, title and New Game into Juniper's introduction on both empty profiles. With existing files, selected New Game, held a touch for 140 frames over the future Yes button during the warning, and released it. Both games stayed at the confirmation with No selected. Declined, returned to the title, chose Continue and checked the name and money in the field. The save files remained byte-identical.
- Opened Mystery Gift, viewed the empty Card Album, opened Info and advanced the first topic, then inspected the three receive methods and backed out without requesting a gift. Opened Battle Competition, advanced its greeting, viewed Info and backed out to the title. All by touch in both editions with zero mod errors.
- The separate Digital Player ID check returned a native communication error in both games. Verified dismissal and return to the title. No successful online lookup, competition or gift download verified. Card action buttons, pending download cancellation, refused saves and replacement of a save during a press were covered by adapter fixtures only.

## New game and starter selection on Recomp 0.4.35

- Reproduced missing companion prompts during the introduction on both editions with fresh desktop profiles. Used Black in single-screen mode with desktop companion and White in dual-screen mode.
- Started a new game with the native title controls. Advanced Juniper's introduction by touch. Declined the initial character choice in both games and selected the other character. Entered AZ on the companion keyboard and confirmed it. Both choices persisted into the bedroom scene.
- Used native movement and interaction to reach the present. Advanced the gift letter on the companion, chose Snivy and declined it. Selected Oshawott in Black and Tepig in White. Checked the species on the confirmation screens and verified starter IDs 501 and 498 respectively on entering the first battle with Bianca. Both runs reported zero mod errors.
- Tested invalidation of held choices after a script change and the native starter zoom delay. Verified all six translation catalogs.

## Touch keyboard on Recomp 0.4.35

- Reproduced the dim Explorer when renaming Box 1 in the Accumula Center. In Black with the desktop companion and White in dual-screen mode, erased BOX 1, typed Gear, switched tabs and case, added and deleted X and confirmed Gear in storage.
- On both disposable profiles the native five-digit validation kept the editor open. Reset to BOX 1. Black accepted eight of nine Zs. White left the default name intact after empty input.
- Ran the party nickname script. Verified Zy by touch with QWERTZ in Black and QWERTY in White, including both cases on both letter tabs. Checked the symbol tab separately.
- Started the native hatch sequence with a staged Oshawott Egg in each game. Advanced the hatch message, chose Yes, entered A by touch and confirmed the nickname, cleared Egg flag and return to the field with zero mod errors.

## PC Mailbox, Help and records on Recomp 0.4.35

- Reproduced the dim Explorer under Help in Black and the Mailbox in White. Opened both services from the Center PC by touch in each game. Used disposable profiles, Black in single-screen mode with desktop companion and White in dual-screen mode.
- Read Bianca's welcome letter, backed out, declined erasure and verified the exact original letter remained. Held a touch in Black across the appearance of the erase confirmation for 175 frames. No deletion occurred. Gave the letter to Snivy, verified item 140 and the original letter object on the recipient, then closed to the field.
- On both profiles with eleven letters, paged to slot 11 and back. A lead already holding a Potion retained it and the Mailbox retained all eleven entries. Gave the same letter to Oshawott and verified ten letters remained.
- Dragged the Help scrollbar from the first to the last position (top row 23) and back. Read the Continue topic, backed out and shut down the PC in both games. With staged clear records inspected the first team in Black and paged to the second Hall of Fame entry in White. Entered and left team details and returned to the field.
- All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Center PC and storage on Recomp 0.4.35

- In Accumula's Center the Explorer walked from (7,15) to (4,12) but faced left and never opened the PC. A tap on the terminal at (4,11) now uses the native interaction route for attribute 214. Check the attribute again while walking. Both games turned up and showed the boot message.
- The storage service had no companion panel. Split the game's box and summary views and forward Quick Move gestures to the host. Tested Black in single-screen mode with desktop companion and White with the dual-screen setting. Starting with a tap on the PC, selected Someone's PC, inspected Oshawott's summary and moves, deposited it in box 1 and checked the party shrank to two.
- In both editions dragged off the display and onto an unused area. Both left the original Pokémon in slot 1. Dragged to slot 2, withdrew the same object to party slot 3, verified the source was empty and closed the PC to the field. Used only touch input.
- Separately opened the PC service and used Move Items to transfer Potion (17) to the lead and back, then moved Oshawott into the Battle Box and back in both games. Verified held items, identity, source slots, field mode and zero mod errors.
- Checked stale box routes, cancelled drags and changed slots in adapter fixtures. All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Poké Mart on Recomp 0.4.35

- Reproduced a dimmed Explorer for both buy and sell. Added a paged purchase list, quantity buttons and confirmation on the companion and enabled the native Bag picker for sales. Host input handles all changes to inventory and money. Adjusted narrow text buttons after the four quantity labels appeared as ellipses.
- In Black and White tapped the clerk at (11,16) from the Center Explorer on disposable desktop profiles. Bought two Potions with 3000 and five in stock, verified 2400 and seven, then exited to the field. On fresh profiles selected Sell, opened the Medicine pocket and declined a sale of two Potions. Verified 3000 and five. Repeated and accepted, verified 3300 and three, then exited. Also tested both transactions through the single-screen host services in each edition.
- In Black held a finger for 180 frames across the transition from printing to confirmation and verified no purchase. Declined, then used +10 and -1 to buy ten Poké Balls. Verified 1000 left, ten Poké Balls and one Premier Ball. Tested paging on a staged eleven-item list and saw the insufficient funds message with a balance of one. No debit.
- Tests cover stale quantities, confirmation transitions, custom prices, paging and sale picker visibility. All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Cancelling evolution by touch on Recomp 0.4.35

- The companion previously showed a dimmed Bag during evolution. Added Cancel during the spin and reassembly phases for level evolutions. The game receives B and handles cancellation. A touch released after the animation window closes is ignored.
- In both games tapped Cancel after using Rare Candy. Confirmed Snivy (495) at level 17, one remaining candy and the Bag visible again. Checked English and German control labels. Used Thunder Stone on Pikachu in both games and verified Raichu (26), one stone consumed and no cancellation control during the sampled animation frames.
- In both games won a wild encounter with a level 16 Snivy one EXP below level 17. Advanced the stats and messages by touch. Cancelled in Black and let evolution finish in White. Verified level 17 with species 495 and 496 respectively, the Route 1 Explorer restored and no mod errors.
- Automated checks cover stale releases and item and trade exclusions. Trade was tested only with fixtures. All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Move replacement from the Gear Bag on Recomp 0.4.35

- Reproduced a dimmed TM pocket on the companion when selecting a move to replace in Black. Split the game's move picker so that the primary view shows move details and the companion shows the move slots and Forget button. Leave ordinary Summary navigation unchanged. Discard a release if the confirmation state or chosen slot changes during a touch.
- Used disposable Black and White profiles with four moves. In each game used TM17 by touch to replace Leer in slot 2 with Protect (182) and returned to the Bag with the TM still present. On fresh profiles used Rare Candy at level 15, accepted replacement and learned Leaf Tornado (536) in the same slot. Verified level 16 and one candy left out of two in each game.
- In both editions gave level 16 Snivy a Rare Candy. Advanced the evolution messages by touch and verified field mode, Servine (496), level 17, one remaining candy and zero mod errors. The animation itself ran automatically. This does not test cancelling evolution.
- In Black and White tried to replace Cut and saw the HM warning on the upper screen. Selected Leer, backed out of confirmation and exited the picker. Leer and TM17 remained. Also tested a free slot in Black and saw the Protect learned message without a replacement prompt. All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## In-battle level gains and move learning on Recomp 0.4.35

- In Black and White staged a disposable level 15 Snivy one EXP short of level 16 against a weakened Patrat. The original companion kept showing dimmed battle commands while the replacement question appeared above. Routed the two native answers to the lower display and retained the Gear party chooser for switch offers. Releasing a touch on a different answer, question or move must do nothing.
- Repeating the test without keyboard input exposed an earlier stop on stat page 16. Added Gear pages for gains and totals. Compared the six stats, Pokémon and level with the top display, including German controls. Tests use a benched recipient to distinguish the recipient from the lead and check Speed against the two Special stats.
- Completed the replacement in both games by touch. Leer in slot 2 became Leaf Tornado (536), leaving slots 1, 3 and 4 unchanged. Tested refusing and confirming Give Up in both games. In White tried forgetting Cut, saw the HM warning, backed out and replaced Wrap instead. With a free slot, both games learned Leaf Tornado with 10 PP and returned to the field.
- In both games tapped a Master Ball in the Gear Bag and continued the caught message by touch. The party gained Patrat (504) in slot 5 and Master Balls dropped from two to one.
- All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Forced switch on Recomp 0.4.35

- In both desktop editions used temporary parties, Snivy at 1 HP and a level 30 wild Patrat with Tackle. After Snivy fainted, tapped the fainted third slot and verified the Fainted warning and unchanged lead. Tapped Oshawott in slot two and checked the resumed command menu with Oshawott active. Advanced battle messages with the keyboard.

## Script menus and the Day Care counter on Recomp 0.4.35

- In both desktop editions on disposable profiles, the lower display dimmed at the end of the Day Care introduction while Leave Pokémon / Cancel appeared above. Reused the field choice screen for script lists. The game handles cursor movement, cancellation, confirmation and the actual transactions.
- Tapped the attendant through the counter at (6,7), chose Leave Pokémon, selected the second party slot and tapped Store. Confirmed the party shrank from three to two and Day Care held Oshawott (501). Talked again, selected Take back, selected the same level 20 Oshawott, paid 100 and confirmed a party of three, the correct species, an empty Day Care and 2900 left out of 3000. No keyboard input. Also tested cancelling in White. Verified male and female glyphs visually after translating the game's custom font slots.
- Tests cover paging without selection, changing the cursor or label during a touch and the native Cancel row. All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Field messages and Yes/No on Recomp 0.4.35

- Tapped the tree in the Route 16 Explorer. Before this change the companion stayed dim with no controls. Tested both answers on disposable Black and White profiles. Yes opened the move message and freed the tile, No left the tree intact. Held Continue for 190 frames across the end of printing in Black. Releasing it left the question unanswered. Checked English and German control labels with English ROM text.
- On a disposable Black profile tapped the Center nurse and used only companion touches to complete healing from 3 to 41 HP. In White tapped the Route 3 Day Care attendant and advanced both pages to the service list. That list uses a separate host interface.
- 465 cases passed on each of 0.4.22 and 0.4.35, including stale pages, cancelled touches and multibyte text.

## Strength, Cut and Waterfall on Recomp 0.4.35

- Both desktop editions, disposable parties with the moves and simulated touch. Activated Strength from the Field Kit on Route 13. Before the fix a tap on the invisible boulder sent the player in circles. Used its native 2 by 2 footprint to draw it and interact from the adjacent side even when tapping the opposite corner.
- Pushed north twice from (688,255) in both games. Verified the boulder moved to (688,253) and sank at (688,252). The native game marked the hole as filled but Gear initially still reported Path Blocked. After the routing correction tapped across to (688,250). Repeated on Route 16 in both games from (482,440) to (482,435). Verified the filled tile and the path change with Explorer open.
- In both editions tapped Cut from the Field Kit on Route 16 and walked onto (474,425). On Route 14 tapped Waterfall at (710,355), landed at (710,353) and continued surfing to (710,352). Used keyboard confirmation for native text in these runs. Separately verified that tapping the tree directly opened a confirmation on the top display with no lower buttons.
- 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Field Kit on Recomp 0.4.35

- Desktop, disposable parties with assigned moves and simulated touch. At Undella Bay the host offered Dive but Gear omitted it. After adding the card, descent worked and the underwater card was disabled. The host exposes surfacing through the party move event. With that event connected, tapped Dive down and back up through all four entrances. Black reached zones 241 and 243, White reached 242 and 244. Returned to 240 with Surf active. Verified exact return coordinates (816,290) and (801,308) on the last pair.
- Tested Flash on floor tiles in zone 325 (13,8) in Black and zone 352 (12,17) in White. The circle expanded, the native flash flag was set and the card became unavailable. Tapped Fly from the Route 1 Field Kit in both editions and checked that the region map opened in Fly mode.
- In Black used Milk Drink and in White used Softboiled. In each case the source dropped from 41 to 33 HP and Oshawott went from 3 to 11. The target picker initially showed level 0. Rechecked both renders at level 15. The adapter tests exercise party reorder, replacement and HP changes between selection and confirmation.
- The initial field tool changes passed 465 cases on each of 0.4.22 and 0.4.35. Rechecked the affected suites after the final healing picker changes.

## Super Rod on Recomp 0.4.35

- On Route 1 the companion previously stayed dim and ignored the bite. Cast from the Field Kit in both desktop games with disposable profiles and simulated touch. Forced encounters to check timing. Pressing on the bite hooked Basculin in Black and White. Holding the touch through the transition left the hooked message intact. Confirmed the battle command screen and the recent item entry. Checked English and German prompts.
- In Black let the bite expire and separately forced an empty catch. In White tapped early and separately hooked a fish while surfing. The three unsuccessful attempts returned to the field and the surfing catch reached battle commands.
- All 465 regression cases passed on each of 0.4.22 and 0.4.35.

## Rail maps on Recomp 0.4.35

- Desktop Black and White with disposable profiles. Before this change Skyarrow Bridge, Village Bridge and Castelia streets showed only collision colors. Compared the companion view to the game's projected tile positions at the gate, the curved approaches, the crossing and the central path. Tapped from (113,275) to (107,275) and back across the seam to (116,275). The lower road stays visible under the deck. Removed an overhead cloud sheet that hid the sidewalk by the pedestrian at (112,166).
- On both editions tapped the Skyarrow pedestrian from rail 19 to open dialogue. In White tapped the Village Bridge pedestrian at (61,29). In Black talked to the Castelia pedestrian at (60,75). Verified the approach stopped beside the person. The automated test moves the person to another rail and expects the interaction to cancel.
- Tapping Skyarrow's gate at (89,275) originally reported Path Blocked. Both editions entered zone 251 at (13,1). Tapping the Castelia Pokémon Center at (64,66) reached zone 41 at (7,18) in both editions.
- Victory Road, rail 19, starting at distance 2, lane 0. The TM12 pin at (64,35) originally offered Go Pick Up but reported Path Blocked. In both editions the player approached to distance 4, received one TM12, set flag 1123 and advanced from 0/6 to 1/6. A second request did nothing.
- Checked static views of Gear Station, the piers, Abyssal Ruins, Celestial Tower and Dragonspiral Tower. These checks do not cover every junction, puzzle or floor. Terrain uses the existing two-canvas redraw budget and the schematic fallback for oversized views. Android performance remains unmeasured.

## Regional flights and Route 4 on Recomp 0.4.35

- Black and White on desktop with temporary teams and visit flags. Route 1 to Accumula offered only Walking and Running even when Fly was available. With Fly selected in the new trip controls, both landed at (796,659). Exercised all 16 unlocked destinations per edition via Gear's journey entry point. All 32 reached the requested map including Black City and White Forest. No mod errors.
- Selected Route 1 from Striaton by touch. Both flew to Accumula. Black walked to (793,672) and White cycled there, including with German controls. Locked Accumula in White and reached it by cycling from Route 1 without a flight. From the upstairs bedroom in Black with the opening flags synchronized, Gear walked downstairs and out before flying to Striaton. With an NPC on the stairs it stopped.
- Tested the Castelia connection from Route 1 by touch. Black walked from the landing through the city and gate to Route 4 (430,598). White reached Skyarrow Bridge. Connections consider the closest unlocked point with a strictly shorter Town Map distance, then check its onward path before takeoff. This does not guarantee the shortest trip or find every possible connection.
- An unassigned scenery block west of Route 4 raised an unknown building error in both games. Verified the detailed road, sand and buildings at the gate after isolating the invalid block, including on entry in Black.
- Selected Flee with a lead carrying Tackle at 48/56 PP. In Black an ordinary encounter interrupted the trip and Gear escaped and arrived at Accumula. In White a staged shiny Patrat kept the battle menu open.

## Battle medicine and PP Ups on Recomp 0.4.35

- Desktop, disposable Black and White profiles. Staged a Route 1 Patrat encounter with a reserve Oshawott carrying Tackle at 48 PP with three PP Ups, Blizzard at 1 and Thunderbolt at 15. Gear originally showed 48/35 and accepted full moves. Both editions now show 48/56, +8, +4 and No Effect. Confirmed German AP labels. Tapping Thunderbolt spent nothing. Tapping Tackle consumed one Ether, reached 56 and left Blizzard at 1.
- In Black, Elixir previewed +12 PP and spent one item to restore eight to Tackle and four to Blizzard. In White, a full Snivy refused Potion. Oshawott gained exactly 13 HP from one Potion. Revive restored 47 of 95 HP to Dewott and removed one item.
- Repeated with Snivy leading at 48/56. The vanilla BattleAPI rejected the snapshot at line 84 and Gear stayed on Explorer. Tested the compatibility path on both editions with touch. Fight displayed the correct maximum, Tackle spent one PP, Ether restored eight in a separate encounter and the next round opened normally. The base move definition remained at 35. No mod errors.
- Automated checks cover stale PP Ups, invalid PP above the boosted ceiling, refusal of ineffective targets and restoration of the original move lookup after a submission error.

## Ball restrictions and battle panels on Recomp 0.4.35

- Staged a dark grass pair on Route 1 with a Watchog and shiny Lillipup. Before the fix Black showed 17.8% and 100% in the Bag although the native API rejected the Poké Ball tap. In Black (English) and White (German), tapped Poké Ball and Master Ball while both opponents were active. The Bag explained the restriction, showed no odds and kept all five Poké Balls and the Master Ball. After knocking out Watchog, Gear showed only Lillipup with its star. Threw the Master Ball by touch. Party slot three contained shiny Lillipup, all five Poké Balls remained and the Master Ball count fell to zero.
- Black, six party members and 24 filled boxes on a disposable profile. The Bag showed No Space. Freed one slot and staged a hidden opponent. Out of Sight replaced the previous reason. Held a touch while the opponent reappeared. The odds returned without throwing a ball. A new tap spent exactly one.
- The Bag slide in Black restarted when the first item cursor arrived in the next snapshot. Verified a single transition per open after the fix on Black and White. Six sampled frames per game matched the original and destination canvases at the expected moving seam with no extra copy. Checked opening and closing the party panel in Black. Desktop only.

## Wild pairs and Surf encounters on Recomp 0.4.35

- On Route 1 in White, staged a paired dark grass encounter at (760,726) by forcing the pair roll and making the second Watchog shiny. The initial counter increased by one with no shiny logged. After the fix Gear recorded both Watchog, finished the target at two and marked the second one in the battle strip and on its left-hand target card.
- In Black staged Watchog and a shiny Lillipup. The hunt recorded one matching encounter, one other and one find. Checked both the standard strip and German Enemy Info. The star was on Lillipup alone. No mod errors.
- With Flee selected in Explorer on both editions, tapped from (783,709) to (777,709) with Surf available. Forced an ordinary Basculin encounter on the water at (778,709). Gear escaped and resumed to the tapped tile. Staged a shiny Basculin on the return at (779,709). The battle remained at commands without a flee attempt. These were desktop tests with disposable profiles and controlled encounter rolls.

## Target matchups on Recomp 0.4.35

- White desktop, triple against Elmer. Previously the Ice Beam card showed 1× against the lead and the target grid had no multipliers. With Oshawott in the middle, both Gear touch and keyboard confirm now showed Watchog 1×, Swoobat 2×, Liepard 1×, Snivy 2× and Tepig ½×. Back returned to commands. Reopened Fight and chose Earthquake. The same five slots showed 1×, 0×, 1×, ½× and 2×. Leer showed no multipliers.
- Black desktop against Jim & Cas. Thunderbolt showed 1× on both Scraggy and 2× on allied Oshawott. Earthquake highlighted all three targets at 1×. Repeated Thunderbolt with German text and type hints disabled and confirmed all three badges disappeared. No mod errors.
- These are effectiveness values, not damage estimates. Gear uses the accepted move or a confirmed keyboard or pad cursor. Without a known move for the current target list, it leaves target hints blank.

## Enemy Info and command order on Recomp 0.4.35

- In the German Enemy Info view against Elmer, only Liepard was reachable. Checked all three cards in Black (rotation) and White (triple) on desktop. For Liepard, Swoobat and Watchog, opened weaknesses and the Pokédex entry, then returned to the list. Swoobat shows two weaknesses and a +3 indicator on its card and all five on the detail page. Both Scraggy slots in the White double battle against Jim & Cas remained independently selectable.
- The fourth command said Run while the host was waiting for a later ally. Verified Back from Oshawott to Snivy in Black against Jim & Cas. In White, queued Shift and an Ice Beam target against Elmer, then stepped back from Tepig to Oshawott to Snivy. The original PP counts remained unchanged and Run returned for Snivy. No mod errors.

## Full Gear formations on Recomp 0.4.35

- In German Full Gear, triple and rotation battles showed only the active Pokémon and a single foe. The team strip also showed only one foe ball. The full view now has three opposing and three allied positions. The strip uses only occupied and fainted states from the trainer roster.
- Checked the opening command, move selection and settled view after a formation action against Elmer in both desktop games. In White, selecting Shift handed control to Oshawott while the switch was still queued. In Black, rotating left moved Tepig to the center of the preview and displayed Psychic. Both showed all six cards, correct active highlight and three foe balls in the command view. No mod errors.

## Triple Shift and rotation on Recomp 0.4.35

- Desktop single-screen host plus Gear companion. Used separate temporary teams of Snivy, Oshawott and Tepig and selected the appropriate Elmer variant at (119,259) using the alternate actor's visibility flag. The first test setup exceeded Ice Beam and Psychic's PP limits and was discarded.
- In Black, rotated left from Snivy to Tepig, confirmed the disabled direction ignored another tap, reversed the turn and rotated right to Oshawott. The first card changed from Thunderbolt to Psychic, back to Thunderbolt and then Ice Beam. Attacked and checked the next round. Oshawott stayed in front and only Ice Beam lost one PP.
- In White, selected Shift for Snivy. The middle Pokémon had no Shift action, and a tap in the same position did nothing. Completed the other two commands and checked the next turn. Snivy had moved from lane 1 to 2 with unchanged PP, Oshawott was in lane 1 and Tepig in lane 3.
- Rechecked the German Full Gear header in both games. Verschieben queued the next command in White and a left rotation selected Tepig's moves in Black. No mod errors.

## Battle targeting on Recomp 0.4.35

- Reproduced the native target panel covering the upper battle against Jim & Cas on Route 9. Gear below was dimmed. Added a formation grid for the targets offered by BattleAPI. It preserves empty lanes and mirrors opposing lanes to match the battlefield.
- Desktop, single-screen host plus Gear companion. Won in both editions with simulated Gear taps for Fight, Thunderbolt and each target. Black picked IDs 3 then 1, White picked 1 then 3. Both foes were named Scraggy. In White a swipe across both cards stayed on the target screen. Back returned to commands, matching Game5's cancel action. Reopened Fight and finished the battle.
- Rechecked Surf in Black. All eligible targets, including the partner, were highlighted together. With one foe gone, the remaining cards retained their positions. Confirmed from the right-hand foe and finished with trainer 157 defeated.
- Staged a three-member team in White and hid the alternate rotation trainer at the same tile in zone 337. Tapped Elmer (606). The two outer attackers could each reach two foes, the middle attacker all three. No additional target was offered in the blank corners. Picked IDs 5, 3 and 1, won and returned to Explorer at 1/9 with no mod errors. Shift and rotation controls are separate.

## Paired trainers on Recomp 0.4.35

- In Black on Route 9, Jim & Cas occupied two tiles and appeared twice in the list. Explorer reported 0/6 while Stamps counted five battles. Grouped the list and total by the shared trainer flag, keeping both live actors.
- Won against Jim & Cas in Black and White. Both alerts cleared with a single victory flag (157), leaving the total at 1/5. Used Gear for Fight and the moves, then keyboard confirmation for the native target picker. Target selection still appeared above the Gear screen during this test.

## Trainer progress after battle on Recomp 0.4.35

- In White, tapped the Route 3 playground trainer at (732,557), won and closed the dialogue. Trainer 15 was defeated in the game but the stationary Explorer still showed the red alert and 0/10 after 95 frames. The battle-end notification can arrive before the trainer script sets its flag.
- Refresh the cached area on return to field control. In Black and White, tapped Fight and Thunderbolt, finished the dialogue and left the player stationary. Both maps settled at 1/10 with the alert removed for trainer 15 and retained for the adjacent trainer.
- Replayed the Route 34 night patrol on HeartGold and SoulSilver. Both went from 2/6 to 3/6 and resumed the trip to (371,390), collecting one TM63. No mod errors in any of the four desktop runs.

## Dowsing Machine on Recomp 0.4.35

- With the Dowsing Machine and Enhanced discovery in White at (754,750) on Route 1, the native finder pointed southeast. Gear used the older games' short range and found nothing when tapping the player.
- Compared all 768 entries of each edition's direction table with Gear's in-range check. Both matched, including the inactive rightmost column and the extra southern row. The Explorer sweep stays anchored where it started.
- On both desktop versions, tapping the player revealed the Big Mushroom six tiles east and six south. Tapped the adjacent tile (759,756), turned right and used the normal interaction. Got one mushroom, 1/3 items and zero remaining signals in both Gear and the game. This tests the current map only.
- Rechecked HeartGold and SoulSilver on Route 34 at (367,417). Both native finders and Gear reported the Super Potion 14 tiles east. Tapping the player revealed it with no mod errors.

## Explorer ground items on Recomp 0.4.35

- On Route 3 in Black and White the Max Ether card originally offered no pickup. Tapped its Map button at (688,582) and verified a six-step preview without movement. Go Pick Up stopped at (682,582) facing left and ran the host pickup script. The bag went from zero to one Max Ether and Explorer advanced from 0/8 to 1/8.
- Started adjacent in Black, then tapped the grey marker again. The card showed the completed state without another pickup action. In a separate White test, setting the pickup flag mid-walk stopped the player at (686,582) without an interaction or bag change.
- Covers visible, local item balls reachable via the host's walking route. Hidden signals, remote pickups and routes requiring a field move are outside this check.

## Talking to people on the Explorer, Recomp 0.4.35

- On the Route 3 Day Care map the host overview returned only three door tiles. A tap at (6,7) left the player at (6,12) with Path Blocked. Added live actors to the walking map and used the native tap route with a checked final facing direction.
- Both Black and White desktop profiles reached the Day-Care Lady at (6,9) facing up and showed her introduction. In Black tapped the other visitor, stopped at (6,10) facing right and saw his dialogue. Tapped a Route 3 trainer from the playground and saw the trainer's introduction. In White tapped the outdoor Day-Care Man, the Accumula nurse and the sideways shop counter. Confirmed the corresponding dialogue at (748,557), (7,12) and (9,16). No mod errors.
- Staged a swap of the two Day Care actors in temporary profiles. In White the swap happened while holding the tap and the player stayed at (6,12). In Black it happened while walking. Initially this triggered the replacement's dialogue. After enabling target checks on each input step, the approach stopped at (6,11). Neither test opened a conversation. These checks cover dialogue entry, not every follow-up script or rail-mounted actors.
- Rechecked the same shared marker code in HeartGold and SoulSilver on desktop. Direct Explorer taps on script 9501 reached the lady's dialogue at (3,7) in both games.

## Explorer water flags on Recomp 0.4.35

- Reproduced a blocked tap at (695,748) when leaving a Route 17 current for regular water, and an inaccessible pond on Route 3. The overview labels currents as floor and ponds as solid. Corrected the live grid using the field water bit for ponds, dive spots and currents. Skipped the extra pass when refreshing markers or the coordinate origin alone.
- In both desktop editions, tapped from (709,748) to (697,748) and then to (694,748) without another Surf prompt or interruption. On Route 3 tapped from (690,582) to (697,582) and back. Final Surf flags and positions matched, with zero mod errors.
- Checked the correction on 426 readable map overviews per edition using the host surface data and disposable profiles. It updated 1,630 tiles on 15 maps in Black and 1,706 on 16 in White. All unrelated grid entries stayed unchanged. Desktop mean for the correction alone was about 0.49 ms per overview. This excludes host map construction and rendering. Physical touch and timing on Thor remain untested.

## Regional Surf on Recomp 0.4.35

- Reproduced Path Blocked from Route 1 (783,709) to Route 17 in Black despite a Surf user. After the fix, used simulated regional map touches on a temporary profile with a high-level lead, Repel and Oshawott. The trip crossed water, paused for the trainer at (760,723), then resumed after simulated button input won the battle and dismissed dialogue. Arrived on Route 17 (734,748).
- White without Surf remained at the starting tile and reported Need Surf. With the Route 1 trainers marked defeated, arrived at the same Route 17 tile. The return trip went through zone 318 to Route 1 (743,748). A separate trip from water (779,709) reached Accumula Town (789,671). Zero mod errors.
- Black reached Route 18 from Route 1 through Route 17 with Route 1 trainer flags staged, and White reached it from Route 17 with its local trainer flags staged. Both arrived at (671,759) on the water. In Black confirmed both Gear and the host reported zone 387 after settling and Surf remained active. In White also tapped local Explorer from dry (728,748) to water (720,748), sand (718,748) and back to water (715,748). Flat land clears Surf on the ordinary step. The water check at a zone boundary must use the destination map.
- Adapter tests cover both shore transitions and the priority of a longer accessible land path over a shortcut that requires a missing move. Hardware and diving remain unverified.

## Explorer Surf on Route 1, Recomp 0.4.35

- Desktop with temporary profiles and simulated companion touches. Black started at (783,709). Tapping (777,709) without Surf left the player still and showed Need Surf. Added an Oshawott with Surf and repeated the tap. The native cut-in played, the player reached (777,709) with Surf active and the return tap reached (783,709) on foot. A separate directional input cancelled the approach before entry.
- White started at (781,709) facing away from the water. A tap turned the player, crossed the shore to (779,709) and the next tap returned to dry land. In a separate run with Repel active, dragged the map from (783,709) and tapped the far bank at (756,721). Observed both shore transitions and the final dry tile with zero mod errors.
- Covers local Explorer paths. Regional travel uses a separate planner. No hardware run, underwater navigation or Waterfall check here.

## Day Care on Recomp 0.4.35

- Staged two Snivy in temporary Black and White desktop profiles. Gear showed Route 3, fees of 400 and 200, three steps to the next check and four moves. Compared species and move order against native egg creation for both parent orders, Light Ball Pikachu and Snorlax with and without Full Incense. Checked the two possible names for Volbeat with Ditto and disabled preview with discovery off.
- Compared party and Day Care estimates at step 256 of a hatch cycle. Three remaining cycles gave 515 steps, then 258 with Flame Body and 257 after one step. Tapped Eggs and checked the active boost and 257 steps on the companion.
- Observed one Route 3 notice when the waiting flag was set. Used the host handover command with different parent languages. Removed the parents, swapped party slots and simulated the hatch through the native hatch function and event. One hatch counted for six rolls and no duplicate notice. These checks skip the NPC dialogue and hatch animation.

## Party items and Bag on Recomp 0.4.35

- Disposable desktop profiles. Black used the single-screen game setting, White the dual layout. In Black opened Party, Snivy, Item, Give and confirmed a Potion on the companion. Inventory decreased from three to two. Sliding off Take and back caused no change. Tapping Take returned the Potion and exiting the party returned to the field.
- In both editions gave a Potion to a Snivy holding an Antidote through Gear's Bag. Declining kept the Antidote and all three Potions. Accepting returned one Antidote and removed one Potion. White registered the Bicycle in slot one (native Ready ID zero) and unregistered it again.
- White, staged written letter. Touch and controller attempts to replace the letter with a Potion were rejected. Read and closed the letter from the party. Its original record and word survived. No mailbox transfer or complete composition test.
- White cancelled disposal of two Potions with three remaining. In both editions confirmed disposal of two, leaving one. The native confirmation uses a separate Bag cursor. All item changes were in temporary profiles.
- Black, used a Potion with a held Antidote. HP went from 18 to 38. Fixed a stale count during the result text and verified that both Last Used and the Medicine pocket showed two before dismissing the message. White, checked a battle switch to Oshawott after the field menu changes.
- No Android installation in this pass. In the single-screen layout the primary display shows the item description while Gear owns the picker. A tap at the hidden Confirm position on the primary display did nothing. Confirm on Gear gave the item.

## Search, evolution and machine moves on Recomp 0.4.35

- Ran both US/EU games with separate desktop test profiles. The search button was absent before the Dex upgrade. Staged the upgrade while the index was open. Tapped Type, Normal, Back and Start. The regional result included caught Patrat and excluded seen-only Watchog. Scrolled the type list to Dark by dragging off the track. Reset then Cancel preserved the previous filter. Back restored 156 entries. An initial A search returned the empty results screen for the staged profile.
- Staged all 649 species seen and alternating caught flags. Compared Gear's ordered results with the native search for 180 filter settings per edition, across both indexes. Both use the host filter implementation. This checks integration and order, not cartridge accuracy of the host's filter rules.
- Read 321 evolution branches per edition across all 649 base species and compared the target on each Gear page with the cartridge record. Tapped Snivy's evolution card and inspected Karrablast's partner requirement. Nine host target checks covered level, Everstone, trade pairs, Thunderstone and Eevee with staged rock contexts. No live trade, location trigger, Shedinja creation or evolution animation was exercised.
- Checked compatibility for 101 machines per species against the personal record bits. Both editions showed 20,525 compatible pairs each. Opened Snivy's moves by touch and paged through level moves to the machine rows.
- HeartGold and SoulSilver US desktop regression. Opened Gear search, applied default criteria and saw Cyndaquil. Dragged the upper height control across the other track. Only the maximum changed, from 152 to 122. No Android run in this pass.

## Regional Dex and wild encounters on Recomp 0.4.35

- Desktop companion, disposable Black and White profiles. Checked 112 static encounter zones per edition across four seasons against the raw encounter archive. Each edition had 1,230 active tables and 11,512 slots with zero mismatches. These are table comparisons, not individual battles.
- In White, staged White Forest residents 1, 3 and 7. The three pools had total weights 60, 60 and 50. Changing resident 1 to 2 invalidated the Dex while repeated reads of the same population left it intact.
- In both editions the regional index ran from Victini #000 through Genesect #155. Staged one caught Snivy and the postgame unlock with the index open. Confirmed the display refreshed to 1/649 and tapped back to 1/156 and forward to 1/649. Compared the two Snivy text banks with the [edition entries](https://pokemondb.net/pokedex/snivy).
- Opened Patrat #010 by touch on page two and tapped Habitat. Both editions showed Route 1, 50%, levels 2–4. Adding the first badge and Super Rod to the temporary profile cleared the corresponding restrictions. Surf remained unavailable with no Surf user.
- No Thor run in this pass. The tests do not cover catching each species, native Dex searches or a live White Forest population transfer.

## Travel encounters on Recomp 0.4.35

- Black and White on desktop with disposable Route 1 profiles. Increased the first encounter rate to 100% in the test driver. Selected Flee by simulated touch. In both games the menu appeared, Gear escaped without a battle tap and the trip continued to Accumula. White also arrived with Both and no Repel items. A separate local Explorer tap in White resumed after a wild battle and reached (791,703).
- With automatic escape enabled, the battle menu stayed open for an uncaught species with Stop If Uncaught, a staged shiny and an active Patrat hunt. Adapter tests also check roaming and legendary exclusions. These cases are separate tests, not a full survey of event battles.
- Black, Explorer. Started at (791,707) with two Repels. A tap to (791,704) used one at (791,706), before the first grass tile, and finished with 98 steps left. White, region map. Repel activated before entering grass and the trip reached Accumula. Staged an expiring Repel in both editions. Read Along in Black and Fast in White advanced the expiration notice and allowed replenishment and arrival.
- The initial desktop checks covered Route 1 grass. The later Surf and dark grass checks are above. Rippling water, scripted battles and hardware were outside this travel test.

## Cycling on Recomp 0.4.35

- In Black and White on desktop, opened both travel controls before and after adding item 450 to the temporary player inventory. The same session went from two modes to three in Explorer and the region map. Fixed a touch issue where only Walking and Running accepted taps in the departure panel.
- Tapped Use Bike, then Start. Both games reached Accumula (789,671) with the native cycling state active. Choosing Walking for the return dismounted and reached Nuvema (789,736) on foot. Both legs used active Repel and reported zero mod errors.
- In both games tapped the location icon, Mode, Use Bike and the Route 1 map. Rode from (788,732) to (788,729). In White, setting the same preference indoors left the character on foot while a tap moved from (5,6) to (8,3). Water, special bike tiles and hardware input remain untested.

## Detailed Explorer map on Recomp 0.4.35

- Black US/EU on desktop. Checked a Route 1 tap from (788,732) to (788,729) and an upstairs bedroom tap from (5,6) to (8,3). Inspected path, trees, house, furniture and player alignment on the companion screen.
- White US/EU on desktop. Ran north from Route 1 to Accumula (789,671), then south through Route 1 to Nuvema (789,736) with Repel active. Both trips reached Arrived with zero mod errors. Checked grass, flowers, trees, water, stairs and roofs in screenshots during travel and after arrival.
- Black, direct renderer exercise. Repeated the same four viewport offsets three times. After each cycle the host retained three scene blocks and LÖVE reported 18,058,212 bytes of texture memory after collection. This measures the whole desktop process's textures and does not establish Thor performance.
- Two 256×256 tiles can be rendered per redraw. More than twelve visible blocks, rail maps and unavailable graphics features retain the flat map. The adapter test covers delayed scene availability, tile reuse, season changes and recovery from a graphics error.

## Battle commands on Recomp 0.4.35

- With the host set to one screen and Gear on the desktop companion, started a wild level 4 Patrat encounter through Story.wild on each temporary Route 1 profile. Before the fix, selecting Fight duplicated the moves and the empty Bag replaced the battlefield while the companion stayed dim. Gear now keeps the field visible and draws the host's lower panel for the native battle Bag and party menus.
- On both games, opened the empty Bag and backed out by touch. Opened the Gear party and returned. Selected Fight and Leer. PP changed from 30 to 29. With five Poké Balls in the test Bag, tapping one in Gear reduced the count to four. With two usable party members, tapping Oshawott changed the active battler from 495 to 501.
- Sent Right and A as game actions to open the native party panel. Tapped its lower back button and repeated for the native Bag. Both returned to commands. Regression fixtures check drag cancellation, a changed page, a disconnected panel and the mapping of lower screen coordinates. HeartGold 0.4.22 and 0.4.35 still accepted Fight, party, Bag and Back in the C-Gear Dark test.
- No physical Unova hardware input, double battles, move learning or forced switch verified here. These checks cover one host screen with the Gear companion. The native two-screen setting can still show its own lower surface.

## Region travel on Recomp 0.4.35

- In both US/EU games, used simulated touch on the Unova map to select Accumula Town, Plan Trip, Running and Start. Started on Route 1 at (788,732). Arrived at (789,671), then selected Nuvema Town and returned via Route 1 to (789,736). The path overlay uses the current zone's origin. In White, selected Run on the companion during wild battles. The trip resumed and reached both destinations.
- With Walking selected in White, pressed Left during the trip to Accumula. It cancelled on Route 1. A new trip reached Nuvema at (788,736).
- In both games the Accumula guard stopped a trip to Striaton City. Before the fix the same dialogue reopened after every push back. Advanced the dialogue with A. Gear now stops with Path Blocked at (771,650) and leaves the story gate intact.
- This planner uses the host's canStep and a bounded search of 24,000 cells. Choices are Walking or Running, with manual encounters and dialogue. Long routes, field moves, cycling, individual map cells and native panel handoffs need further work. These are desktop checks on disposable profiles.

## Recomp 0.4.35 with Gear 411f28b

Desktop LÖVE, original launcher from the Android package, separate local caches for Black and White US/EU. The driver created a temporary Route 1 profile for each version with a level 15 Snivy. Both passed the host's Profile.valid check. No player saves imported.

| Check | Black | White |
| --- | --- | --- |
| Host version reported | black | white |
| Starting map in Gear | ZONE_317 | ZONE_317 |
| Touch on the Route 1 Explorer after opening | (788,732) to (788,729) | (788,732) to (788,729) |
| Open region map after walking | MAP, zero mod errors | MAP, zero mod errors |

Route 1 uses the flat terrain fallback. The DS detailed terrain renderer requires Game4 scene data. The region map opens, but journeyDestination requires DS generation 4. These results do not cover battles, NPC interaction, field moves, travel between areas, story progression, physical touch hardware or multiplayer.
