extends GutTest
## Levels 2 to 25 (built by tools/levels/build_*_level.gd): they chain from the diner to
## the last level, their Goal sits in a restroom safe zone, every locked door has a key
## that opens it and blocks the way until then, the guards' routes are on the navmesh
## and joined up, and a scripted route through each level collects the keys in order,
## reaches the Goal and gets back to Start.
##
## The route check teleports the player from point to point instead of walking, so it
## runs in a moment. Before each hop it sweeps the player's capsule along the hop, so a
## wall, a prop or a door that is still locked in the way fails the test.

const DINER := "res://scenes/worlds/levels/1_diner_world.tscn"
const TRUCK_STOP := "res://scenes/worlds/levels/2_truck_stop_world.tscn"
const NIGHT_SHIFT := "res://scenes/worlds/levels/3_night_shift_world.tscn"
const BANQUET_HALL := "res://scenes/worlds/levels/4_banquet_hall_world.tscn"
const GRAND_HOTEL := "res://scenes/worlds/levels/5_grand_hotel_world.tscn"
const STARTUP_OFFICE := "res://scenes/worlds/levels/6_startup_office_world.tscn"
const CALL_CENTRE := "res://scenes/worlds/levels/7_call_centre_world.tscn"
const LAW_FIRM := "res://scenes/worlds/levels/8_law_firm_world.tscn"
const HEADQUARTERS := "res://scenes/worlds/levels/9_headquarters_world.tscn"
const EXECUTIVE_TOWER := "res://scenes/worlds/levels/10_executive_tower_world.tscn"
const BUILDING_PLOT := "res://scenes/worlds/levels/11_building_plot_world.tscn"
const ROADWORKS := "res://scenes/worlds/levels/12_roadworks_world.tscn"
const SCAFFOLD_YARD := "res://scenes/worlds/levels/13_scaffold_yard_world.tscn"
const CRANE_YARD := "res://scenes/worlds/levels/14_crane_yard_world.tscn"
const HIGH_RISE := "res://scenes/worlds/levels/15_high_rise_world.tscn"
const TOY_MUSEUM := "res://scenes/worlds/levels/16_toy_museum_world.tscn"
const ART_GALLERY := "res://scenes/worlds/levels/17_art_gallery_world.tscn"
const MARITIME_MUSEUM := "res://scenes/worlds/levels/18_maritime_museum_world.tscn"
const DINOSAUR_HALL := "res://scenes/worlds/levels/19_dinosaur_hall_world.tscn"
const NATIONAL_MUSEUM := "res://scenes/worlds/levels/20_national_museum_world.tscn"
const HEALTH_CENTRE := "res://scenes/worlds/levels/21_health_centre_world.tscn"
const DENTAL_PRACTICE := "res://scenes/worlds/levels/22_dental_practice_world.tscn"
const CHILDRENS_WARD := "res://scenes/worlds/levels/23_childrens_ward_world.tscn"
const ACCIDENT_EMERGENCY := "res://scenes/worlds/levels/24_accident_emergency_world.tscn"
const GENERAL_HOSPITAL := "res://scenes/worlds/levels/25_general_hospital_world.tscn"

## The order the win screen walks through the levels. The last one replays itself.
const CHAIN := [DINER, TRUCK_STOP, NIGHT_SHIFT, BANQUET_HALL, GRAND_HOTEL, STARTUP_OFFICE, CALL_CENTRE,
	LAW_FIRM, HEADQUARTERS, EXECUTIVE_TOWER, BUILDING_PLOT, ROADWORKS, SCAFFOLD_YARD, CRANE_YARD, HIGH_RISE,
	TOY_MUSEUM, ART_GALLERY, MARITIME_MUSEUM, DINOSAUR_HALL, NATIONAL_MUSEUM, HEALTH_CENTRE, DENTAL_PRACTICE,
	CHILDRENS_WARD, ACCIDENT_EMERGENCY, GENERAL_HOSPITAL]

## Per level: the restroom's floor (x0, z0, x1, z1), the guards, each locked door with
## the key that opens it (paths from the level root), and a route on the ground (x, z)
## from the spawn point that picks up the keys, reaches the Goal and ends on Start.
## A route goes straight over a pit from one bank to the other, as if on its platform. A
## third number is a height: he takes the nearest lift between two heights.
const DECK := 2.3

