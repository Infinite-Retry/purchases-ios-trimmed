//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  ReceiptStrings.swift
//
//  Created by Nacho Soto on 11/29/22.

import Foundation

// swiftlint:disable identifier_name
enum ReceiptStrings {

    case error_validating_bundle_signature

}

extension ReceiptStrings: LogMessage {

    var description: String {
        switch self {

        case .error_validating_bundle_signature:
            return "Error validating app bundle signature."
        }
    }

    var category: String { return "receipt" }

}
