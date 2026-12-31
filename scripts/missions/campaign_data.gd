class_name CampaignData
extends RefCounted

## Complete original 5-chapter story campaign for Web of Destiny (15 playable missions)
## plus side activities (time trials, city emergencies, hidden areas, collectibles).

static func get_chapter_title(chapter: int) -> String:
	match chapter:
		1: return "CHAPTER 1 — FIRST FLIGHT"
		2: return "CHAPTER 2 — HIDDEN THREATS"
		3: return "CHAPTER 3 — THE ENEMY WITHIN"
		4: return "CHAPTER 4 — CITY IN DANGER"
		5: return "CHAPTER 5 — WEB OF DESTINY"
		_: return "POST-GAME — HELIOS GUARDIAN"

static func get_mission_order() -> Array[String]:
	return [
		"ch1_m1", "ch1_m2", "ch1_m3",
		"ch2_m1", "ch2_m2", "ch2_m3",
		"ch3_m1", "ch3_m2", "ch3_m3",
		"ch4_m1", "ch4_m2", "ch4_m3",
		"ch5_m1", "ch5_m2", "ch5_m3",
	]

static func get_missions() -> Dictionary:
	return {
		"ch1_m1": {
			"id": "ch1_m1",
			"chapter": 1,
			"title": "Rooftop Awakening",
			"summary": "Meet Maya on comms, calibrate your Aegis suit movement, and reach the Downtown overlook.",
			"checkpoint": Vector3(0.0, 26.6, 2.0),
			"unlocks_web": false,
			"weather": "clear",
			"time": 16.5,
			"intro_dialogue": [
				{"speaker": "Maya Lin", "text": "Kael, audio check! The experimental tether harness is locked to your suit telemetry."},
				{"speaker": "Vesper", "text": "Loud and clear. Let's test my footing on this rooftop before I try flying off it."},
				{"speaker": "Maya Lin", "text": "Head to the glowing launch beacon on the north edge to activate your web-shooters."},
			],
			"objectives": [
				{"type": "reach", "text": "Reach the rooftop launch beacon", "pos": Vector3(-7.0, 27.0, -6.0), "radius": 4.8},
			],
			"outro_dialogue": [
				{"speaker": "Maya Lin", "text": "Suit calibration green! Bringing your dual web-shooters online right now."},
				{"speaker": "Vesper", "text": "Helios Bay looks a lot smaller from up here... let's see what these lines can hold."},
			],
			"rewards": {"upgrade_points": 1, "suit": ""},
		},
		"ch1_m2": {
			"id": "ch1_m2",
			"chapter": 1,
			"title": "First Tether",
			"summary": "Swing between the Downtown glass towers using physics-based web tethers and reach the Harborview rim.",
			"checkpoint": Vector3(0.0, 26.6, -2.0),
			"unlocks_web": true,
			"weather": "clear",
			"time": 17.2,
			"intro_dialogue": [
				{"speaker": "Maya Lin", "text": "Hold SWING while airborne near buildings to lock a high-tension tether. Release to launch forward."},
				{"speaker": "Vesper", "text": "Pendulum math in real time. No pressure."},
			],
			"objectives": [
				{"type": "reach", "text": "Swing to the West Avenue checkpoint", "pos": Vector3(-26.0, 49.0, -24.0), "radius": 11.0},
				{"type": "reach", "text": "Chain a swing to East Tower", "pos": Vector3(26.0, 57.0, -24.0), "radius": 12.0},
				{"type": "reach", "text": "Touch down near Harborview Boulevard", "pos": Vector3(56.0, 47.0, -24.0), "radius": 12.0},
			],
			"outro_dialogue": [
				{"speaker": "Vesper", "text": "Whoa! That catch-and-release momentum feels unreal!"},
				{"speaker": "Capt. Hale", "text": "All units — we have armed drones cornering civilians in Harborview!"},
			],
			"rewards": {"upgrade_points": 1, "suit": ""},
		},
		"ch1_m3": {
			"id": "ch1_m3",
			"chapter": 1,
			"title": "Harborview Emergency",
			"summary": "Stop the hostile squad threatening civilians and uncover the first Chrysalis signal chip.",
			"checkpoint": Vector3(86.0, 2.0, -60.0),
			"unlocks_web": true,
			"weather": "fog",
			"time": 18.8,
			"intro_dialogue": [
				{"speaker": "Capt. Hale", "text": "Wait — who is that swinging over 4th Street? Whoever you are, clear that corner!"},
				{"speaker": "Vesper", "text": "Just a neighbor who takes stairs personally. On my way!"},
			],
			"objectives": [
				{"type": "reach", "text": "Swing to Harborview ambush zone", "pos": Vector3(72.0, 1.5, -52.0), "radius": 10.0},
				{"type": "defeat", "text": "Defeat the hostile squad", "pos": Vector3(72.0, 1.0, -52.0), "enemies": ["basic", "basic", "fast"]},
			],
			"outro_dialogue": [
				{"speaker": "Maya Lin", "text": "Kael, I pulled a weird encrypted frequency from their gear — codename: Project Chrysalis."},
				{"speaker": "Vesper", "text": "Wait... wasn't that Dr. Vance's old bio-kinetic project?"},
			],
			"rewards": {"upgrade_points": 2, "suit": "solar_flare"},
		},

		"ch2_m1": {
			"id": "ch2_m1",
			"chapter": 2,
			"title": "Signal Trace",
			"summary": "Follow anomalous energy pings across Helios Bay rooftops to locate the hidden relay.",
			"checkpoint": Vector3(26.0, 42.5, 28.0),
			"unlocks_web": true,
			"weather": "clear",
			"time": 20.5,
			"intro_dialogue": [
				{"speaker": "Maya Lin", "text": "I'm triangulating three pulsed beacons bouncing off Downtown glass. Tag them all to decrypt the source."},
				{"speaker": "Vesper", "text": "Night shift in Helios Bay. Let's run the grid."},
			],
			"objectives": [
				{"type": "reach", "text": "Scan Beacon Alpha (South Downtown)", "pos": Vector3(-26.0, 39.0, 28.0), "radius": 10.0},
				{"type": "reach", "text": "Scan Beacon Beta (Foundry Gantry)", "pos": Vector3(-122.0, 41.5, -64.0), "radius": 10.0},
				{"type": "reach", "text": "Locate the underground Metro entrance", "pos": Vector3(-8.0, -1.0, -24.0), "radius": 8.0},
			],
			"outro_dialogue": [
				{"speaker": "Maya Lin", "text": "The signal drops right below street level... straight into the old Foundry tunnel!"},
			],
			"rewards": {"upgrade_points": 1, "suit": ""},
		},
		"ch2_m2": {
			"id": "ch2_m2",
			"chapter": 2,
			"title": "Foundry Underground",
			"summary": "Crawl through the underground passages and secure the hidden Chrysalis laboratory.",
			"checkpoint": Vector3(-22.0, -7.2, -38.0),
			"unlocks_web": true,
			"weather": "fog",
			"time": 22.0,
			"intro_dialogue": [
				{"speaker": "Vesper", "text": "Good thing my suit grips concrete — I'm moving under the radar."},
				{"speaker": "Maya Lin", "text": "Follow the tunnel west. Watch for lab security guards near the violet core."},
			],
			"objectives": [
				{"type": "reach", "text": "Infiltrate the Hidden Chrysalis Lab", "pos": Vector3(-118.0, -7.0, -52.0), "radius": 11.0},
				{"type": "defeat", "text": "Disable the lab security team", "pos": Vector3(-118.0, -7.5, -52.0), "enemies": ["basic", "defensive", "fast"]},
			],
			"outro_dialogue": [
				{"speaker": "Vesper", "text": "Wait... those schematics have Dr. Vance's signature everywhere."},
				{"speaker": "Strider-09", "text": "You're trespassing in the future, little spider. Meet me outside under the cranes."},
			],
			"rewards": {"upgrade_points": 2, "suit": ""},
		},
		"ch2_m3": {
			"id": "ch2_m3",
			"chapter": 2,
			"title": "Strider's Gambit",
			"summary": "Confront Strider-09 in Foundry Industrial and survive the high-speed mech courier.",
			"checkpoint": Vector3(-108.0, 2.0, -34.0),
			"unlocks_web": true,
			"weather": "rain",
			"time": 23.0,
			"intro_dialogue": [
				{"speaker": "Strider-09", "text": "Kinetic harness versus experimental thrusters. Let's see whose city this really is."},
				{"speaker": "Vesper", "text": "Your thrusters are loud, slow, and voiding every city noise ordinance!"},
			],
			"objectives": [
				{"type": "boss", "text": "Defeat Strider-09", "boss_id": "strider_09", "pos": Vector3(-108.0, 1.0, -18.0)},
			],
			"outro_dialogue": [
				{"speaker": "Strider-09", "text": "You beat one courier... Vance already has Bastion locking down the Spire."},
				{"speaker": "Maya Lin", "text": "Got his drive! Unlocking the Bio-Emerald armor blueprint for you."},
			],
			"rewards": {"upgrade_points": 2, "suit": "bio_emerald"},
		},

		"ch3_m1": {
			"id": "ch3_m1",
			"chapter": 3,
			"title": "Silent Watch",
			"summary": "Quietly reach the elevated rooftops and neutralize three surveillance relays before lockdown.",
			"checkpoint": Vector3(0.0, 26.6, 2.0),
			"unlocks_web": true,
			"weather": "fog",
			"time": 1.2,
			"intro_dialogue": [
				{"speaker": "Maya Lin", "text": "Bastion's scouts blanketed Downtown in motion trackers. Stay high on walls and rooftops!"},
				{"speaker": "Vesper", "text": "Quiet, fast, invisible. Mostly quiet."},
			],
			"objectives": [
				{"type": "reach", "text": "Neutralize North-West relay", "pos": Vector3(-56.0, 51.0, -76.0), "radius": 11.0},
				{"type": "reach", "text": "Neutralize North-East relay", "pos": Vector3(56.0, 55.0, -76.0), "radius": 11.0},
				{"type": "reach", "text": "Neutralize Hideout Rooftop relay", "pos": Vector3(114.0, 30.0, -74.0), "radius": 11.0},
			],
			"outro_dialogue": [
				{"speaker": "Capt. Hale", "text": "Vesper, we just got word — the city defense lead signed off on Chrysalis!"},
			],
			"rewards": {"upgrade_points": 2, "suit": ""},
		},
		"ch3_m2": {
			"id": "ch3_m2",
			"chapter": 3,
			"title": "The Double Cross",
			"summary": "Intercept the armored convoy escaping across Downtown and hold off its elite escort.",
			"checkpoint": Vector3(48.0, 2.0, -44.0),
			"unlocks_web": true,
			"weather": "rain",
			"time": 2.4,
			"intro_dialogue": [
				{"speaker": "Vesper", "text": "Dr. Vance wasn't just funding Chrysalis — he used Hale's emergency grid to hide it."},
				{"speaker": "Maya Lin", "text": "They're fleeing south toward Verdant Park! Cut them off!"},
			],
			"objectives": [
				{"type": "reach", "text": "Intercept convoy checkpoint", "pos": Vector3(0.0, 2.0, 56.0), "radius": 11.0},
				{"type": "defeat", "text": "Defeat Bastion's elite escort", "pos": Vector3(0.0, 1.0, 56.0), "enemies": ["defensive", "heavy", "fast", "advanced"]},
			],
			"outro_dialogue": [
				{"speaker": "Bastion", "text": "Enough chasing shadows. Stand and face me on the avenue."},
			],
			"rewards": {"upgrade_points": 2, "suit": ""},
		},
		"ch3_m3": {
			"id": "ch3_m3",
			"chapter": 3,
			"title": "Iron Wall",
			"summary": "Break through Bastion's armored shield and shockwave slams to recover the master cipher.",
			"checkpoint": Vector3(-12.0, 2.0, 42.0),
			"unlocks_web": true,
			"weather": "rain",
			"time": 3.5,
			"intro_dialogue": [
				{"speaker": "Bastion", "text": "Web lines won't pierce siege armor, kid. Brace yourself!"},
				{"speaker": "Vesper", "text": "Good thing I like to snare first and dodge second."},
			],
			"objectives": [
				{"type": "boss", "text": "Defeat Bastion", "boss_id": "bastion", "pos": Vector3(0.0, 1.0, 24.0)},
			],
			"outro_dialogue": [
				{"speaker": "Maya Lin", "text": "Cipher decrypted! Vance is overloading the Helios Spire relay at dawn!"},
			],
			"rewards": {"upgrade_points": 3, "suit": "arctic_veil"},
		},

		"ch4_m1": {
			"id": "ch4_m1",
			"chapter": 4,
			"title": "Blackout Grid",
			"summary": "Stabilize three emergency power substations while the city enters full alert.",
			"checkpoint": Vector3(0.0, 2.0, 12.0),
			"unlocks_web": true,
			"weather": "rain",
			"time": 5.8,
			"intro_dialogue": [
				{"speaker": "Capt. Hale", "text": "Half the grid just dropped! Vesper, we need those rooftop relays stabilized!"},
				{"speaker": "Vesper", "text": "Tell everyone to look up — power's coming back online."},
			],
			"objectives": [
				{"type": "reach", "text": "Restore Downtown West Substation", "pos": Vector3(-56.0, 37.0, 30.0), "radius": 11.0},
				{"type": "reach", "text": "Restore Industrial Crane Relay", "pos": Vector3(-122.0, 29.5, -34.0), "radius": 11.0},
				{"type": "reach", "text": "Restore Downtown East Substation", "pos": Vector3(56.0, 41.0, 30.0), "radius": 11.0},
			],
			"outro_dialogue": [
				{"speaker": "Maya Lin", "text": "Hospitals and transit are back up! Now get to Verdant Park — Vexra's drones are swarming."},
			],
			"rewards": {"upgrade_points": 2, "suit": ""},
		},
		"ch4_m2": {
			"id": "ch4_m2",
			"chapter": 4,
			"title": "Park Evacuations",
			"summary": "Protect civilians at the Verdant Park Pavilion from an advancing Chrysalis assault wave.",
			"checkpoint": Vector3(0.0, 2.0, 96.0),
			"unlocks_web": true,
			"weather": "fog",
			"time": 8.0,
			"intro_dialogue": [
				{"speaker": "Capt. Hale", "text": "Evacuation buses are almost loaded at the Pavilion. Buy them time!"},
				{"speaker": "Vesper", "text": "They picked the wrong park for a showdown."},
			],
			"objectives": [
				{"type": "reach", "text": "Reach Verdant Park Pavilion", "pos": Vector3(0.0, 2.0, 134.0), "radius": 12.0},
				{"type": "defeat", "text": "Clear the assault wave", "pos": Vector3(0.0, 1.5, 118.0), "enemies": ["fast", "fast", "defensive", "heavy", "advanced"]},
			],
			"outro_dialogue": [
				{"speaker": "Vexra", "text": "Adorable rescue. Now let's see how you swing when the air itself vibrates."},
			],
			"rewards": {"upgrade_points": 2, "suit": ""},
		},
		"ch4_m3": {
			"id": "ch4_m3",
			"chapter": 4,
			"title": "Shattered Frequency",
			"summary": "Defeat Vexra in Verdant Park to disable the acoustic disruptor locking down the Spire.",
			"checkpoint": Vector3(0.0, 2.0, 102.0),
			"unlocks_web": true,
			"weather": "clear",
			"time": 11.2,
			"intro_dialogue": [
				{"speaker": "Vexra", "text": "My harmonic waves shatter steel. Your fragile tethers don't stand a chance!"},
				{"speaker": "Vesper", "text": "Good thing my playlist is louder."},
			],
			"objectives": [
				{"type": "boss", "text": "Defeat Vexra", "boss_id": "vexra", "pos": Vector3(0.0, 1.5, 126.0)},
			],
			"outro_dialogue": [
				{"speaker": "Maya Lin", "text": "The acoustic barrier is down! The path to the Helios Spire crown is open!"},
			],
			"rewards": {"upgrade_points": 3, "suit": ""},
		},

		"ch5_m1": {
			"id": "ch5_m1",
			"chapter": 5,
			"title": "Into the Spire",
			"summary": "Wall-run, web-zip, and swing to ascend the soaring landmark Helios Spire.",
			"checkpoint": Vector3(0.0, 2.0, -48.0),
			"unlocks_web": true,
			"weather": "rain",
			"time": 17.6,
			"intro_dialogue": [
				{"speaker": "Dr. Vance", "text": "Come witness the apex of Helios Bay, Kael. I built this future for both of us."},
				{"speaker": "Vesper", "text": "You endangered everyone in this city for control. I'm shutting it down."},
			],
			"objectives": [
				{"type": "reach", "text": "Scale the Helios Spire mid-tier", "pos": Vector3(0.0, 75.5, -78.0), "radius": 14.0},
				{"type": "reach", "text": "Reach the Helios Spire Crown", "pos": Vector3(0.0, 107.0, -78.0), "radius": 15.0},
			],
			"outro_dialogue": [
				{"speaker": "Maya Lin", "text": "Three kinetic anchors keep the Chrysalis field locked — neutralize Vance's crown guard!"},
			],
			"rewards": {"upgrade_points": 2, "suit": ""},
		},
		"ch5_m2": {
			"id": "ch5_m2",
			"chapter": 5,
			"title": "Shatter the Chrysalis",
			"summary": "Clear the Spire Crown guard before confronting Dr. Vance.",
			"checkpoint": Vector3(0.0, 107.2, -72.0),
			"unlocks_web": true,
			"weather": "rain",
			"time": 18.0,
			"intro_dialogue": [
				{"speaker": "Vesper", "text": "No turning back. Time to clear the deck!"},
			],
			"objectives": [
				{"type": "defeat", "text": "Defeat the Spire Crown guard", "pos": Vector3(0.0, 106.5, -80.0), "enemies": ["advanced", "advanced", "heavy", "defensive"]},
			],
			"outro_dialogue": [
				{"speaker": "Monarch Prime", "text": "Impressive. Then step forward and try to untangle my Web of Destiny!"},
			],
			"rewards": {"upgrade_points": 3, "suit": ""},
		},
		"ch5_m3": {
			"id": "ch5_m3",
			"chapter": 5,
			"title": "Final Thread",
			"summary": "Defeat Monarch Prime across 3 escalating phases above the skyline of Helios Bay.",
			"checkpoint": Vector3(0.0, 107.2, -70.0),
			"unlocks_web": true,
			"weather": "clear",
			"time": 18.6,
			"intro_dialogue": [
				{"speaker": "Monarch Prime", "text": "Every swing, every tether — I designed the physics! You cannot out-move me!"},
				{"speaker": "Vesper", "text": "You designed the math. You forgot the heart. Let's finish this!"},
			],
			"objectives": [
				{"type": "boss", "text": "Defeat Monarch Prime", "boss_id": "monarch_prime", "pos": Vector3(0.0, 106.8, -82.0)},
			],
			"outro_dialogue": [
				{"speaker": "Capt. Hale", "text": "Chrysalis is offline! Helios Bay is safe — thank you, Vesper!"},
				{"speaker": "Maya Lin", "text": "Wait until you see what I uploaded to your suit locker — Aegis Prime is yours."},
				{"speaker": "Vesper", "text": "The city's still out there. Post-game free roam starts now — see you in the skyline!"},
			],
			"rewards": {"upgrade_points": 5, "suit": "aegis_prime"},
		},
	}

static func get_time_trial_courses() -> Array[Dictionary]:
	return [
		{
			"id": "trial_downtown_loop",
			"name": "Downtown Canyon Run",
			"par_time": 26.0,
			"gates": [
				Vector3(-26.0, 32.0, -10.0),
				Vector3(-26.0, 38.0, -52.0),
				Vector3(26.0, 42.0, -52.0),
				Vector3(26.0, 34.0, -6.0),
			],
		},
		{
			"id": "trial_park_glide",
			"name": "Verdant Park Sprint",
			"par_time": 22.0,
			"gates": [
				Vector3(-42.0, 12.0, 96.0),
				Vector3(0.0, 18.0, 124.0),
				Vector3(42.0, 12.0, 96.0),
				Vector3(0.0, 10.0, 74.0),
			],
		},
	]
