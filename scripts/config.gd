class_name Config
## Every value worth changing lives here. 1 unit = 10 cm of the real shop. Seconds, degrees.

# --- Network ---
const PROTOCOL_VERSION := 2                ## only the same version plays together
const PORT_GAME := 47770                   ## UDP
const PORT_FIND := 47771                   ## UDP, for finding rooms
const MAX_PLAYERS := 8
const MIN_PLAYERS := 2
const SEND_RATE := 30.0                    ## places sent per second
const SMOOTH_LEAST := 0.05                 ## others are shown this many seconds late, to move smoothly
const SMOOTH_MOST := 0.12                  ## and up to this much on a Wi-Fi that delivers unevenly
const GUESS_SECONDS := 0.2                 ## with no news somebody keeps moving straight for this long, then waits
const TRACK_SECONDS := 1.0                 ## how much of a player's past is remembered
const SILENCE_TIMEOUT_SECONDS := 8.0       ## a device this quiet has left
const JOIN_TIMEOUT_SECONDS := 7.0
const FIND_EVERY_SECONDS := 1.0            ## how often "who has a room?" is asked
const FIND_FORGET_SECONDS := 3.5           ## a room this quiet leaves the list
const LOAD_WAIT_SECONDS := 20.0            ## a round starts without a device that takes longer

# --- Online rooms (online.gd) ---
const FIREBASE_DB_URL := "https://hide-and-seek-36ba0-default-rtdb.europe-west1.firebasedatabase.app"      ## no secret: its rules guard it
const STUN_SERVERS := ["stun.l.google.com:19302", "stun.cloudflare.com:3478", "stun1.l.google.com:19302"]     ## free, and they only tell a device its own address
const STUN_SECONDS := 2.5                  ## longest wait for them
const STUN_FRESH_SECONDS := 30.0           ## then a phone may be on another network
const ROOM_LIFETIME_SECONDS := 900.0       ## a room not refreshed for so long is forgotten
const ROOM_REFRESH_SECONDS := 240.0
const SIGNAL_SECONDS := 1.0                ## how often the host looks who wants to join
const SIGNAL_SECONDS_IN_ROUND := 4.0
const HOST_ANSWER_SECONDS := 30.0          ## a host who is in another app needs a moment
const GATHER_SECONDS := 5.0
const CONNECT_SECONDS := 18.0
const HTTP_TIMEOUT_SECONDS := 15.0         ## longest wait for the room list
const HTTP_NEXT_TRY_SECONDS := 1.5         ## a slow address gets company after this long
const HTTP_ASK_PHONE_SECONDS := 2.0        ## then the system's own network code is asked too
const QUICK_WAITING := 3000                ## bytes; more places than this are not left waiting on a slow line
const SMOOTH_MOST_ONLINE := 0.25           ## the internet delivers less evenly than Wi-Fi
const SILENCE_ONLINE_SECONDS := 12.0
const SILENCE_LOBBY_ONLINE_SECONDS := 90.0 ## sending the code to friends means leaving the game for a while
const SHOT_REWIND_ONLINE_SECONDS := 0.6    ## way there and back, and the smoothing
const STEP_FORGIVES_ONLINE := 2.0          ## units more between what the host has heard and where somebody says they are
const SHOTS_EARLY_ONLINE := 1.0            ## two darts may arrive together; no more of them than usual

# --- Movement ---
const GRAVITY := 35.0
const ROBOT_SPEED := 10.0
const HIDER_SPEED := [9.0, 8.0, 7.0]       ## small, medium, large
const ROBOT_JUMP := 4.0                    ## units high
const HIDER_JUMP := 3.5
const ROBOT_HEIGHT := 2.2
const ROBOT_RADIUS := 0.62
const FULL_SPEED_SECONDS := 0.10           ## from standing still to full speed
const STOP_SECONDS := 0.09
const AIR_CONTROL := 0.55                  ## how much of that is left in the air
const COYOTE_SECONDS := 0.10               ## a jump still counts this long after walking off an edge
const JUMP_EARLY_SECONDS := 0.12           ## and this long before landing
const FALL_FASTER := 1.12                  ## falling pulls a little harder than rising
const STEP_HEIGHT := 0.55                  ## low edges that are simply walked up
const TURN_EASE := 14.0                    ## how quickly a moving object faces the way it goes

