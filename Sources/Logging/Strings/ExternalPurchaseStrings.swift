//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  ExternalPurchaseStrings.swift
//
//  Created by Antonio Pallares on 4/9/26.

import Foundation

// swiftlint:disable identifier_name

enum ExternalPurchaseStrings {

    case disabled_in_simulator
    case not_eligible
    case payments_not_authorized
    case already_preparing
    case error_showing_notice(_ error: Error)
    case error_requesting_token(_ error: Error)
    case error_registering_token(_ error: BackendError)

}

extension ExternalPurchaseStrings: LogMessage {

    var description: String {
        switch self {
        case .disabled_in_simulator:
            return "Not preparing an external purchase: enableExternalPurchasesInSimulator " +
            "is false, making the simulator behave as a physical device does for a customer who is not eligible " +
            "for external purchases."
        case .not_eligible:
            return "Not preparing an external purchase: Apple's external purchase custom link does not apply " +
            "to this customer."
        case .payments_not_authorized:
            return "Not preparing an external purchase: this device does not authorize payments."
        case .already_preparing:
            return "Not preparing an external purchase: another one is already being prepared."
        case let .error_showing_notice(error):
            return "Error showing the external purchase notice: \(error.localizedDescription)"
        case let .error_requesting_token(error):
            return "Error requesting the external purchase token: \(error.localizedDescription)"
        case let .error_registering_token(error):
            return "Error registering the external purchase token: \(error.localizedDescription)"
        }
    }

    var category: String { return "external_purchase" }

}
