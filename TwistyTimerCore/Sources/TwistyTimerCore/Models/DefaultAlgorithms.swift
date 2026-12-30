import Foundation

public enum DefaultAlgorithms {
    public static let pllCaseOrder: [String] = [
        "H", "Ua", "Ub", "Z", "Aa", "Ab", "E", "F", "Ga", "Gb", "Gc", "Gd", "Ja", "Jb", "Na", "Nb", "Ra", "Rb", "T", "V", "Y"
    ]

    public static let ollCaseOrder: [String] = (1...57).map { String(format: "OLL %02d", $0) }

    public static let referenceStatesOLL: [String] = [
        "XNYNXYNNNYYNYNYYNNNYXNYNX",
        "XNYYXYNNNNYNYNYYNNNNXNYYX",
        "XYYNXNNNNYYNYNYNYNNNXNYYX",
        "XNYYXYNNNNYNYNYNNNYNXYYNX",
        "XYYNXNNNNYYNYYNYNYYNXNNNX",
        "XNNNXYNYYNYNYYNNNNNYXYYNX",
        "XYNNXNNYNYNYYNYNYNNNXNYYX",
        "XNNYXYNYNNYNYYNNNNYNXYYNX",
        "XNYNXYNNYNNYYNYNNYNYXYNNX",
        "XYYNXNNNYNNYYNYYNYNNXNNYX",
        "XYYNXNNNNYYNYYNNYYNNXNNYX",
        "XNYNXYNNYNYNYYNNNYNYXYNNX",
        "XYYNXNNNNYNYYYNNYNNNXNYYX",
        "XNYYXYNNNNNYYYNNNNYNXYYNX",
        "XYYNXNNNNYNYYYNYNNYNXNYNX",
        "XNYNXYNNYNNYYYNNNNNYXYYNX",
        "XNYYXNYNNNYNYNYYNNYNXNYNX",
        "XNYNXNYNYNYNYNYNNNNNXYYYX",
        "XNYNXNYNYNYNYNYYNNNYXNYNX",
        "XNYNXNYNYNYNYNYNYNYNXNYNX",
        "XNNNXYNYNYNYYYNYNYNYXNNNX",
        "XNNYXYNYNNNYYYNYNYNNXNNYX",
        "XNNNXNYYYNNYYYNNNYNNXYNYX",
        "XYNNXNNYYNNYYYNNNYYNXYNNX",
        "XNNNXNYYNYNYYYNNNYYNXYNNX",
        "XNNYXNYYNNNYYYNNNYNYXYNNX",
        "XYNNXNNYNYNYYYNNYYNNXNNYX",
        "XNNNXNYYYNNYYNYNYNYNXNYNX",
        "XNYNXNYNYNNYYNYYNYNYXNNNX",
        "XNYNXNYNYNYNYYNYNYNYXNNNX",
        "XYNNXNNYYNYNYYNNNNYNXYYNX",
        "XYYNXNNNYNYNYYNNNYYNXYNNX",
        "XYYNXNNNYNNYYYNNNNYNXYYNX",
        "XNYNXNYNYNNYYYNYNNNYXNYNX",
        "XNYNXNYNNYYNYYNNNYYNXYNNX",
        "XNYNXNYNNYNYYNYNNYYNXYNNX",
        "XNNNXNYYNYNYYNYNNNYNXYYNX",
        "XYNNXNNYYNNYYNYNYNNYXNYNX",
        "XNNYXNYYNNYNYNYYNYYNXNNNX",
        "XNNNXYNYYNYNYNYNYYNNXNNYX",
        "XNYNXNYNYNYNYYNNNYNNXYNYX",
        "XNYNXNYNYNNYYNYNNYNNXYNYX",
        "XNYNXNYNNYNYYNYNYYNYXNNNX",
        "XNYNXYNNYNYNYYNYNYYNXNNNX",
        "XNYNXYNNYNNYYYNYNNYNXNYNX",
        "XNNNXNYYNYYNYNYNYYNYXNNNX",
        "XYNNXNNYNYYNYYNNNNNYXYYNX",
        "XNNYXYNYNNNYYNYYNNNNXNYYX",
        "XYYNXNNNNYNYYNYNNYNYXYNNX",
        "XNYYXYNNNNYNYYNYNYNNXNNYX",
        "XNYYXYNNNNNYYYNYNNNNXNYYX",
        "XYNNXNNYNYYNYNYNNYNYXYNNX",
        "XNYNXYNNNYYNYYNYNYNYXNNNX",
        "XNNNXYNYNYYNYYNYNNNYXNYNX",
        "XNNNXYNYNYYNYNYYNYNYXNNNX",
        "XNYNXYNNNYNYYYNYNNNYXNYNX",
        "XNYNXNYNYNNYYYNNYNYNXNYNX",
    ]