const LEVELS := {
	TRUCK_STOP: {
		"restroom": [4, -10, 10, -17],
		"guards": ["WaiterA", "WaiterB", "Cook"],
		"locks": {"Environment/InnerWalls/RestroomDoor": "Environment/Office/RestroomKey"},
		"route": [
			[0, -4.5], [1, -6], [1, -11], [2.75, -11.4], [2.75, -15.5],  # the key
			[2.75, -11.4], [1, -11], [1, -6], [7, -6], [7, -9], [7, -14.5],  # the Goal
			[7, -6], [0, -6], [0, -4.5], [0, 1],
		],
	},
	NIGHT_SHIFT: {
		"restroom": [2, -14, 10, -19],
		"guards": ["Waiter", "Manager", "Cook", "BreakCook"],
		"locks": {
			"Environment/InnerWalls/StoreroomDoor": "Environment/StaffRoom/StoreroomKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Storeroom/RestroomKey",
		},
		"route": [
			[0, -6.5], [0, -15], [-3, -15], [-3, -17.8],  # storeroom key
			[-3, -15], [0, -15], [0, -11], [4.4, -11], [4.4, -13.2], [8.9, -13.2], [8.9, -11.5],  # restroom key
			[8.9, -13.2], [4.4, -13.2], [4.4, -11], [0, -11], [0, -15], [4, -15], [7, -17.2],  # the Goal
			[4, -15], [0, -15], [0, -6.5], [0, 1],
		],
	},
	BANQUET_HALL: {
		"restroom": [6, -14, 12, -21],
		"guards": ["Waiter1", "Waiter2", "Waiter3", "Cook1", "Cook2"],
		"locks": {"Environment/InnerWalls/RestroomDoor": "Environment/Kitchen/RestroomKey"},
		"route": [
			[0, -4.5], [-3, -4.5], [-3, -15.6], [4.85, -15.6], [4.85, -19.5],  # the key
			[4.85, -15.6], [-3, -15.6], [-3, -13], [9, -13], [9, -19.2],  # the Goal
			[9, -13], [2.6, -13], [2.6, -4.5], [0, -4.5], [0, 1],
		],
	},
	GRAND_HOTEL: {
		"restroom": [10, -14, 14, -25],
		"guards": ["Receptionist", "Bellhop", "Porter", "RestaurantWaiter", "Cook1", "Cook2", "Manager"],
		"locks": {
			"Environment/InnerWalls/OfficeDoor": "Environment/Lobby/OfficeKey",
			"Environment/InnerWalls/PantryDoor": "Environment/Office/PantryKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Pantry/RestroomKey",
		},
		"route": [
			[0, -5.5], [9.9, -6.6],  # office key, from the customer side of reception
			[0, -6.6], [0, -12], [7, -12], [7, -15], [7.75, -16], [7.75, -19.5],  # pantry key
			[7.75, -16], [7, -15], [7, -12], [-7, -12], [-7, -15.4], [-11, -15.4], [-11, -19.3],
			[-11, -21], [-12.85, -23.5],  # restroom key
			[-11, -21], [-11, -19.3], [-11, -15.4], [-7, -15.4], [-7, -12], [11, -12], [11, -15],
			[12, -23],  # the Goal
			[11, -15], [11, -12], [0, -12], [0, -5.5], [0, 1],
		],
	},
	STARTUP_OFFICE: {
		"restroom": [2, -10, 8, -15],
		"guards": ["Guard", "Boss"],
		"locks": {"Environment/InnerWalls/RestroomDoor": "Environment/Meeting/RestroomKey"},
		"route": [
			[0, -4.5], [0.5, -4.8], [0.5, -8.5], [-3, -8.5], [-3, -11.2], [-7.4, -11.2], [-7.4, -12.6],  # the key
			[-7.4, -11.2], [-3, -11.2], [-3, -8.5], [5, -8.5], [5, -13.2],  # the Goal
			[5, -8.5], [0.5, -8.5], [0.5, -4.8], [0, -4.5], [0, 1],
		],
	},
	CALL_CENTRE: {
		"restroom": [4, -14, 12, -19],
		"guards": ["WestGuard", "EastGuard", "Supervisor"],
		"locks": {"Environment/InnerWalls/RestroomDoor": "Environment/Supervisor/RestroomKey"},
		"route": [
			[0, -12.7], [-5, -12.7], [-5, -15.4], [-7.4, -16.2],  # the key
			[-5, -15.4], [-5, -12.7], [9, -12.7], [9, -17.2],  # the Goal
			[9, -12.7], [0, -12.7], [0, 1],
		],
	},
	LAW_FIRM: {
		"restroom": [4, -14, 12, -21],
		"guards": ["DeskGuard", "CorridorGuard", "Partner"],
		"locks": {
			"Environment/InnerWalls/ArchiveDoor": "Environment/Partner/ArchiveKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Archive/RestroomKey",
		},
		"route": [
			[0, -4.5], [1.5, -4.5], [1.5, -12], [-7, -12], [-7, -15.4], [-6.8, -17.4],  # archive key
			[-7, -15.4], [-7, -12], [1, -12], [1, -15.4], [-0.2, -15.4], [-0.2, -19.5], [-1.5, -19.5],  # restroom key
			[-0.2, -19.5], [-0.2, -15.4], [1, -15.4], [1, -12], [7, -12], [7, -17], [8, -19.2],  # the Goal
			[7, -17], [7, -12], [1.5, -12], [1.5, -4.5], [0, -4.5], [0, 1],
		],
	},
	HEADQUARTERS: {
		"restroom": [8, -16, 14, -23],
		"guards": ["LobbyGuard", "FloorGuard", "CorridorGuard", "DeskGuard", "Director"],
		"locks": {
			"Environment/InnerWalls/ServerDoor": "Environment/Director/ServerKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/ServerRoom/RestroomKey",
		},
		"route": [
			[0, -4.5], [2.6, -4.5], [2.6, -10.6], [0, -11], [0, -14], [-9, -14], [-9, -18], [-10.4, -18.6],  # server key
			[-9, -18], [-9, -14], [5, -14], [5, -17.2], [3, -17.2], [3, -21.6],  # restroom key
			[3, -17.2], [5, -17.2], [5, -14], [11, -14], [11, -21],  # the Goal
			[11, -14], [0, -14], [0, -11], [2.6, -10.6], [2.6, -4.5], [0, -4.5], [0, 1],
		],
	},
	EXECUTIVE_TOWER: {
		"restroom": [4, -20, 14, -27],
		"guards": ["WestGuard", "EastGuard", "HallGuard", "CorridorGuard", "DeskGuard", "ChiefExecutive"],
		"locks": {
			"Environment/InnerWalls/ServerDoor": "Environment/Archive/ServerKey",
			"Environment/InnerWalls/SuiteDoor": "Environment/ServerRoom/SuiteKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Suite/RestroomKey",
		},
		"route": [
			[0, -4.6], [-2.1, -4.9], [-2.1, -8.8], [-4, -8.8], [-4, -13], [-7.4, -13], [-7.4, -10.65],
			[-12.2, -10.65], [-12.2, -14.2],  # server key
			[-12.2, -10.65], [-7.4, -10.65], [-7.4, -13], [-4, -13], [-4, -18], [9, -18], [9, -14.8],
			[12.2, -14.8], [12.2, -11.6],  # suite key
			[12.2, -14.8], [9, -14.8], [9, -18], [-9, -18], [-9, -21.5], [-8.2, -23.5],  # restroom key
			[-9, -21.5], [-9, -18], [9, -18], [9, -25],  # the Goal
			[9, -18], [-4, -18], [-4, -8.8], [-2.1, -8.8], [-2.1, -4.9], [0, -4.6], [0, 1],
		],
	},
	BUILDING_PLOT: {
		"restroom": [4, -14, 10, -19],
		"guards": ["Foreman", "Builder"],
		"locks": {"Environment/InnerWalls/RestroomDoor": "Environment/Footings/RestroomKey"},
		"route": [
			[0, -4.5], [-6, -4.5], [-6, -14], [-7.6, -14.3], [-8.4, -15.7],  # over the cement to the key
			[-7.6, -14.3], [2.6, -14.3], [2.6, -17], [7, -16.6],  # the Goal
			[2.6, -17], [2.6, -13.5], [6, -13.45], [6, -4.5], [0, -4.5], [0, 1],
		],
	},
	ROADWORKS: {
		"restroom": [4, -18, 12, -23],
		"guards": ["Foreman", "CausewayBuilder", "RoadBuilder", "Lad"],
		"locks": {
			"Environment/InnerWalls/StoreDoor": "Environment/Roads/StoreKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Store/RestroomKey",
		},
		"route": [
			[0, -4.5], [0.4, -6.6], [-1.4, -11], [-10.8, -11], [-10.8, -12.1],  # store key
			[-10.8, -11], [-1.4, -11], [0.4, -12], [0.4, -16.4], [-7, -16.4], [-7, -21.4],  # restroom key
			[-7, -16.4], [7, -16.4], [7, -20.4],  # the Goal
			[7, -16.4], [0.4, -16.4], [0.4, -6.6], [0, -4.5], [0, 1],
		],
	},
	SCAFFOLD_YARD: {
		"restroom": [4, -16, 12, -21],
		"guards": ["Foreman", "Mate", "Builder", "Lad"],
		"locks": {
			"Environment/InnerWalls/CabinDoor": "Scaffolding/CabinKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Cabin/RestroomKey",
		},
		"route": [
			[0, -4.5], [-7.5, -5], [-9, -6.5, DECK], [-9, -14.6, DECK],  # up the lift to the cabin key
			[-9, -13, DECK], [-2.5, -13, DECK], [-1, -11.5], [-7, -11.3], [-7, -18], [-8.6, -19.5],  # restroom key
			[-7, -18], [-7, -14.8], [7, -14.8], [7, -18.4],  # the Goal
			[7, -14.8], [7, -12.4], [9, -12.4], [9, -8.4], [6.2, -8.4], [6.2, -3.5], [0, -3.5], [0, 1],
		],
	},
	CRANE_YARD: {
		"restroom": [4, -20, 14, -25],
		"guards": ["Foreman", "Mate", "WestBuilder", "EastBuilder", "BackBuilder"],
		"locks": {
			"Environment/InnerWalls/StoreDoor": "Environment/Yard/StoreKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Store/RestroomKey",
		},
		"route": [
			[0, -4.5], [-6, -4.6], [-8, -8], [-8, -13], [-1, -13],  # store key
			[-8, -13], [-8, -18.4], [-9, -18.4], [-9, -23.4],  # restroom key
			[-9, -18.4], [9, -18.4], [9, -22.6],  # the Goal
			[9, -18.4], [8, -18.4], [8, -4.6], [0, -4.5], [0, 1],
		],
	},
	HIGH_RISE: {
		"restroom": [4, -20, 14, -29],
		"guards": ["Foreman", "Mate", "CausewayBuilder", "LandingBuilder", "SiteManager", "Security"],
		"locks": {
			"Environment/InnerWalls/StoreDoor": "Environment/Shaft/StoreKey",
			"Environment/InnerWalls/OfficeDoor": "Environment/Store/OfficeKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Office/RestroomKey",
		},
		"route": [
			[0, -4.5], [-2.2, -6], [-2.2, -16.4], [-7.4, -17.4], [-9, -19, DECK], [-9, -24.4, DECK],
			[-9, -27.3], [-11.8, -27.6],  # store key
			[-9, -27.3], [-9, -24.4, DECK], [-9, -19, DECK], [-7.4, -17.4], [2.8, -17.5], [5, -17.5],
			[5, -13], [12.4, -13],  # office key
			[5, -13], [5, -17.5], [1, -17.5], [1, -24.6], [0, -25.4],  # restroom key
			[1, -24.6], [1, -18], [9, -18], [9, -26.2],  # the Goal
			[9, -18], [-2.2, -18], [-2.2, -6], [0, -4.5], [0, 1],
		],
	},
	TOY_MUSEUM: {
		"restroom": [0, -14, 8, -19],
		"guards": ["Watchman1", "Watchman2"],
		"locks": {
			"Environment/InnerWalls/RestroomDoor": "Environment/Workshop/RestroomKey",
		},
		"route": [
			[0, -3.5], [5, -7],
			[0.5, -7.75], [0.25, -8.5], [-2.5, -10.75], [-2.5, -12.5], [-3.25, -14.75], [-5.25, -17.5],
			[-3, -14.25], [-3, -13.5], [-1.5, -9.75], [5, -10], [5, -14.5], [4, -17.25],
			[5, -14], [4.75, -13.25], [2.5, -11.5], [2.5, -10], [0, -4.75], [0, 1],
		],
	},
	ART_GALLERY: {
		"restroom": [4, -10, 12, -17],
		"guards": ["ModernWatchman", "SculptureWatchman1", "SculptureWatchman2", "Curator"],
		"locks": {
			"Environment/InnerWalls/RestroomDoor": "Environment/Modern/RestroomKey",
		},
		"route": [
			[0, -3.5], [-3, -9],
			[11, -5.25], [11, -4.25],
			[8.5, -6], [2, -6.75], [-3.5, -6.75], [-3.5, -5.5], [-7, -6.25], [-7, -9],
			[-4.25, -5.5], [1.5, -7.5], [1.5, -10.5], [3.75, -13], [8, -14], [8, -14.5],
			[4, -13], [0.5, -11.5], [0, -0.75], [0, 1],
		],
	},
	MARITIME_MUSEUM: {
		"restroom": [-4, -16, 4, -21],
		"guards": ["ShipWatchman1", "ShipWatchman2", "LighthouseWatchman", "Curator"],
		"locks": {
			"Environment/InnerWalls/DivingDoor": "Environment/Store/DivingKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/DivingRoom/RestroomKey",
		},
		"route": [
			[0, -3.5], [6, -5.75], [6, -7],
			[4.25, -5], [0.5, -5.75], [0.5, -8.5], [-8, -11.25], [-8, -13.25], [-9, -16], [-8.75, -16.75], [-7.5, -18.5],
			[-9, -16.25], [-9, -15.5], [-4.25, -14.5], [3, -13.5],
			[3.5, -11.5], [7, -12.25], [7.25, -13], [9, -15.75], [9.25, -18.25], [9.25, -19.75], [8, -20],
			[9.25, -19.5], [9.25, -18], [9, -15.5], [4.25, -11.5], [1.5, -12.25], [1, -16.5], [0, -19.25],
			[1.5, -14.25], [1.5, -10.75], [0, -2.75], [0, 1],
		],
	},
	DINOSAUR_HALL: {
		"restroom": [-4, -18, 4, -23],
		"guards": ["HallWatchman1", "HallWatchman2", "HallWatchman3", "FossilWatchman", "Curator"],
		"locks": {
			"Environment/InnerWalls/IceAgeDoor": "Environment/Store/IceAgeKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/IceAge/RestroomKey",
		},
		"route": [
			[0, -3.5], [-10, -6], [-10, -7],
			[-13, -7.5], [-12.75, -14.25], [-11, -17.75], [-11, -18.5], [-7.5, -21.5],
			[-11, -18.25], [-11, -17.5], [5.5, -8.5], [5.5, -7.5], [7.75, -5], [10, -5.5], [10, -7],
			[13, -7.5], [13.25, -10.5], [13.25, -16], [13, -18.5], [7, -20], [7, -21.5],
			[13, -21.25], [13, -17.5], [8.25, -13.5], [6.75, -14], [6.5, -14.25], [1, -17.5], [1, -18.5], [0, -21.25],
			[1.25, -17.25], [4.5, -13.5], [4.5, -7.5], [4, -6], [0, -3.5], [0, 1],
		],
	},
	NATIONAL_MUSEUM: {
		"restroom": [-4, -18, 4, -25],
		"guards": ["WorldWatchman1", "WorldWatchman2", "RotundaWatchman", "TreasureGuard", "Curator"],
		"locks": {
			"Environment/InnerWalls/ArchiveDoor": "Environment/Store/ArchiveKey",
			"Environment/InnerWalls/SecurityDoor": "Environment/Archive/SecurityKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Security/RestroomKey",
		},
		"route": [
			[0, -3.5], [-11, -6.25], [-11, -9],
			[-14.5, -9.5], [-13, -18.25], [-9.75, -22.5],
			[-13, -18.25], [-13, -17.5], [-8.25, -13.5], [7, -11],
			[7.5, -12.5], [13, -17.75], [12.5, -22], [10.5, -23.5],
			[13, -21.25], [13, -17.5], [5.5, -10.25], [5.75, -9.5], [7.75, -7], [12, -7.5],
			[7.25, -7], [1, -17.75], [0, -22.75],
			[1, -17.75], [4.5, -11.25], [4.5, -9.5], [3.75, -7.75], [0, -3.25], [0, 1],
		],
	},
	HEALTH_CENTRE: {
		"restroom": [2, -14, 8, -19],
		"guards": ["Doctor1", "Doctor2", "Nurse"],
		"locks": {
			"Environment/InnerWalls/RestroomDoor": "Environment/Surgery2/RestroomKey",
		},
		"route": [
			[0, -3.5], [-1.75, -5.75], [-5, -7],
			[-1.25, -7.5], [-1.25, -16.75], [-2, -17], [-4.5, -16], [-4.75, -15.25], [-5.75, -15.25],
			[-2.75, -16], [-2.5, -17], [5.5, -17], [5.5, -17.25],
			[0, -16.75], [0, 1],
		],
	},
	DENTAL_PRACTICE: {
		"restroom": [4, -10, 12, -17],
		"guards": ["Dentist1", "Dentist2", "Dentist3", "Nurse1", "Nurse2"],
		"locks": {
			"Environment/InnerWalls/RestroomDoor": "Environment/Surgery/RestroomKey",
		},
		"route": [
			[0, -3.5], [3.75, -6.5], [9, -9],
			[3.75, -7.5], [-3.5, -6.5], [-3.5, -5.5], [-6, -6], [-6, -7.25], [-7, -9],
			[-10.5, -9.5], [-10.5, -10.5], [-9.25, -14.5], [-7.5, -16],
			[-7.25, -15.75], [3.25, -14], [3.5, -13], [8, -13.5], [8, -14.5],
			[4, -13], [1.5, -12], [1.5, -9.5], [2.5, -6], [2.25, -5], [0, -3.5], [0, 1],
		],
	},
	CHILDRENS_WARD: {
		"restroom": [-4, -16, 4, -21],
		"guards": ["WardNurse1", "WardNurse2", "ReceptionNurse", "Porter1", "Porter2"],
		"locks": {
			"Environment/InnerWalls/PlayroomDoor": "Environment/Laundry/PlayroomKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Playroom/RestroomKey",
		},
		"route": [
			[0, -3.5], [4, -5], [11, -5.5],
			[7, -7.5], [7, -8.5], [5, -11.25],
			[7, -8.25], [7, -7.5], [6, -6.25], [4.25, -5], [-9, -6], [-9, -16.5], [-8, -19],
			[-9, -16], [-8.75, -15.25], [-7, -13.5], [1.5, -8.25], [2, -6.25], [3.75, -5], [11, -5.5],
			[7, -7.5], [7, -8.5], [11, -14], [11, -16.5], [6.25, -17.5], [6.5, -20], [8.5, -20],
			[6.25, -19.75], [6.5, -17.25], [11, -16.5], [11, -15.5], [5, -12.25], [5, -11.25],
			[7, -8.25], [7, -7.5], [6, -6.25], [4.25, -5], [1, -5.75], [1, -16.5], [0, -19.25],
			[1, -16], [0, -1.75], [0, 1],
		],
	},
	ACCIDENT_EMERGENCY: {
		"restroom": [-4, -16, 4, -21],
		"guards": ["Security", "Doctor1", "Doctor2", "Nurse1", "Nurse2", "Porter"],
		"locks": {
			"Environment/InnerWalls/TheatreDoor": "Environment/Pharmacy/TheatreKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Theatre/RestroomKey",
		},
		"route": [
			[0, -3.5], [8.25, -5], [15, -5], [15, -6],
			[13, -7.75], [10.5, -18.25], [10.5, -19.5],
			[11, -15.5], [8.25, -13.25], [1, -13.25], [1, -14],
			[0.5, -11.5], [-11, -13.5], [-11, -16.5], [-10.5, -19.5],
			[-11, -15.5], [-9.25, -13.25], [-3, -13.25], [-3, -16.5], [1, -19],
			[-3, -16.5], [-3, -15.5], [-4.5, -7.5], [-1.75, -7], [-1.75, -5.75], [0, -3.25], [0, 1],
		],
	},
	GENERAL_HOSPITAL: {
		"restroom": [-4, -18, 4, -25],
		"guards": ["ReceptionSecurity", "Porter1", "Porter2", "Nurse1", "Nurse2", "XRaySecurity1", "XRaySecurity2", "Surgeon1", "Surgeon2"],
		"locks": {
			"Environment/InnerWalls/OfficeDoor": "Environment/Laundry/OfficeKey",
			"Environment/InnerWalls/TheatreDoor": "Environment/XRay/TheatreKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Theatre/RestroomKey",
		},
		"route": [
			[0, -3.5], [-15, -6.25], [-15, -7],
			[-13, -9.75], [-13.5, -13.5], [-13, -18.5], [-10, -23],
			[-13, -18.25], [-13, -17.5], [-8.25, -13.5], [10.75, -12.25], [13, -10.25], [13, -9.5], [15, -8],
			[10.5, -9],
			[13, -9.5], [13.5, -14.25], [13.5, -15.5], [12, -16],
			[13, -17.75], [13, -18.5], [11.25, -23.5], [9.75, -24],
			[13, -22.75], [13, -17.5], [9, -15.5],
			[8.5, -13.5], [1, -15], [1, -18.5], [0, -22.75],
			[1, -17.75], [4.5, -10], [4.25, -9.5], [1.75, -8], [1.75, -6.5], [0, -3.25], [0, 1],
		],
	},
}

