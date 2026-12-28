/// Planet colors. Purely a look and a mission target: any planet can be
/// landed on. Each color also carries a symbol in the art.
enum ObjectColor { red, blue, yellow, green, purple }

/// Things that join a round one at a time as the player gets further.
///
/// * [coin]: some planets carry a gold moon. Landing there pays a coin.
/// * [meteor]: meteors cross the sky. Touching one costs a life.
/// * [drifting]: some planets slide from side to side.
/// * [unstable]: red giants that collapse if you orbit them too long.
/// * [tight]: small planets with tight, fast orbits.
enum Novelty { coin, meteor, drifting, unstable, tight }