    public static let referenceStatesPLL: [String] = [
        "XOROXBYYYGGYYYBBYYYGXRORX",
        "XOBOXBYYYGGYYYOBYYYGXRRRX",
        "XOGOXBYYYGOYYYBBYYYGXRRRX",
        "XOBOXBYYYGOYYYRBYYYGXRGRX",
        "XGOGXOYYYRBYYYGBYYYBXRROX",
        "XOORXBYYYBBYYYGRYYYOXGRGX",
        "XGOBXOYYYOBYYYGRYYYRXGRBX",
        "XGOBXOYYYOGYYYBBYYYGXRRRX",
        "XRBOXGYYYGRYYYGOYYYRXBOBX",
        "XBROXRYYYGOYYYGRYYYBXGBOX",
        "XOGRXBYYYBBYYYRRYYYOXGOGX",
        "XORGXBYYYRBYYYOGYYYRXOGBX",
        "XBOOXRYYYGRYYYGOYYYGXBBRX",
        "XOOGXBYYYRBYYYRBYYYOXRGGX",
        "XOORXBYYYBGYYYBGYYYGXORRX",
        "XROOXGYYYGGYYYBBYYYBXRROX",
        "XOGOXBYYYGBYYYORYYYRXGRBX",
        "XGOBXOYYYOBYYYRBYYYGXRGRX",
        "XOOGXBYYYRGYYYBBYYYOXRRGX",
        "XRGOXGYYYGBYYYOBYYYBXRROX",
        "XRBOXGYYYGOYYYGBYYYBXRROX",
    ]