var level: World


func _load(path: String) -> World:
	var lvl: World = load(path).instantiate()
	# Old texture UIDs in the shared wall scenes log this; they load fine by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	# A paused tree would stop GUT as well, so the end screens mustn't pause it.
	for screen_name in ["GameOverScreen", "WinScreen"]:
		lvl.get_node(screen_name).pause_game = false
	return lvl


func _enter(path: String) -> void:
	level = _load(path)
	add_child_autofree(level)


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _rect(r: Array) -> Rect2:
	return Rect2(Vector2(r[0], r[3]), Vector2(r[2] - r[0], r[1] - r[3]))


func _wait_for_navmesh() -> RID:
	var region: NavigationRegion3D = level.get_node("Environment")
	var map: RID = region.get_world_3d().navigation_map
	# Every level shares the root viewport's map. Wait until its polygons come from this
	# level: a region joins a sync or two before its polygons do, and the last test's level
	# may still be there. The map can't be queried before its first sync.
	for i in 120:
		if NavigationServer3D.map_get_iteration_id(map) > 0 \
				and NavigationServer3D.map_get_closest_point_owner(map, Vector3.ZERO) == region.get_rid():
			return map
		await wait_physics_frames(1)
	fail_test("the navmesh of %s never reached the navigation map" % level.scene_file_path)
	return map


