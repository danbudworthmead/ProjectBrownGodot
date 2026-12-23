"""Where things are in the numbers PilotSenses (scenes/ai/pilot_senses.gd) sends. Keep the two in step."""

SENSES = 248
CHOICES = 9  # stand still, then the eight ways of PilotSenses.WAYS
HEADER = 10  # training_ground.gd
TOLD = 4 + 7 * 9 + 8 + 2 * 6

AHEAD = slice(0, 2)
FLOOR = slice(13, 21)

# The header.
REWARD, OVER, GIVEN_UP, LEVEL, START, WON, CAUGHT, TIME, DONE, CLOCK = range(HEADER)

# training_ground.gd's Start.
USUAL, VARIED, PART_WAY = range(3)

LEVELS = [
    "Diner", "Truck Stop", "Night Shift", "Banquet Hall", "Grand Hotel",
    "Startup Office", "Call Centre", "Law Firm", "Headquarters", "Executive Tower",
    "Building Plot", "Roadworks", "Scaffold Yard", "Crane Yard", "High Rise",
    "Toy Museum", "Art Gallery", "Maritime Museum", "Dinosaur Hall", "National Museum",
    "Health Centre", "Dental Practice", "Children's Ward", "A&E", "General Hospital",
]
