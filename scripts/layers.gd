class_name Layers
## Physics layers.
const WORLD := 1                           ## building and furniture
const THINGS := 2                          ## real things that can be hit
const HIDERS := 4                          ## a player's shape is exactly the shape of the real thing
const ROBOTS := 8
const SOLID := WORLD | THINGS | HIDERS
