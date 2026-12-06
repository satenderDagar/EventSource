//
//  SessionDelegate.swift
//  EventSource
//
//  Copyright © 2023 Firdavs Khaydarov (Recouse). All rights reserved.
//  Licensed under the MIT License.
//

import Foundation
#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

final class SessionDelegate: NSObject, URLSessionDataDelegate {
    enum Event: Sendable {
        case didCompleteWithError(Error?)
        case didReceiveResponse(URLResponse, @Sendable (URLSession.ResponseDisposition) -> Void)
        case didReceiveData(Data)
    }

    private let internalStream = AsyncStream<Event>.makeStream()
    
    private let urlSessionDelegate: URLSessionDelegate?

    var eventStream: AsyncStream<Event> { internalStream.stream }
    
    init(urlSessionDelegate: URLSessionDelegate?) {
        self.urlSessionDelegate = urlSessionDelegate
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        internalStream.continuation.yield(.didCompleteWithError(error))
    }
    
    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @Sendable @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        internalStream.continuation.yield(.didReceiveResponse(response, completionHandler))
    }
    
    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        internalStream.continuation.yield(.didReceiveData(data))
    }
}

extension SessionDelegate: URLSessionDelegate {
    
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        
        guard let delegate = urlSessionDelegate else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        
#if canImport(ObjectiveC)
        let selector = #selector(URLSessionDelegate.urlSession(_:didReceive:completionHandler:))
        if delegate.responds(to: selector) {
            delegate.urlSession?(session, didReceive: challenge, completionHandler: completionHandler)
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
#else
        delegate.urlSession(session, didReceive: challenge, completionHandler: completionHandler)
#endif
    }
}
