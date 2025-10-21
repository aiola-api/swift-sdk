public enum Configuration {
    public static let defaultBaseURL = "https://apis.aiola.ai"
    public static let defaultAuthBaseURL = "https://auth.aiola.ai"
    public static let defaultHTTPTimeout: TimeInterval = 150
    public static let defaultWorkflowID = "2c78fcf1-9265-408f-b8c3-d9d7e7ebc1bc"
    public static let defaultHeaders: [String: String] = [
        "User-Agent": "@aiola/aiola-swift"
    ]
}