# --- Thumbs (parts of the screen, so every phone feels the same) ---
const SWIPE_DEGREES := 180.0               ## a swipe across half the screen turns this far
const STICK_SIZE := 0.15                   ## joystick radius, as a part of the screen's height
const STICK_DEAD_ZONE := 0.12
const STICK_CURVE := 1.4
const BUTTON_DRAG_START := 0.02            ## a thumb on a button turns something after sliding this far
const LOCK_TURN_DEGREES := 300.0           ## a drag across half the screen turns the object this far

# --- Mouse ---
const MOUSE_LOOK_SPEED := 0.07             ## degrees per mouse step
const WHEEL_TURN := 15.0                   ## degrees per step of the wheel

# --- Camera ---
const HUNTER_VIEW := 75.0
const HIDER_VIEW := 65.0
const LOOK_LIMIT := 85.0
const CAMERA_DISTANCE := [4.6, 5.8, 8.6]   ## behind a small, medium, large object
const CAMERA_LIFT := 0.9                   ## above the top of the object
const CAMERA_IN_SPEED := 26.0              ## something behind pushes it in: fast
const CAMERA_OUT_SPEED := 3.5              ## and lets it out again: slow
const CAMERA_OUT_WAIT := 0.15
const CAMERA_BALL := 0.22                  ## the room the camera needs

# --- Rules (section 2 of GAME.md) ---
const HIDE_SECONDS := 30.0
const HUNT_MINUTES := [3, 4, 5]
const HUNT_MINUTES_DEFAULT := 4
const TWO_HUNTERS_FROM := 6                ## players
const BECOME_REACH := 6.0
const BECOME_IN_HUNT := 2
const HITS_NEEDED := [1, 2, 3]
const WHISTLE_EVERY := 35.0
const WHISTLE_WARNING := 3.0
const WHISTLE_LAST_SECONDS := 30.0         ## in the last 30 seconds
const WHISTLE_EVERY_LAST := 10.0           ## it comes this often
const WHISTLE_REACH := 18.0
const WHISTLE_EXTRA := 3                   ## on purpose, for a point each
const SCRAPE_REACH := 12.0
const DARTS_PER_SECOND := 3.0
const DART_RANGE := 60.0
const DART_SPEED := 90.0                   ## only how fast it looks
const ENERGY := 100.0
const ENERGY_MISS := -8.0
const ENERGY_HIT := 10.0
const ENERGY_FOUND := 40.0
const WOUND_DOWN_SECONDS := 6.0
const RETURN_SECONDS := 3.0                ## a found hider comes back as a robot
const ROLE_CARD_SECONDS := 3.0
const POINTS_HIDDEN := 3
const POINTS_FIND := 1
const POINTS_ALL_FOUND := 2
const POINTS_WHISTLE := 1
const SHOT_REWIND_SECONDS := 0.3
const SHOT_FORGIVES := 0.9                 ## units a hit may be off, against where the shooter saw it

# --- The maps ---
## things: how many small, medium and large ones stand about in a round. hunters_from: another starting hunter from so many players on.
## suits: players it is made for, shown where the host chooses. odd: how many of a room's things belong to another room (flat only).
const MAPS := {
	"shop": {"hide": HIDE_SECONDS, "minutes": HUNT_MINUTES, "minutes_default": HUNT_MINUTES_DEFAULT, "hunters_from": [TWO_HUNTERS_FROM], "whistle_reach": WHISTLE_REACH, "suits": [2, 5]},
	"flat": {"hide": 45.0, "minutes": [4, 5, 6], "minutes_default": 5, "hunters_from": [4, 7], "whistle_reach": 28.0, "suits": [4, 8], "odd": 0.45, "full": 0.66},
}
const MAP_WAIT_SECONDS := 180.0            ## a device that needs longer to load a map in the room is not waited for

# --- Look ---
const PLAYER_COLORS := ["D8432F", "E9A820", "2E8B62", "2B78B8", "7D4FA8", "D9689A", "2A9D98", "E8E2D0"]