    public static let ollDefaults: [String: String] = [
        "OLL 01": "R U2 R2' F R F' U2 R' F R F'\nR U B' R B R2 U' R' F R F'\ny R U' R2 D' r U' r' D R2 U R'\nr U R' U R' r2 U' R' U R' r2 U2 r'",
        "OLL 02": "F R U R' U' F' f R U R' U' f'\nF R U R' U' S R U R' U' f'\ny r U r' U2 R U2 R' U2 r U' r'\nF R U r' U' R U R' M' U' F'",
        "OLL 03": "y' f R U R' U' f' U' F R U R' U' F'\nr' R2 U R' U r U2 r' U M'\nr' R U R' F2 R U L' U L M'\ny F U R U' R' F' U F R U R' U' F'",
        "OLL 04": "y' f R U R' U' f' U F R U R' U' F'\nM U' r U2 r' U' R U' R2 r\ny F U R U' R' F' U' F R U R' U' F'\ny2 r R2' U' R U' r' U2 r U' M",
        "OLL 05": "r' U2 R U R' U r\ny2 l' U2 L U L' U l\ny2 R' F2 r U r' F R\nL' U' L2 F' L' F2 U' F'",
        "OLL 06": "r U2 R' U' R U' r'\ny2 l U2 L' U' L U' l'\ny2 R U R2 F R F2 U F\ny' x' D R2 U' R' U R' D' x",
        "OLL 07": "r U R' U R U2 r'\nL' U2 L U2 L F' L' F\nF R' F' R U2 R U2 R'\nr U r' U R U' R' r U' r'",
        "OLL 08": "y2 r' U' R U' R' U2 r\nl' U' L U' L' U2 l\nR U2 R' U2 R' F R F'\nF' L F L' U2 L' U2 L",
        "OLL 09": "y R U R' U' R' F R2 U R' U' F'\ny2 R' U' R U' R' U R' F R F' U R\nr' R2 U2 R' U' R U' R' U' M'\ny' L' U' L U' L F' L' F L' U2 L",
        "OLL 10": "R U R' U R' F R F' R U2 R'\nR U R' y R' F R U' R' F' R\ny2 L' U' L U L F' L2 U' L U F\nR U R' y' r' U r U' r' U' r",
        "OLL 11": "r' R2 U R' U R U2 R' U M'\nM R U R' U R U2 R' U M'\nr U R' U R' F R F' R U2 r'\ny2 r U R' U R' F R F' R U2 r'",
        "OLL 12": "F R U R' U' F' U F R U R' U' F'\ny' r R2' U' R U' R' U2 R U' R r'\ny M U2 R' U' R U' R' U2 R U M'\ny M L' U' L U' L' U2 L U' M'",
        "OLL 13": "r U' r' U' r U r' F' U F\nF U R U' R2 F' R U R U' R'\nF U R U2 R' U' R U R' F'\nr U' r' U' r U r' y' R' U R",
        "OLL 14": "R' F R U R' F' R F U' F'\nR' F R U R' F' R y' R U' R'\nF' U' r' F r2 U r' U' r' F r\nr' U r U r' U' r y R U' R'",
        "OLL 15": "r' U' r R' U' R U r' U r\ny2 l' U' l L' U' L U l' U l\nr' U' M' U' R U r' U r\ny' R' U2 R U R' F U R U' R' F' R",
        "OLL 16": "r U r' R U R' U' r U' r'\nr U M U R' U' r U' r'\ny2 R' F R U R' U' F' R U' R' U2 R\ny2 l U l' L U L' U' l U' l'",
        "OLL 17": "R U R' U R' F R F' U2 R' F R F'\nf R U R' U' f' U' R U R' U' R' F R F'\ny2 F R' F' R2 r' U R U' R' U' M'\ny' F' r U r' U' S r' F r S'",
        "OLL 18": "r U R' U R U2 r2 U' R U' R' U2 r\ny R U2 R2 F R F' U2 M' U R U' r'\ny2 F R U R' d R' U2 R' F R F'\ny2 F R U R' U y' R' U2 R' F R F'",
        "OLL 19": "M U R U R' U' M' R' F R F'\nr' R U R U R' U' r R2' F R F'\nr' U2 R U R' U r2 U2 R' U' R U' r'\nR' U2 F R U R' U' F2 U2 F R",
        "OLL 20": "M U R U R' U' M2 U R U' r'\nr U R' U' M2 U R U' R' U' M'\nM' U M' U M' U M' U' M' U M' U M' U M'\nM' U' R' U' R U M2' U' R' U r",
        "OLL 21": "y R U2 R' U' R U R' U' R U' R'\ny F R U R' U' R U R' U' R U R' U' F'\nR U R' U R U' R' U R U2 R'\nR' U' R U' R' U R U' R' U2 R",
        "OLL 22": "R U2 R2 U' R2 U' R2 U2 R\nf R U R' U' f' F R U R' U' F'\nR' U2 R2 U R2 U R2 U2 R'\nR U2' R2' U' R2 U' R2' U2 R",
        "OLL 23": "R2 D R' U2 R D' R' U2 R'\ny2 R2 D' R U2 R' D R U2 R\ny R U R' U' R U' R' U2 R U' R' U2 R U R'\nR U R' U R U2 R2 U' R U' R' U2 R",
        "OLL 24": "r U R' U' r' F R F'\ny2 l' U' L U R U' r' F\ny' x' R U R' D R U' R' D' x\nr U R' U' L' U R U' x'",
        "OLL 25": "y F' r U R' U' r' F R\nR' F R B' R' F' R B\nF R' F' r U R U' r'\ny2 R U2 R' U' R U R' U' R U R' U' R U' R'",
        "OLL 26": "y R U2 R' U' R U' R'\nR' U' R U' R' U2 R\ny2 L' U' L U' L' U2 L\nR' U L U' R U L'",
        "OLL 27": "R U R' U R U2 R'\ny' R' U2 R U R' U R\nR U' L' U R' U' L\ny L' U2 L U L' U L",
        "OLL 28": "r U R' U' M U R U' R'\ny2 M' U M U2 M' U M\nM U M' U2 M U M'\ny' M' U' M U2 M' U' M",
        "OLL 29": "M U R U R' U' R' F R F' M'\nr2 D' r U r' D r2 U' r' U' r\ny R U R' U' R U' R' F' U' F R U R'\ny2 R' F R F' R U2 R' U' F' U' F",
        "OLL 30": "M U' L' U' L U L F' L' F M'\ny' r' D' r U' r' D r2 U' r' U r U r'\ny2 F R' F R2 U' R' U' R U R' F2\nR2 U R' B' R U' R2 U R B R'",
        "OLL 31": "R' U' F U R U' R' F' R\ny2 S' L' U' L U L F' L' f\ny' F R' F' R U R U R' U' R U' R'\ny S R U R' U' f' U' F",
        "OLL 32": "S R U R' U' R' F R f'\nR U B' U' R' U R B R'\ny2 L U F' U' L' U L F L'\nR d L' d' R' U l U l'",
        "OLL 33": "R U R' U' R' F R F'\nF R U' R' U R U R' F'\ny2 L' U' L U L F' L' F\ny' r' U' r' D' r U r' D r2",
        "OLL 34": "y2 R U R' U' B' R' F R F' B\ny2 R U R2 U' R' F R U R U' F'\nF R U R' U' R' F' r U R U' r'\ny2 R U R' U' y' r' U' R U M'",
        "OLL 35": "R U2 R2' F R F' R U2 R'\nf R U R' U' f' R U R' U R U2 R'\ny' R U2 R' U' R U' R' U2 F R U R' U' F'\nR U2 R' U' y' r' U r U' r' U' r",
        "OLL 36": "y2 L' U' L U' L' U L U L F' L' F\nR' U' R U' R' U R U l U' R' U x\nR' U' R U' R' U R U R y R' F' R\nR U2 r D r' U2 r D' R' r'",
        "OLL 37": "F R U' R' U' R U R' F'\nF R' F' R U R U' R'\nR' F R F' U' F' U F\ny' R U2 R' F R' F' R2 U2 R'",
        "OLL 38": "R U R' U R U' R' U' R' F R F'\nL' U' L F L' U' L U L F' L' U L F' L' F",
        "OLL 39": "y L F' L' U' L U F U' L'\ny' R U R' F' U' F U R U2 R'\ny' R B' R' U' R U B U' R'\nR' r' D' r U' r' D r U R",
        "OLL 40": "y R' F R U R' U' F' U R\nR r D r' U r D' r' U' R'\ny' f R' F' R U R U' R' S'\ny' F R U R' U' F' R U R' U R U2 R'",
        "OLL 41": "y2 R U R' U R U2' R' F R U R' U' F'\nR U' R' U2 R U y R U' R' U' F'\ny' L F' L' F L F' L' F L' U' L U L' U' L\nf R U R' U' f' U' R U R' U R U2 R'",
        "OLL 42": "R' U' R U' R' U2 R F R U R' U' F'\ny R' F R F' R' F R F' R U R' U' R U R'\nL' U L U2 L' U' y' L' U L U F\nR' U R U2 R' U' F' U F U R",
        "OLL 43": "f' L' U' L U f\ny2 F' U' L' U L F\ny R' U' F' U F R\ny2 R' U' F R' F' R U R",
        "OLL 44": "f R U R' U' f'\ny2 F U R U' R' F'\ny2 r U x' R U' R' U x U' r'\ny' L d R U' R' F'",
        "OLL 45": "F R U R' U' F'\ny2 f U R U' R' f'\ny2 F' L' U' L U F\nF R2 D R' U R D' R2 U' F'",
        "OLL 46": "R' U' R' F R F' U R\ny F R U R' y' R' U R U2 R'\ny2 r' F' L' U L U' F r",
        "OLL 47": "F' L' U' L U L' U' L U F\nR' U' R' F R F' R' F R F' U R\nR' U' l' U R U' R' U R U' x' U R\ny2 B' R' U' R U R' U' R U B",
        "OLL 48": "F R U R' U' R U R' U' F'\nR U2 R' U' R U R' U2 R' F R F'",
        "OLL 49": "y2 r U' r2 U r2 U r2 U' r\nl U' l2 U l2 U l2 U' l\nR B' R2 F R2 B R2 F' R\ny2 R' F R' F' R2 U2 B' R B R'",
        "OLL 50": "r' U r2 U' r2' U' r2 U r'\ny2 R' F R2 B' R2 F' R2 B R'\ny' R U2 R' U' R U' R' F R U R' U' F'\ny2 l' U l2 U' l2 U' l2 U l'",
        "OLL 51": "f R U R' U' R U R' U' f'\ny2 F U R U' R' U R U' R' F'\ny' R' U' R' F R F' R U' R' U2 R\ny2 f' L' U' L U L' U' L U f",
        "OLL 52": "R U R' U R d' R U' R' F'\nR' U' R U' R' d R' U R B\nR' U' R U' R' U F' U F R\nR U R' U R U' y R U' R' F'",
        "OLL 53": "r' U' R U' R' U R U' R' U2 r\ny2 l' U' L U' L' U L U' L' U2 l\ny r' U2 R U R' U' R U R' U r\ny' l' U2 L U L' U' L U L' U l",
        "OLL 54": "r U R' U R U' R' U R U2 r'\ny' r U2 R' U' R U R' U' R U' r'\nF' L' U' L U L' U L U' L' U' L F\ny2 F R' F' R U2 F2 L F L' F",
        "OLL 55": "R U2 R2 U' R U' R' U2 F R F'\ny R' F R U R U' R2 F' R2 U' R' U R U R'\nr U2 R2 F R F' U2 r' F R F'\nR' U2 R2 U R' U R U2 y R' F' R",
        "OLL 56": "r U r' U R U' R' U R U' R' r U' r'\nF R U R' U' R F' r U R' U' r'\ny f R U R' U' f' F R U R' U' R U R' U' F'\nr' U' r U' R' U R U' R' U R r' U r",
        "OLL 57": "R U R' U' M' U R U' r'\nM' U M' U M' U2 M U M U M\nR U R' U' r R' U R U' r'\nM' U M' U M' U M' U2 M' U M' U M' U M'",
    ]

