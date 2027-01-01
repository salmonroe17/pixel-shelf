import Foundation

/// The small pictures used by the designs. Each row is a line of pixels, each letter a colour from `ink`.
/// The letters h, e and l take a colour chosen when the picture is drawn. A space is see-through.
/// This is art data, like the generated font: colours here belong to the drawings, not to the interface.
enum EffectArt {
    static let ink: [Character: RGB] = [
        "w": RGB(hex: "#ffffff"), "k": RGB(hex: "#1f1f24"), "r": RGB(hex: "#e8362a"), "g": RGB(hex: "#2f9f4e"),
        "G": RGB(hex: "#6fd62a"), "y": RGB(hex: "#ffd24a"), "o": RGB(hex: "#ff8a1f"), "b": RGB(hex: "#4fa3ff"),
        "p": RGB(hex: "#ff8fb8"), "t": RGB(hex: "#7a4a22"), "s": RGB(hex: "#9aa3ad"), "f": RGB(hex: "#ffd9b0"),
        "v": RGB(hex: "#9b5de5"), "c": RGB(hex: "#fff2cc"), "d": RGB(hex: "#553016"), "n": RGB(hex: "#1e3a8a"),
        "O": RGB(hex: "#c9601a"), "R": RGB(hex: "#a8201c"), "a": RGB(hex: "#e8c98a"), "q": RGB(hex: "#2fb6d6"),
        "m": RGB(hex: "#5a6a80"), "Y": RGB(hex: "#e8a81f"), "u": RGB(hex: "#c08a55"), "i": RGB(hex: "#dff3ff"),
    ]

    // People
    static let kid = [" rrr ", " fff ", "bbbbb", "fbbbf", " bbb ", " k k ", " k k "]
    static let kidThrow = [" rrr f", " fffb ", "bbbb  ", "fbbb  ", " bbb  ", " k k  ", " k k  "]
    static let kid2 = [" ggg ", " fff ", "ooooo", "fooof", " ooo ", " k k ", " k k "]
    static let kid2Throw = ["f ggg ", " offf ", "  oooo", "  ooof", "  ooo ", "  k k ", "  k k "]
    static let snowman = [" kkk ", "kkkkk", " www ", " wkw ", " woo ", "rrrrr", "wwwww", "wwkww", "wwwww", " www "]

    // The nativity: a stable with Mary, Joseph and the child in the manger
    static let stable = [
        "        dd        ",
        "      dddddd      ",
        "    dddddddddd    ",
        "  dddddddddddddd  ",
        " dddddddddddddddd ",
        " t              t ",
        " t  n        t  t ",
        " t nfn  yy  tft t ",
        " t nnn yccy ttt t ",
        " t nnn YYYY ttt t ",
        " t nnn t  t ttt t ",
    ]
    static let star = ["   y   ", "   y   ", " y c y ", "  ycy  ", "yycccyy", "  ycy  ", " y c y ", "   y   ", "   y   "]
    static let wiseMan = [" yyy ", " fff ", " hhh ", "hhhhh", "hyyhh", "hhhhh", " hhh ", " k k "]
    static let camel = ["       uu ", "  uu   uf ", " uuuu  uu ", "uuuuuuuu  ", "uuuuuuuu  ", "u u  u u  ", "u u  u u  "]
    static let shepherd = [" ttt  t", " fff  t", " ccc  t", "cccccft", " ccc  t", " ccc  t", " k k  t"]
    static let sheep = [" wwww  ", "wwwwwkk", "wwwwwk ", " k  k  "]

    // Beach
    static let umbrella = ["     r     ", "   rrwrr   ", "  rrrwwrrr ", " rrrwwwwrrr", "rrrwwwwwrrr", "     s     ", "     s     ", "     s     ", "     s     ", "     s     "]
    static let chair = ["u       ", "bu      ", " bu     ", "  bbbbbb", "  u    u", " u    u "]
    static let crab = ["r     r", "rr   rr", " rrrrr ", "rrkrkrr", " r r r "]
    static let crabStep = ["r     r", "rr   rr", " rrrrr ", "rrkrkrr", "r r r r"]
    static let gullUp = ["w   w", " w w ", "  w  "]
    static let gullDown = ["  w  ", " www ", "w   w"]
    static let ball = [" rw ", "rwwy", "bwyy", " by "]

