import Foundation

enum RequestPolicy {
    static let timeout: TimeInterval = 15

    static func fresh(_ baseRequest: URLRequest) -> URLRequest {
        var outgoingRequest = baseRequest
        outgoingRequest.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        outgoingRequest.setValue("no-cache, no-store, max-age=0", forHTTPHeaderField: "Cache-Control")
        outgoingRequest.setValue("no-cache", forHTTPHeaderField: "Pragma")
        return outgoingRequest
    }

    static func configuration() -> URLSessionConfiguration {
        let sessionSettings = URLSessionConfiguration.ephemeral
        sessionSettings.urlCache = nil
        sessionSettings.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        sessionSettings.timeoutIntervalForRequest = timeout
        sessionSettings.timeoutIntervalForResource = timeout
        sessionSettings.waitsForConnectivity = false
        return sessionSettings
    }
}

protocol EntryFetching: Sendable {
    func fetch(_ parameters: EntryParameters) async throws -> SavedEntry?
}

enum EntryRequestError: Error {
    case unexpectedResponse
}

final class EntryTransport: NSObject, URLSessionDataDelegate {
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, willCacheResponse proposedResponse: CachedURLResponse, completionHandler: @escaping (CachedURLResponse?) -> Void) {
        completionHandler(nil)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        guard request.url?.scheme?.lowercased() == "https" else { completionHandler(nil); return }
        completionHandler(RequestPolicy.fresh(request))
    }
}

struct EntryClient: EntryFetching {
    private let session: URLSession

    init(session: URLSession? = nil) {
        self.session = session ?? URLSession(configuration: RequestPolicy.configuration(), delegate: EntryTransport(), delegateQueue: nil)
    }

    static func request(for parameters: EntryParameters) -> URLRequest {
        var endpointParts = URLComponents(string: "https://orbiva-galaxybuilder.top/small-text.php")!
        endpointParts.percentEncodedQuery = "token=" + parameters.encodedQueryValue
        var outgoingRequest = URLRequest(url: endpointParts.url!, timeoutInterval: RequestPolicy.timeout)
        outgoingRequest.httpMethod = "GET"
        return RequestPolicy.fresh(outgoingRequest)
    }

    func fetch(_ parameters: EntryParameters) async throws -> SavedEntry? {
        let (responseData, serverResponse) = try await session.data(for: Self.request(for: parameters))
        guard let httpResponse = serverResponse as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
            throw EntryRequestError.unexpectedResponse
        }
        return SavedEntry.parse(responseData)
    }
}
