import Foundation

public struct AppTheme: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let gradientStart: String
    public let gradientEnd: String
    public let actionBar: String
    public let tabBar: String
    public let accent: String
    public let timerText: String
    public let isLightTheme: Bool
    public let isDarkerTheme: Bool
    public let isSystemAdaptive: Bool
    public let chartAllTimes: String
    public let chartBestTimes: String
    public let chartExtra1: String
    public let chartExtra2: String
    public let chartGrid: String
    public let chartAxis: String
    public let chartText: String
    public let listBackground: String
    public let cardBackground: String
    public let cardBackgroundAlt: String
    public let cardBackgroundFaded: String
    public let cardDivider: String
    public let cardText: String
    public let cardTextFaded: String
    public let itemListBackground: String
    public let itemListBackgroundSelected: String
    public let itemListText: String
    public let itemListTextAction: String
    public let tabIconFaded: String

    public init(
        id: String,
        name: String,
        gradientStart: String,
        gradientEnd: String,
        actionBar: String,
        tabBar: String,
        accent: String = "#FFD740",
        isLightTheme: Bool = false,
        isDarkerTheme: Bool = false,
        isSystemAdaptive: Bool = false,
        chartBestTimes: String? = nil,
        chartExtra1: String? = nil,
        chartExtra2: String? = nil,
        chartGrid: String? = nil,
        itemListTextAction: String? = nil,
        listBackground: String? = nil
    ) {
        self.id = id
        self.name = name
        self.gradientStart = gradientStart
        self.gradientEnd = gradientEnd
        self.actionBar = actionBar
        self.tabBar = tabBar
        self.accent = accent
        self.isLightTheme = isLightTheme
        self.isDarkerTheme = isDarkerTheme
        self.isSystemAdaptive = isSystemAdaptive

        if isLightTheme {
            self.timerText = "#161616"
            self.chartAllTimes = "#1F1F1F"
            self.chartGrid = chartGrid ?? "#6E2B2B2B"
            self.chartAxis = "#AE2B2B2B"
            self.chartText = "#C91F1F1F"
            self.tabIconFaded = "#5C1A1A1A"
        } else {
            self.timerText = "#FFFFFF"
            self.chartAllTimes = "#FFFFFF"
            self.chartGrid = chartGrid ?? "#FFFF8D"
            self.chartAxis = "#FFFFFF"
            self.chartText = "#FFFFFF"
            self.tabIconFaded = "#B4FFFFFF"
        }

        self.chartBestTimes = chartBestTimes ?? "#FFEA00"
        self.chartExtra1 = chartExtra1 ?? "#F44336"
        self.chartExtra2 = chartExtra2 ?? "#8BC34A"

        if isDarkerTheme {
            self.listBackground = listBackground ?? "#000000"
            self.cardBackground = "#1F1F1F"
            self.cardBackgroundAlt = "#171717"
            self.cardBackgroundFaded = "#171717"
            self.cardDivider = "#0D0D0D"
            self.cardText = "#E6FFFFFF"
            self.cardTextFaded = "#99FFFFFF"
            self.itemListBackground = "#1F1F1F"
            self.itemListBackgroundSelected = "#4D4D4D"
            self.itemListText = "#E6FFFFFF"
            self.itemListTextAction = itemListTextAction ?? "#FFE57F"
        } else {
            self.listBackground = listBackground ?? "#EEEEEE"
            self.cardBackground = "#FFFFFF"
            self.cardBackgroundAlt = "#F5F5F5"
            self.cardBackgroundFaded = "#F0F0F0"
            self.cardDivider = "#E6E6E6"
            self.cardText = "#D9000000"
            self.cardTextFaded = "#74000000"
            self.itemListBackground = "#FFFFFF"
            self.itemListBackgroundSelected = "#EEEEEE"
            self.itemListText = "#DE000000"
            self.itemListTextAction = itemListTextAction ?? "#2962FF"
        }
    }

    public static let defaultThemeId = "system"

    /// Adaptive iOS system theme plus all 24 classic Twisty Timer themes.
    public static let allThemes: [AppTheme] = [
        AppTheme(id: "system", name: "System (Auto)",
                 gradientStart: "#F2F2F7", gradientEnd: "#F2F2F7",
                 actionBar: "#FFFFFF", tabBar: "#FFFFFF", accent: "#007AFF",
                 isLightTheme: true, isSystemAdaptive: true,
                 chartBestTimes: "#FF9500", chartExtra1: "#FF3B30", chartExtra2: "#34C759",
                 itemListTextAction: "#007AFF", listBackground: "#F2F2F7"),
        AppTheme(id: "indigo", name: "Hazy Blues",
                 gradientStart: "#1959FF", gradientEnd: "#3B12FF",
                 actionBar: "#0045F6", tabBar: "#2900EF", accent: "#FFD740"),
        AppTheme(id: "green", name: "What... Green?",
                 gradientStart: "#6CF63E", gradientEnd: "#15FF8E",
                 actionBar: "#78F74E", tabBar: "#00F27D", accent: "#FF3415",
                 isLightTheme: true, chartExtra2: "#E040FB"),
        AppTheme(id: "spotty_guy", name: "Spotty Guy",
                 gradientStart: "#0D0D0D", gradientEnd: "#0D0D0D",
                 actionBar: "#171717", tabBar: "#171717", accent: "#1DB954",
                 isDarkerTheme: true, chartGrid: "#4EE784", itemListTextAction: "#1DB954",
                 listBackground: "#000000"),
        AppTheme(id: "black", name: "Simply Black",
                 gradientStart: "#000000", gradientEnd: "#000000",
                 actionBar: "#000000", tabBar: "#000000", accent: "#FFD740",
                 isDarkerTheme: true, listBackground: "#000000"),
        AppTheme(id: "white", name: "Simply White",
                 gradientStart: "#FFFFFF", gradientEnd: "#FFFFFF",
                 actionBar: "#FFFEFF", tabBar: "#FFFFFF", accent: "#FF5252",
                 isLightTheme: true),
        AppTheme(id: "yellow", name: "Notably Yellow",
                 gradientStart: "#FFEB7E", gradientEnd: "#FFFD69",
                 actionBar: "#FFEE8F", tabBar: "#FFFD7A", accent: "#FF80AB",
                 isLightTheme: true, chartBestTimes: "#304FFE", chartExtra2: "#B388FF"),
        AppTheme(id: "bluy_gray", name: "Bluy Gray",
                 gradientStart: "#607D8B", gradientEnd: "#455A64",
                 actionBar: "#678695", tabBar: "#3E515A", accent: "#FFD740"),
        AppTheme(id: "turtly_sea", name: "Turtly Sea",
                 gradientStart: "#B2F9FF", gradientEnd: "#EFEBBE",
                 actionBar: "#D4FCFF", tabBar: "#E8E3A3", accent: "#FF5252",
                 isLightTheme: true),
        AppTheme(id: "pixie_falls", name: "Pixie Falls",
                 gradientStart: "#FCD6E3", gradientEnd: "#AAF0ED",
                 actionBar: "#FDE6EE", tabBar: "#8DEBE7", accent: "#FF5252",
                 isLightTheme: true),
        AppTheme(id: "red", name: "Oof Hot",
                 gradientStart: "#FBB74C", gradientEnd: "#FF5656",
                 actionBar: "#FCC46D", tabBar: "#FF5656", accent: "#56FF56",
                 isLightTheme: true),
        AppTheme(id: "wandering_dusk", name: "Wandy Dusk",
                 gradientStart: "#8E78FF", gradientEnd: "#FC7D7B",
                 actionBar: "#8067FF", tabBar: "#FB5C5A", accent: "#7BFC83"),
        AppTheme(id: "dawn", name: "Relaxing Dawn",
                 gradientStart: "#FCCB90", gradientEnd: "#D57EEB",
                 actionBar: "#FDDAB1", tabBar: "#D06FE9", accent: "#EBE07E",
                 isLightTheme: true, chartBestTimes: "#304FFE", chartExtra2: "#B388FF"),
        AppTheme(id: "deeppurple", name: "Quite Purply",
                 gradientStart: "#ED1E79", gradientEnd: "#662D8C",
                 actionBar: "#D81169", tabBar: "#5D297F", accent: "#FFC400"),
        AppTheme(id: "blue", name: "Even Purplier",
                 gradientStart: "#920EE6", gradientEnd: "#6304E9",
                 actionBar: "#9B14F1", tabBar: "#5503C8", accent: "#FFC107"),
        AppTheme(id: "purple", name: "Definitely Purple",
                 gradientStart: "#673AB7", gradientEnd: "#512DA8",
                 actionBar: "#6E40C2", tabBar: "#4B299B", accent: "#FFC400"),
        AppTheme(id: "orange", name: "Tantalizing Torange",
                 gradientStart: "#ED1C24", gradientEnd: "#FF6219",
                 actionBar: "#D61119", tabBar: "#E54900", accent: "#19C2FF",
                 chartExtra1: "#303F9F"),
        AppTheme(id: "pink", name: "Pinky Promises",
                 gradientStart: "#FF577E", gradientEnd: "#FD61C0",
                 actionBar: "#FF678A", tabBar: "#FD50B9", accent: "#C1FD61"),
        AppTheme(id: "brown", name: "Delicious Brownie",
                 gradientStart: "#5C3C30", gradientEnd: "#422A24",
                 actionBar: "#724B3C", tabBar: "#37231E", accent: "#FFD740"),
        AppTheme(id: "teal", name: "Earthy Teal",
                 gradientStart: "#18FF97", gradientEnd: "#24F594",
                 actionBar: "#29FF9F", tabBar: "#0BEC84", accent: "#F53F24",
                 isLightTheme: true, chartExtra2: "#E040FB"),
        AppTheme(id: "light_green", name: "Greeny Gorilla",
                 gradientStart: "#A8FF78", gradientEnd: "#78FFD6",
                 actionBar: "#BBFF96", tabBar: "#93FFB9", accent: "#FF8F78",
                 isLightTheme: true, chartExtra2: "#E040FB"),
        AppTheme(id: "light_blue", name: "Lightly Skyish",
                 gradientStart: "#3AFAFA", gradientEnd: "#42F7CD",
                 actionBar: "#5BFBFB", tabBar: "#31F7C9", accent: "#F76642",
                 isLightTheme: true),
        AppTheme(id: "cyan", name: "Cyanic Teal",
                 gradientStart: "#00FFA1", gradientEnd: "#00FFFF",
                 actionBar: "#55FFC0", tabBar: "#66FFFF", accent: "#FF4000",
                 isLightTheme: true, chartExtra2: "#E040FB"),
        AppTheme(id: "bluegray", name: "Icy Hills",
                 gradientStart: "#FFFEFF", gradientEnd: "#D7FFFE",
                 actionBar: "#FFFEFF", tabBar: "#E8FFFE", accent: "#FF5252",
                 isLightTheme: true),
        AppTheme(id: "white_green", name: "Greeny Everest",
                 gradientStart: "#C6FFBD", gradientEnd: "#FFFFFF",
                 actionBar: "#D5FFCE", tabBar: "#F2FFF0", accent: "#FF5252",
                 isLightTheme: true, chartExtra2: "#B388FF")
    ]

    public static func theme(withId id: String) -> AppTheme {
        allThemes.first(where: { $0.id == id }) ?? allThemes[0]
    }
}