## Guards out of the way, so the route check tests the layout and not stealth timing.
func _park_guards() -> void:
	for guard_name in LEVELS[level.scene_file_path].guards:
		var guard: Node3D = level.get_node(guard_name)
		guard.process_mode = Node.PROCESS_MODE_DISABLED
		guard.global_position = Vector3(60, 0, 60)


## Sweeps the player's capsule from a to b (on the ground) and returns how far it gets,
## from 0 to 1. Anything the player collides with stops it, apart from guards.
func _sweep(a: Vector2, b: Vector2, height := 0.0) -> float:
	var player: CharacterBody3D = level.get_node("Player")
	var shape_node: CollisionShape3D = player.get_node("CollisionShape3D")
	var params := PhysicsShapeQueryParameters3D.new()
	# 5 cm shorter at each end, so it doesn't start out touching the floor, and doesn't
	# catch on door lintels the 1.6 m player only just clears.
	var capsule := (shape_node.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	capsule.height -= 0.1
	params.shape = capsule
	params.transform = Transform3D(Basis(), Vector3(a.x, shape_node.position.y + height, a.y))
	params.motion = Vector3(b.x - a.x, 0, b.y - a.y)
	params.collision_mask = player.collision_mask & ~(1 << 2)  # not the Enemy layer
	# A wall that moves isn't in the way for long, and he can walk round it.
	params.exclude = [player.get_rid()] + get_tree().get_nodes_in_group(MovingPlatform.WALLS).map(
			func(wall): return wall.get_rid())
	return player.get_world_3d().direct_space_state.cast_motion(params)[0]


func _is_by_a_lift(at: Vector2) -> bool:
	return level.find_children("Lift*", "AnimatableBody3D", true, false).any(func(lift):
		return Vector2(lift._start.origin.x, lift._start.origin.z).distance_to(at) < 1.7)


func _doorway(door: Node3D) -> Array:
	# Door scenes hinge at their origin with the 1 m panel along local +X.
	var center: Vector3 = door.global_transform * Vector3(0.5, 0, 0)
	var across: Vector3 = door.global_transform.basis.z.normalized()
	var c := Vector2(center.x, center.z)
	var d := Vector2(across.x, across.z)
	return [c + d, c - d]


func test_levels_chain_from_the_diner_to_the_last() -> void:
	for i in CHAIN.size():
		var lvl: World = autofree(_load(CHAIN[i]))
		var expected: String = CHAIN[i + 1] if i + 1 < CHAIN.size() else ""
		assert_eq(lvl.next_level, expected, "%s moves on to the next level" % CHAIN[i])
		if expected != "":
			assert_true(ResourceLoader.exists(expected), "%s exists" % expected)


func before_each() -> void:
	Progress.forget()


func after_all() -> void:
	Progress.forget()


## Three stars have to be possible: walking the route, with nobody about and no waiting for
## lifts, takes well under the par.
func test_pars_leave_time_for_the_route(path = use_parameters(LEVELS.keys())) -> void:
	var entry: Dictionary = MainMenu.LEVELS[Progress.find(path)]
	var at := Vector2.ZERO
	var metres := 0.0
	for point in LEVELS[path].route:
		metres += at.distance_to(Vector2(point[0], point[1]))
		at = Vector2(point[0], point[1])
	_enter(path)
	assert_gt(float(entry.par), metres / level.get_node("Player").SPEED * 1.5, entry.name)


func test_win_screen_says_what_a_locked_level_needs() -> void:
	_enter(TRUCK_STOP)
	assert_true(level.get_node("StarClock").visible)
	level.time = 999.0
	level._on_goal_body_entered(level.get_node("Player"))
	level._on_start_body_entered(level.get_node("Player"))
	var screen: EndScreen = level.get_node("WinScreen")
	assert_eq(screen.next_scene, "", "Enter plays this one again")
	assert_false(level.get_node("StarClock").visible, "the stars are on the win screen now")
	assert_true(screen.get_node("Root/Text/Locked").visible)
	assert_eq(screen.get_node("Root/Text/Locked").text, "2 more stars to open Night Shift")


func test_win_screen_offers_the_next_level() -> void:
	_enter(TRUCK_STOP)
	level._on_goal_body_entered(level.get_node("Player"))
	level._on_start_body_entered(level.get_node("Player"))
	var screen: EndScreen = level.get_node("WinScreen")
	assert_eq(screen.next_scene, NIGHT_SHIFT, "the win screen moves on to level 3")
	assert_eq(screen.get_node("Root/Text/Hint").text, screen.next_scene_hint)


func test_goal_is_in_the_restroom_safe_zone(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	var room := _rect(LEVELS[path].restroom)
	var goal: Area3D = level.get_node("Goal")
	assert_true(room.has_point(_xz(goal)), "Goal is in the restroom")
	var zone: CollisionShape3D = level.get_node("ToiiletSafeZone/CollisionShape3D")
	var size := (zone.shape as BoxShape3D).size
	var zone_rect := Rect2(_xz(zone) - Vector2(size.x, size.z) / 2, Vector2(size.x, size.z))
	assert_almost_eq(zone_rect.position, room.position, Vector2.ONE * 0.01, "safe zone fills the restroom")
	assert_almost_eq(zone_rect.size, room.size, Vector2.ONE * 0.01, "safe zone fills the restroom")
	assert_gt(level.get_node("Player").global_position.z, -3.0, "player starts in front of the building")


func test_locked_doors_have_keys_and_block_the_way(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	await wait_physics_frames(2)
	var locks: Dictionary = LEVELS[path].locks
	for door_path in locks:
		var door: Node3D = level.get_node(door_path)
		var key: Node = level.get_node_or_null(locks[door_path])
		assert_true(door.locked, "%s starts locked" % door_path)
		assert_not_null(key, "%s exists" % locks[door_path])
		if key:
			assert_eq(key.door, door, "%s opens %s" % [locks[door_path], door_path])
		var ends := _doorway(door)
		assert_lt(_sweep(ends[0], ends[1]), 1.0, "%s blocks the doorway while locked" % door_path)
		door.unlock()
		await wait_physics_frames(2)
		assert_eq(_sweep(ends[0], ends[1]), 1.0, "%s lets the player through once unlocked" % door_path)


func test_locks_have_their_own_marks_and_keys_match(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	var seen := {}
	var locks: Dictionary = LEVELS[path].locks
	for door_path in locks:
		var door: Node3D = level.get_node(door_path)
		var key: KeyPickup = level.get_node(locks[door_path])
		assert_ne(door.mark_shape, LockMark.Shape.NONE, "%s has a lock mark" % door_path)
		assert_false(seen.has(door.mark_shape), "%s's shape isn't used by another lock" % door_path)
		seen[door.mark_shape] = true
		assert_eq(key.get_mark(), [door.mark_shape, door.mark_colour], "%s hangs %s's mark" % [key.name, door_path])


func test_diner_restroom_door_is_marked() -> void:
	_enter(DINER)
	var door: Node3D = level.get_node("Environment/InnerWalls/RestroomDoor")
	assert_eq([door.mark_shape, door.mark_colour], LockMark.PRESETS[0], "the red circle")


func test_guard_routes_are_on_the_navmesh(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	var map := await _wait_for_navmesh()
	for guard_name in LEVELS[path].guards:
		var guard: Node = level.get_node(guard_name)
		var points: Array = guard.patrol_path.get_children()
		for i in points.size():
			var waypoint: Node3D = points[i]
			var on_mesh := NavigationServer3D.map_get_closest_point(map, waypoint.global_position)
			var gap := Vector2(on_mesh.x, on_mesh.z).distance_to(_xz(waypoint))
			assert_lt(gap, 0.6, "%s/%s is on the navmesh" % [guard_name, waypoint.name])
			# And the guard can walk on from it to the next one.
			var next: Node3D = points[(i + 1) % points.size()]
			var route := NavigationServer3D.map_get_path(map, waypoint.global_position, next.global_position, true)
			var reached := Vector2(route[-1].x, route[-1].z) if route.size() > 0 else Vector2.INF
			assert_lt(reached.distance_to(_xz(next)), 0.6,
					"%s can walk from %s to %s" % [guard_name, waypoint.name, next.name])


func test_level_can_be_completed(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	_park_guards()
	await wait_physics_frames(2)
	var player: CharacterBody3D = level.get_node("Player")
	var at := _xz(player)
	var height := 0.0
	for point in LEVELS[path].route:
		var to := Vector2(point[0], point[1])
		var to_height: float = point[2] if point.size() > 2 else 0.0
		var reach := 1.0
		if to_height == height:
			reach = _sweep(at, to, height)
		else:
			assert_true(_is_by_a_lift(at) and _is_by_a_lift(to), "%s: a lift joins %s to %s" % [path.get_file(), at, to])
		height = to_height
		assert_eq(reach, 1.0, "%s: the way from %s to %s is clear" % [path.get_file(), at, to])
		if reach < 1.0:
			return
		player.global_position = Vector3(to.x, height, to.y)
		player.velocity = Vector3.ZERO
		at = to
		await wait_physics_frames(3)
		assert_almost_eq(player.global_position.y, height, 0.1, "%s: there's something to stand on at %s" % [path.get_file(), to])
	for door_path in LEVELS[path].locks:
		assert_null(level.get_node_or_null(LEVELS[path].locks[door_path]), "picked up the key for %s" % door_path)
	assert_true(level.has_reached_goal, "reached the Goal")
	assert_true(level.has_won, "got back to Start and won")
	assert_true(level.get_node("WinScreen").visible, "win screen is showing")
