//
// Created by RevenueCat on 3/2/20.
// Copyright (c) 2020 Purchases. All rights reserved.
//

import Foundation
@testable import RevenueCat

// swiftlint:disable identifier_name
// swiftlint:disable line_length
class MockSubscriberAttributesManager: SubscriberAttributesManager {

    var invokedSetAttributes = false
    var invokedSetAttributesCount = 0
    var invokedSetAttributesParameters: (attributes: [String: String], appUserID: String)?
    var invokedSetAttributesParametersList = [(attributes: [String: String], appUserID: String)]()

    override func setAttributes(_ attributes: [String: String], appUserID: String) {
        invokedSetAttributes = true
        invokedSetAttributesCount += 1
        invokedSetAttributesParameters = (attributes, appUserID)
        invokedSetAttributesParametersList.append((attributes, appUserID))
    }

    var invokedSetEmail = false
    var invokedSetEmailCount = 0
    var invokedSetEmailParameters: (email: String?, appUserID: String)?
    var invokedSetEmailParametersList = [(email: String?, appUserID: String)]()

    override func setEmail(_ email: String?, appUserID: String) {
        invokedSetEmail = true
        invokedSetEmailCount += 1
        invokedSetEmailParameters = (email, appUserID)
        invokedSetEmailParametersList.append((email, appUserID))
    }

    var invokedSetPhoneNumber = false
    var invokedSetPhoneNumberCount = 0
    var invokedSetPhoneNumberParameters: (phoneNumber: String?, appUserID: String)?
    var invokedSetPhoneNumberParametersList = [(phoneNumber: String?, appUserID: String)]()

    override func setPhoneNumber(_ phoneNumber: String?, appUserID: String) {
        invokedSetPhoneNumber = true
        invokedSetPhoneNumberCount += 1
        invokedSetPhoneNumberParameters = (phoneNumber, appUserID)
        invokedSetPhoneNumberParametersList.append((phoneNumber, appUserID))
    }

    var invokedSetDisplayName = false
    var invokedSetDisplayNameCount = 0
    var invokedSetDisplayNameParameters: (displayName: String?, appUserID: String)?
    var invokedSetDisplayNameParametersList = [(displayName: String?, appUserID: String)]()

    override func setDisplayName(_ displayName: String?, appUserID: String) {
        invokedSetDisplayName = true
        invokedSetDisplayNameCount += 1
        invokedSetDisplayNameParameters = (displayName, appUserID)
        invokedSetDisplayNameParametersList.append((displayName, appUserID))
    }

    var invokedSetPushToken = false
    var invokedSetPushTokenCount = 0
    var invokedSetPushTokenParameters: (pushToken: Data?, appUserID: String)?
    var invokedSetPushTokenParametersList = [(pushToken: Data?, appUserID: String)]()

    override func setPushToken(_ pushToken: Data?, appUserID: String) {
        invokedSetPushToken = true
        invokedSetPushTokenCount += 1
        invokedSetPushTokenParameters = (pushToken, appUserID)
        invokedSetPushTokenParametersList.append((pushToken, appUserID))
    }

    var invokedSetPushTokenString = false
    var invokedSetPushTokenStringCount = 0
    var invokedSetPushTokenStringParameters: (pushToken: String?, appUserID: String?)?
    var invokedSetPushTokenStringParametersList = [(pushToken: String?, appUserID: String?)]()

    override func setPushTokenString(_ pushToken: String?, appUserID: String?) {
        invokedSetPushTokenString = true
        invokedSetPushTokenStringCount += 1
        invokedSetPushTokenStringParameters = (pushToken, appUserID)
        invokedSetPushTokenStringParametersList.append((pushToken, appUserID))
    }

    var invokedUnsyncedAttributesByKey = false
    var invokedUnsyncedAttributesByKeyCount = 0
    var invokedUnsyncedAttributesByKeyParameters: (appUserID: String, Void)?
    var invokedUnsyncedAttributesByKeyParametersList = [(appUserID: String, Void)]()
    var stubbedUnsyncedAttributesByKeyResult: [String: SubscriberAttribute]! = [:]

    override func unsyncedAttributesByKey(appUserID: String) -> [String: SubscriberAttribute] {
        invokedUnsyncedAttributesByKey = true
        invokedUnsyncedAttributesByKeyCount += 1
        invokedUnsyncedAttributesByKeyParameters = (appUserID, ())
        invokedUnsyncedAttributesByKeyParametersList.append((appUserID, ()))
        return stubbedUnsyncedAttributesByKeyResult
    }

    var invokedMarkAttributes = false
    var invokedMarkAttributesCount = 0
    var invokedMarkAttributesParameters: (syncedAttributes: [String: SubscriberAttribute]?, appUserID: String)?
    var invokedMarkAttributesParametersList = [(syncedAttributes: [String: SubscriberAttribute]?, appUserID: String)]()

    override func markAttributesAsSynced(_ syncedAttributes: [String: SubscriberAttribute]?,
                                         appUserID: String) {
        invokedMarkAttributes = true
        invokedMarkAttributesCount += 1
        invokedMarkAttributesParameters = (syncedAttributes, appUserID)
        invokedMarkAttributesParametersList.append((syncedAttributes, appUserID))
    }

    var invokedSyncAttributesForAllUsers = false
    var invokedSyncAttributesForAllUsersCount = 0
    var invokedSyncAttributesForAllUsersParameters: (currentAppUserID: String?, Void)?
    var invokedSyncAttributesForAllUsersParametersList = [(currentAppUserID: String?, Void)]()
    var stubbedSyncAttributesForAllUsersError: PurchasesError?

    override func syncAttributesForAllUsers(
        currentAppUserID: String,
        syncedAttribute: (@Sendable (PurchasesError?) -> Void)? = nil,
        completion: (@Sendable () -> Void)? = nil
    ) -> Int {
        invokedSyncAttributesForAllUsers = true
        invokedSyncAttributesForAllUsersCount += 1
        invokedSyncAttributesForAllUsersParameters = (currentAppUserID, ())
        invokedSyncAttributesForAllUsersParametersList.append((currentAppUserID, ()))
        syncedAttribute?(stubbedSyncAttributesForAllUsersError)
        completion?()

        return -1
    }

}

extension MockSubscriberAttributesManager: @unchecked Sendable {}
