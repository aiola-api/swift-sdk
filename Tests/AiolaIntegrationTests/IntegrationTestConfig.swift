import Foundation
import Aiola

/// Shared configuration for integration tests
/// Simply paste your API key into the apiKey variable below
struct IntegrationTestConfig {
    static let apiKey = ""
    
    // Development environment URLs - using default values from Configuration
    static let baseURL = Configuration.defaultBaseURL
    static let authBaseURL = Configuration.defaultAuthBaseURL
    static let workflowID = Configuration.defaultWorkflowID
}
