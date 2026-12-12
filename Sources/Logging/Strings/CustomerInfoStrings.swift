//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  CustomerInfoStrings.swift
//
//  Created by Tina Nguyen on 12/11/20.
//

import Foundation

// swiftlint:disable identifier_name
enum CustomerInfoStrings {

    case cached_customerinfo_incompatible_schema
    case customerinfo_updated_from_network_error(BackendError)
    case posting_receipt_for_unfinished_transaction_failed_falling_back_to_get_customerinfo(BackendError)
    case error_encoding_customerinfo(Error)

}

extension CustomerInfoStrings: LogMessage {

    var description: String {
        switch self {
        case .cached_customerinfo_incompatible_schema:
            return "Cached CustomerInfo has incompatible schema."
        case let .customerinfo_updated_from_network_error(error):
            var result = "Attempt to update CustomerInfo from network failed.\n\(error.localizedDescription)"

            if let underlyingError = error.underlyingError {
                result += "\nUnderlying error: \(underlyingError.localizedDescription)"
            }

            return result
        case let .posting_receipt_for_unfinished_transaction_failed_falling_back_to_get_customerinfo(error):
            return "Posting receipt for unfinished transaction failed " +
            "(\(error.localizedDescription)); falling back to fetching CustomerInfo."
        case let .error_encoding_customerinfo(error):
            return "Couldn't encode CustomerInfo:\n\(error)"
        }

    }

    var category: String { return "customer" }

}