    public static let pllDefaults: [String: String] = [
        "H": "M2 U M2 U2 M2 U M2\nM2 U' M2 U2 M2 U' M2\nR2 U2 R U2 R2 U2 R2 U2 R U2 R2\nM2' U' M2' U2' M2' U' M2'",
        "Ua": "R2 U' R' U' R U R U R U' R\ny2 R U' R U R U R U' R' U' R2\nM2 U M' U2 M U M2\ny2 M2 U M U2 M' U M2",
        "Ub": "R' U R' U' R' U' R' U R U R2\ny2 M2 U' M U2 M' U' M2\ny2 R2' U R U R' U' R' U' R' U R'\nM2 U' M' U2 M U' M2",
        "Z": "M2 U M2 U M' U2 M2 U2 M'\ny M2' U' M2' U' M' U2' M2' U2' M'\nM' U' M2' U' M2' U' M' U2' M2'\nR' U' R2 U R U R' U' R U R U' R U' R'",
        "Aa": "R' F R' B2 R F' R' B2 R2\n(x') R' D R' U2 R D' R' U2 R2 (x)\n(x) R' U R' D2 R U' R' D2 R2 (x')\nl' U R' D2 R U' R' D2 R2 (x')",
        "Ab": "R B' R F2 R' B R F2 R2\n(x) R D' R U2 R' D R U2 R2 (x')\n(x') R U' R D2 R' U R D2 R2 (x)\n(y' x) R2 D2 R U R' D2 R U' R (x')",
        "E": "y x' R U' R' D R U R' D' R U R' D R U' R' D' x\nR2 U R' U' y R U R' U' R U R' U' R U R' y' R U' R2\nz U2' R2' F R U R' U' R U R' U' R U R' U' F' R2 U2'\ny x' R U' R' D R U R' u2 R' U R D R' U' R x",
        "F": "R' U R U' R2 F' U' F U R F R' F' R2 U'\nR' U R U' R2 (y') R' U' R U (y x) R U R' U' R2 (x')\nR' U' F' R U R' U' R' F R2 U' R' U' R U R' U R\n(y’) L U F L' U' L U L F' L2 U L U L' U' L U' L'",
        "Ga": "R2 U (R' U R' U') R U' R2 D U' R' U R D'\n(y) R2' u R' U R' U' R u' R2 (y') R' U R\n(y) R2 U R' U R' U' R U' R2 D U' R' U R D'\n(y2) F2' D R' U R' U' R D' F2 L' U L",
        "Gb": "R' U' R y R2 u R' U R U' R u' R2\nR' U' R U D' R2 U R' U R U' R U' R2 D\ny F' U' F R2 u R' U R U' R u' R2\nR' d' F R2 u R' U R U' R u' R2",
        "Gc": "(y) R2' u' R U' R U R' u R2 (y) R U' R'\n(y) R2' u' R U' R U R' u R2 B U' B'\n(y) R2' U' R U' R U R' U R2 D' U R U' R' D\n(y) R2' D' F U' F U F' D R2 B U' B'",
        "Gd": "(y2) R U R' (y') R2 u' R U' R' U R' u R2\n(y2) R U R' F2 D' L U' L' U L' D F2\n(y2) L U2 L' U F' L' U' L U L F U L' U' L' U L\n(y2) l2 U' L2 U' F2 L' U' R U2 L' U l (x')",
        "Ja": "B' U F' U2 B U' B' U2 F B U'\n(y) R' U L' U2 R U' R' U2 R L\n(y') L' U R' U2 L U' L' U2 R L\n(y') L' U R' (z) R2 U R' U' R2 U D (z')",
        "Jb": "R U R' F' R U R' U' R' F R2 U' R' U'\nR U2 R' U' R U2 L' U R' U' r x\nR U2 R' U' R U2 L' U R' U' L\nL' U R U' L U2' R' U R U2' R'",
        "Na": "R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'\nL U' R U2 L' U R' L U' R U2 L' U R'\nz U R' D R2 U' R D' U R' D R2 U' R D' z'\nr' D r U2 r' D r U2 r' D r U2 r' D r U2 r' D r",
        "Nb": "R' U L' U2 R U' L R' U L' U2 R U' L\nR' U R U' R' F' U' F R U R' F R' F' R U' R\nz D' R U' R2 D R' U D' R U' R2 D R' U z'\nz U' R D' R2 U R' D U' R D' R2 U R' D z'",
        "Ra": "(y2) L U2 L' U2 L F' L' U' L U L F L2\n(y') R U R' F' R U2 R' U2 R' F R U R U2 R'\n(y') R U' R' U' R U R D R' U' R D' R' U2 R'\nR U2 R' U2 R B' R' U' R U R B R2 U",
        "Rb": "R' U2 R U2 R' F R U R' U' R' F' R2\nR' U2 R' D' R U' R' D R U R U' R' U' R\ny R2 F R U R U' R' F' R U2 R' U2 R\ny' R U2' R' U2 R' F R2 U' R' U' R U R' F' R U R' U R U2 R'",
        "T": "R U R' U' R' F R2 U' R' U' R U R' F'\nR U R' U' R' F R2 U' R' U F' L' U L\nR2 U R2 U' R2 U' D R2 U' R2 U R2 D'\ny F2 D R2 U' R2 F2 D' L2 U L2 U'",
        "V": "R' U R' d' R' F' R2 U' R' U R' F R F\nR' U R' U' y R' F' R2 U' R' U R' F R F\nz D' R2 D R2' U R' D' R U' R U R' D R U'\nR U2 R' D R U' R U' R U R2 D R' U' R D2",
        "Y": "F R U' R' U' R U R' F' R U R' U' R' F R F'\nF R' F R2 U' R' U' R U R' F' R U R' U' F'\nR2 U' R2 U' R2 U y' R U R' B2 R U' R'\nR2 U' R' U R U' y' x' L' U' R U' R' U' L U",
    ]

