public struct Preset: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let domains: [String]
}

public enum Presets {
    public static let all: [Preset] = [
        Preset(id: "social", name: "Sosyal medya", domains: [
            "instagram.com", "facebook.com", "x.com", "twitter.com", "tiktok.com",
            "reddit.com", "snapchat.com", "threads.net", "linkedin.com",
        ]),
        Preset(id: "video", name: "Video", domains: [
            "youtube.com", "youtu.be", "twitch.tv", "netflix.com", "primevideo.com",
            "disneyplus.com", "kick.com",
        ]),
        Preset(id: "news", name: "Haber", domains: [
            "news.google.com", "hurriyet.com.tr", "sozcu.com.tr", "milliyet.com.tr",
            "sabah.com.tr", "ntv.com.tr", "bbc.com", "cnn.com",
        ]),
        Preset(id: "forums", name: "Forum", domains: [
            "eksisozluk.com", "news.ycombinator.com", "donanimhaber.com", "technopat.net",
        ]),
    ]
}
