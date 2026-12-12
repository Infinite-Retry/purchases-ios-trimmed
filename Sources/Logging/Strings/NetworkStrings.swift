//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  NetworkStrings.swift
//
//  Created by Tina Nguyen on 12/11/20.
//

import Foundation

// swiftlint:disable identifier_name
enum NetworkStrings {

    case api_request_failed_status_code(HTTPStatusCode)
    case api_request_failed_all_retries(httpMethod: String, path: String, retryCount: UInt)
    case creating_json_error(error: String)
    case json_data_received(dataString: String)
    case parsing_json_error(error: Error)
    case blocked_network(url: URL, newHost: String?)
    case missing_dedicated_lane_configuration(laneName: String)

    #if DEBUG
    case api_request_forcing_server_error(HTTPRequest, serverErrorURL: URL)
    case api_request_faking_response(HTTPRequest, statusCode: Int)
    case api_request_forcing_signature_failure(HTTPRequest)
    case api_request_disabling_header_parameter_signature_verification(HTTPRequest)
    case api_request_response_both_fallback_and_load_shedder(HTTPRequest)
    #endif

}

extension NetworkStrings: LogMessage {

    var description: String {
        switch self {
        case let .api_request_failed_status_code(statusCode):
            return "API request failed with status code \(statusCode.rawValue)"

        case let .creating_json_error(error):
            return "Error creating request with body: \(error)"

        case .json_data_received(let dataString):
            return "Data received: \(dataString)"

        case .parsing_json_error(let error):
            return "Error parsing JSON \(error.localizedDescription)"

        case let .blocked_network(url, newHost):
            return "It looks like requests to RevenueCat are being blocked. Context: We're attempting to connect " +
            "to \(url.absoluteString) host: (\(newHost ?? "<unable to resolve>")), " +
            "see: https://rev.cat/dnsBlocking for more info."

        case let .missing_dedicated_lane_configuration(laneName):
            return "No dedicated configuration for '\(laneName)' request lane; " +
            "requests will share the default lane instead."

        case let .api_request_failed_all_retries(httpMethod, path, retryCount):
            return "Request \(httpMethod) \(path) failed all \(retryCount) retries."

        #if DEBUG
        case let .api_request_forcing_server_error(request, serverErrorURL):
            return "Forcing server error for request \(request.description) " +
            "by routing it to \(serverErrorURL.absoluteString)"

        case let .api_request_faking_response(request, statusCode):
            return "Faking response with status code \(statusCode) " +
            "for request \(request.description)"

        case let .api_request_forcing_signature_failure(request):
            return "Returning fake signature verification failure for '\(request.description)'"

        case let .api_request_disabling_header_parameter_signature_verification(request):
            return "Disabling header parameter signature verification for '\(request.description)'"

        case let .api_request_response_both_fallback_and_load_shedder(request):
            return "Request to fallback URL was handled by load shedder, " +
            "which should never happen. Request: '\(request.description)'"
        #endif
        }
    }

    var category: String { return "network" }

}

private extension HTTPRequest {

    var description: String {
        return "\(self.method.httpMethod) '\(self.path.relativePath)'"
    }

}

private extension HTTPClient.ResponseMetadata {

    var description: String {
        return "Request-ID: '\(self.requestID ?? "")'; " +
        "Amzn-Trace-ID: '\(self.amazonTraceID ?? "")'"
    }

}