    // Autumn and harvest
    static let leaf = ["ll ", "lll", " ll"]
    static let maple = ["  l  ", "l l l", "lllll", " lll ", "  l  "]
    static let acorn = [" dd ", "dddd", " uu ", " uu "]
    static let pumpkin = ["    gg   ", "  oooooo ", " ooOooOoo", "oyyoOoyyo", "ooooyoooo", "oyoyoyoyo", " oyyyyyo ", "  ooOoo  "]
    static let pumpkinPlain = ["   gg  ", " ooooo ", "ooOoOoo", "ooOoOoo", "ooOoOoo", " ooooo "]
    static let turkey = [" r o y   ", "royoyr   ", "rotttorr ", " tttttff ", " ttttt r ", " ttttt   ", "  y y    "]
    static let hay = ["yyyyyyy", "yYyyyYy", "yyyYyyy", "yYyyyYy", "yyyyyyy"]
    static let corn = [" y ", "yYy", "yyy", "gYg", "gyg", " g "]

    // Spring and Easter
    static let petal = ["p ", "pp"]
    static let butterflyOpen = ["h   h", "hhkhh", "h   h"]
    static let butterflyShut = [" h h ", " hkh ", " h h "]
    static let egg = [" ee ", "eeee", "xexe", "eeee", "xxxx", "eeee", " ee "]
    static let bunny = ["  w  w ", "  p  p ", "  w  w ", " wwwww ", "wwkwkww", "wwwpwww", " wwwww ", "wwwwwww", "ww   ww"]
    static let bunnyHop = ["    w w", "    p p", "    w w", " wwwwww", "wwwwwkw", "wwwwww ", " w   w "]
    static let basket = ["  tttt  ", " t    t ", "tpyGbpyt", "tttttttt", " tutut  ", " tttttt "]
    static let bird = [" bb ", "bbkb", "bbby", " bb "]

    // Night and Halloween
    static let batUp = ["k       k", "kk  k  kk", "kkkkkkkkk", " kk k kk "]
    static let batDown = ["   k k   ", " kkkkkkk ", "kkkkkkkkk", "k  k k  k"]
    static let candyCorn = [" w ", " o ", "ooo", "yyy"]

    // Parties
    static let cake = ["  r   b   r  ", "  r   b   r  ", " wwwwwwwwwww ", " wpwwpwwpwwp ", " ppppppppppp ", "wwwwwwwwwwwww", "wrwwywwbwwrww", "ppppppppppppp", "ppppppppppppp", "ttttttttttttt"]
    static let balloon = [" hhh ", "hwhhh", "hhhhh", " hhh ", "  h  ", "  s  ", "  s  ", "  s  "]
    static let gift = ["  y y  ", "   y   ", "hhhyhhh", "yyyyyyy", "hhhyhhh", "hhhyhhh", "hhhyhhh"]
    static let hat = ["  y  ", "  h  ", " hwh ", " hhh ", "hwhwh"]
    static let heart = ["hh hh", "hhhhh", " hhh ", "  h  "]
    static let sparkle = [" h ", "hhh", " h "]
    static let glass = ["y   y", "yyyyy", " yyy ", "  c  ", "  c  ", " ccc "]

    // St Patrick's Day
    static let clover = [" G G ", "GGGGG", " GGG ", "  g  ", "  g  "]
    static let pot = ["  yyyyy  ", " yyyyyyy ", "kkkkkkkkk", " kkkkkkk ", " kkkkkkk ", " kkkkkkk ", "  kkkkk  "]
    static let coin = [" y ", "yYy", " y "]

    // Flags and lights
    static let dragonHead = ["  y   y ", " rrrrrr ", "rrrrkrry", "rrrrrrrr", " rryyrww", "  y  y  "]
    static let lantern = ["  y  ", " rrr ", "ryryr", "rrrrr", "ryryr", " rrr ", "  y  ", "  y  "]
    static let cracker = ["y", "r", "r", "r", "y"]
    static let canada = ["s         ", "srrwwwwwrr", "srrwwrwwrr", "srrwrrrwrr", "srrwwrwwrr", "srrwwwwwrr", "s         ", "s         ", "s         ", "s         "]
    static let stripes = ["s         ", "snnnnrrrrr", "snwnnwwwww", "snnnnrrrrr", "swwwwwwwww", "srrrrrrrrr", "s         ", "s         ", "s         ", "s         "]
    static let diya = ["uuuuu", " uuu "]
    static let menorah = [
        "w w w w w w w w w",
        "y y y y y y y y y",
        "y y y yyyyy y y y",
        "y y yyyyyyyyy y y",
        "y yyyyyyyyyyyyy y",
        "yyyyyyyyyyyyyyyyy",
        "        y        ",
        "      yyyyy      ",
    ]
    static let dreidel = ["  s  ", " bbb ", "bbwbb", " bbb ", "  b  "]