public struct TimerTextStyle: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    /// Nil means use the active theme's `timerText` color.
    public let hexColor: String?

    public init(id: String, name: String, hexColor: String?) {
        self.id = id
        self.name = name
        self.hexColor = hexColor
    }

    public static let allStyles: [TimerTextStyle] = [
        TimerTextStyle(id: "default", name: "Default", hexColor: nil),
        TimerTextStyle(id: "pessoa", name: "Pessoa", hexColor: "#FF1744"),
        TimerTextStyle(id: "lou", name: "Lou", hexColor: "#FF2A9F"),
        TimerTextStyle(id: "burgess", name: "Burgess", hexColor: "#FF4500"),
        TimerTextStyle(id: "bowie", name: "Bowie", hexColor: "#E86E60"),
        TimerTextStyle(id: "brie", name: "Brie", hexColor: "#FFD4F9"),
        TimerTextStyle(id: "matsson", name: "Matsson", hexColor: "#651FFF"),
        TimerTextStyle(id: "isakov", name: "Isakov", hexColor: "#2962FF"),
        TimerTextStyle(id: "adams", name: "Adams", hexColor: "#54FFFF"),
        TimerTextStyle(id: "irwin", name: "Irwin", hexColor: "#006B21"),
        TimerTextStyle(id: "tarkovsky", name: "Tarkovsky", hexColor: "#00E676"),
        TimerTextStyle(id: "ebert", name: "Ebert", hexColor: "#82FFB3"),
        TimerTextStyle(id: "tolkien", name: "Tolkien", hexColor: "#FFFF4C"),
        TimerTextStyle(id: "asimov", name: "Asimov", hexColor: "#FFFDBB"),
        TimerTextStyle(id: "kubrick", name: "Kubrick", hexColor: "#BDBDBD")
    ]

    public static func style(withId id: String) -> TimerTextStyle {
        allStyles.first(where: { $0.id == id }) ?? allStyles[0]
    }
}
