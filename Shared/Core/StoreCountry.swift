/// EU rules treat an app that works out fertile days as a medical device, so people whose App Store is there get Cyclamen without them.
/// Iceland, Liechtenstein, Norway and Switzerland follow the same rules.
enum StoreCountry {
    private static let withoutFertileWindow = Set("""
        AUT AT BEL BE BGR BG HRV HR CYP CY CZE CZ DNK DK EST EE FIN FI FRA FR DEU DE GRC GR HUN HU IRL IE ITA IT LVA LV LTU LT LUX LU \
        MLT MT NLD NL POL PL PRT PT ROU RO SVK SK SVN SI ESP ES SWE SE ISL IS LIE LI NOR NO CHE CH
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    /// Takes the three letters the App Store uses, or the two letters of an iPhone's region.
    static func hidesFertileWindow(_ code: String) -> Bool { withoutFertileWindow.contains(code) }
}