    // More days
    static let mum = [" ddd ", " fff ", "ppppp", "fpppf", " ppp ", " ppp ", "ppppp", " k k "]
    static let dad = [" kkk ", " fff ", "nnnnn", "fnnnf", " nnn ", " sss ", " s s ", " k k "]
    static let dadThrow = [" kkk f", " fffn ", "nnnn  ", "fnnn  ", " nnn  ", " sss  ", " s s  ", " k k  "]
    static let table = ["  oo  yy   ", " oooo yyy g", "wwwwwwwwwww", " t       t ", " t       t "]
    static let sled = ["  rrr   ", "  fff   ", " bbbbb  ", "ttttttts", " s    s "]
    static let leprechaun = ["  ggg  ", "  gyg  ", " ggggg ", "  fkf  ", "  ooo  ", " ggggg ", "f ggg f", "  g g  ", "  k k  "]
    static let leprechaunRun = ["  ggg  ", "  gyg  ", " ggggg ", "  fkf  ", "  ooo  ", "fggggg ", "  gggf ", " g   g ", "k     k"]
    static let poppyPetal = ["l ", "ll"]
    static let crown = ["y  y  y", "yryyyby", "yyyyyyy", "YYYYYYY"]
    static let pinata = ["   y   ", "  ypy  ", "bypGpyb", "  ypy  ", "   y   ", "  r b  ", "  r b  "]
    static let sombrero = ["   rr   ", "   yy   ", "  yyyy  ", "yyrGryyy", " yyyyyy "]
    static let maraca = [" rr ", "ryyr", " rr ", " t  ", " t  "]
    static let grill = [" kkkkk ", "kkkkkkk", " kkkkk ", "  s s  ", "  s s  ", " s   s "]
    static let hotAir = ["   hhhhh   ", "  hhwhwhh  ", " hhhwhwhhh ", "hhhhwhwhhhh", "hhhhwhwhhhh", " hhhwhwhhh ", "  hhwhwhh  ", "   s   s   ", "    s s    ", "    ttt    ", "    ttt    "]
    static let anchor = ["  ss  ", "  ss  ", " ssss ", "  ss  ", "s ss s", "ssssss", " ssss "]
    static let barrel = [" ttt ", "sssss", "ttttt", "ttttt", "sssss", " ttt "]
    static let tag = [" hhhh", "hkhhh", " hhhh"]
    static let bag = [" s s ", " s s ", "hhhhh", "hhhhh", "hwwwh", "hhhhh"]
    static let cart = ["s       ", "ssssssss", " srbygs ", " ssssss ", "  ssss  ", "  k  k  "]
    static let gooseUp = ["s   s  ", " s s   ", "  tttkw"]
    static let gooseDown = ["  tttkw", " s s   ", "s   s  "]
    static let dolphin = ["    mm    ", "  mmmmmm  ", "m mmmmmkmm", "mmmiiiii  ", " m        "]
    static let kite = ["   r   ", "  rrr  ", " rryrr ", "rryyyrr", " rryrr ", "  rrr  ", "   r   "]

    /// Bright colours for confetti, balloons, lights and fireworks.
    static let party: [RGB] = ["#e8362a", "#ffd24a", "#6fd62a", "#4fc3ff", "#b98cff", "#ff8fd0"].map { RGB(hex: $0) }
    static let leaves: [RGB] = ["#e8622a", "#ffb347", "#c0392b", "#f2c94c", "#8a5a2b"].map { RGB(hex: $0) }
    static let eggs: [RGB] = ["#ff8fb8", "#a8e6cf", "#fff2a8", "#b9a6ea", "#9fe8ff", "#ffb347"].map { RGB(hex: $0) }
    static let hearts: [RGB] = ["#ff5f8f", "#ff8fb8", "#e8362a"].map { RGB(hex: $0) }
    static let blooms: [RGB] = ["#ff8fb8", "#ffd24a", "#ffffff", "#b98cff", "#ff5f5f", "#ffb347"].map { RGB(hex: $0) }
    static let robes: [RGB] = ["#9b5de5", "#e8362a", "#2f9f4e"].map { RGB(hex: $0) }
    static let snow: [RGB] = ["#ffffff", "#dff3ff"].map { RGB(hex: $0) }
}