    public static func defaultAlgs(subset: AlgSubset, name: String) -> String {
        switch subset {
        case .oll: return ollDefaults[name] ?? ""
        case .pll: return pllDefaults[name] ?? ""
        }
    }

    public static func referenceState(subset: AlgSubset, name: String) -> String {
        switch subset {
        case .oll:
            if let num = Int(name.dropFirst(4)), num >= 1, num <= referenceStatesOLL.count {
                return referenceStatesOLL[num - 1]
            }
        case .pll:
            if let idx = pllCaseOrder.firstIndex(of: name), idx < referenceStatesPLL.count {
                return referenceStatesPLL[idx]
            }
        }
        return String(repeating: "N", count: 25)
    }

    public static var initialAlgorithms: [AlgorithmItem] {
        var items: [AlgorithmItem] = []
        items.reserveCapacity(78)
        for (idx, name) in ollCaseOrder.enumerated() {
            items.append(AlgorithmItem(
                subset: .oll,
                name: name,
                state: referenceStatesOLL[idx],
                algs: ollDefaults[name] ?? "",
                progress: 0
            ))
        }
        for (idx, name) in pllCaseOrder.enumerated() {
            items.append(AlgorithmItem(
                subset: .pll,
                name: name,
                state: referenceStatesPLL[idx],
                algs: pllDefaults[name] ?? "",
                progress: 0
            ))
        }
        return items
    }
}
