public struct Preset: Identifiable, Sendable {
    public let id: String
    public let nameKey: Key
    public let domains: [String]
}

public enum Presets {
    public static let all: [Preset] = [
        Preset(id: "social", nameKey: .presetSocial, domains: [
            "instagram.com", "facebook.com", "x.com", "twitter.com", "tiktok.com",
            "reddit.com", "snapchat.com", "threads.net", "linkedin.com",
        ]),
        Preset(id: "video", nameKey: .presetVideo, domains: [
            "youtube.com", "youtu.be", "twitch.tv", "netflix.com", "primevideo.com",
            "disneyplus.com", "kick.com",
        ]),
        Preset(id: "news", nameKey: .presetNews, domains: [
            "news.google.com", "hurriyet.com.tr", "sozcu.com.tr", "milliyet.com.tr",
            "sabah.com.tr", "ntv.com.tr", "bbc.com", "cnn.com", "nytimes.com", "theguardian.com",
        ]),
        Preset(id: "forums", nameKey: .presetForums, domains: [
            "eksisozluk.com", "news.ycombinator.com", "donanimhaber.com", "technopat.net",
        ]),
    ]
}
