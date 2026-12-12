//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  ETagStrings.swift
//
//  Created by Nacho Soto on 6/15/23.

import Foundation

// swiftlint:disable identifier_name

enum ETagStrings {

    case could_not_find_cached_response_in_already_retried(response: String)

}

extension ETagStrings: LogMessage {

    var description: String {
        switch self {
        case let .could_not_find_cached_response_in_already_retried(response):
            return "We can't find the cached response, but call has already been retried. " +
                "Returning result from backend \(response)"
        }
    }

    var category: String { return "etags" }

}

private extension URLRequest {

    var urlDescription: String {
        return self.url?.absoluteString ?? ""
    }

}
