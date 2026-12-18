//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  AttributionStrings.swift
//
//  Created by Andrés Boedo on 9/14/20.
//

import Foundation

// swiftlint:disable identifier_name
enum AttributionStrings {

    case attributes_sync_error(error: NSError?)
    case empty_subscriber_attributes
    case marking_attributes_synced(appUserID: String, attributes: SubscriberAttribute.Dictionary)
    case subscriber_attributes_error(errors: [String: String])
    case copying_attributes(oldAppUserID: String, newAppUserID: String)

}

extension AttributionStrings: LogMessage {

    var description: String {
        switch self {
        case .attributes_sync_error(let error):
            return "Error when syncing subscriber attributes. Details: \(error?.localizedDescription ?? "")" +
            " \nUserInfo: \(error?.userInfo ?? [:])"

        case .empty_subscriber_attributes:
            return "Called post subscriber attributes with an empty attributes dictionary!"

        case .marking_attributes_synced(let appUserID, let attributes):
            return "Marking attributes as synced for App User ID: \(appUserID):\n attributes: \(attributes.description)"

        case let .subscriber_attributes_error(errors):
            return "Subscriber attributes errors: \(errors.description))"

        case .copying_attributes(let oldAppUserID, let newAppUserID):
            return "Copying unsynced subscriber attributes from user \(oldAppUserID) to user \(newAppUserID)"

        }
    }

    var category: String { return "attribution" }

}
