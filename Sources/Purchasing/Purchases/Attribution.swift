//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  Attribution.swift
//
//  Created by Joshua Liebowitz on 6/8/22.

import Foundation

/**
 * This class is responsible for the subscriber attributes that RevenueCat offers.
 * The attributes are additional structured information on a user. Since attributes are writable using a public key
 * they should not be used for managing secure or sensitive information such as subscription status, coins, etc.
 *
 * Key names starting with "$" are reserved names used by RevenueCat. For a full list of key restrictions refer
 * [to our guide](https://docs.revenuecat.com/docs/subscriber-attributes)
 */
@objc(RCAttribution) public final class Attribution: NSObject {

    private let subscriberAttributesManager: SubscriberAttributesManager
    private let currentUserProvider: CurrentUserProvider

    private var appUserID: String { self.currentUserProvider.currentAppUserID }

    weak var delegate: AttributionDelegate?

    init(subscriberAttributesManager: SubscriberAttributesManager,
         currentUserProvider: CurrentUserProvider) {
        self.subscriberAttributesManager = subscriberAttributesManager
        self.currentUserProvider = currentUserProvider

        super.init()

        self.subscriberAttributesManager.delegate = self
    }

}

#if !CUSTOM_ENTITLEMENTS_COMPUTATION

extension CustomerInfo {

    /// A subscriber attribute value
    ///
    /// For more information, refer [to our guide](https://docs.revenuecat.com/docs/subscriber-attributes).
    @_spi(Internal)
    @objc(RCCustomerAttribute) public final class Attribute: NSObject {

        private let attribute: SubscriberAttribute

        /// The key for this attribute.
        ///
        /// Attribute keys that begin with `$` indicate reserved names used by RevenueCat
        @objc public var key: String { attribute.key }

        /// The value for this attribute.
        @objc public var value: String { attribute.value }

        /// The last time this value was modified
        @objc public var lastUpdatedDate: Date { attribute.setTime }

        fileprivate init(attribute: SubscriberAttribute) {
            self.attribute = attribute
        }

    }
}

public extension Attribution {

    /// Retrieve all subscriber attributes for the current user.
    ///
    /// Typically, this only returns attributes that have been modified locally on the device.
    /// If the current has been authenticated using IAM, then this returns all readable attributes
    /// specified on the user's customer profile.
    @_spi(Internal)
    @objc var attributesForCurrentUser: [CustomerInfo.Attribute] {
        let attributes = self.subscriberAttributesManager.localStoredAttributes(for: appUserID)
        return attributes.values.compactMap { attr in
            if attr.value.isEmpty { return nil }
            return CustomerInfo.Attribute(attribute: attr)
        }
    }

    /**
     * Subscriber attributes are useful for storing additional, structured information on a user.
     * Since attributes are writable using a public key they should not be used for
     * managing secure or sensitive information such as subscription status, coins, etc.
     *
     * Key names starting with "$" are reserved names used by RevenueCat. For a full list of key
     * restrictions refer [to our guide](https://docs.revenuecat.com/docs/subscriber-attributes)
     *
     * - Parameter attributes: Map of attributes by key. Set the value as an empty string to delete an attribute.
     */
    @objc func setAttributes(_ attributes: [String: String]) {
        self.subscriberAttributesManager.setAttributes(attributes, appUserID: appUserID)
    }

    /**
     * Subscriber attribute associated with the email address for the user.
     *
     * #### Related Articles
     * -  [Subscriber attributes](https://docs.revenuecat.com/docs/subscriber-attributes)
     *
     * - Parameter email: Empty String or `nil` will delete the subscriber attribute.
     */
    @objc func setEmail(_ email: String?) {
        self.subscriberAttributesManager.setEmail(email, appUserID: appUserID)
    }

    /**
     * Subscriber attribute associated with the phone number for the user.
     *
     * #### Related Articles
     * -  [Subscriber attributes](https://docs.revenuecat.com/docs/subscriber-attributes)
     *
     * - Parameter phoneNumber: Empty String or `nil` will delete the subscriber attribute.
     */
    @objc func setPhoneNumber(_ phoneNumber: String?) {
        self.subscriberAttributesManager.setPhoneNumber(phoneNumber, appUserID: appUserID)
    }

    /**
     * Subscriber attribute associated with the display name for the user.
     *
     * #### Related Articles
     * -  [Subscriber attributes](https://docs.revenuecat.com/docs/subscriber-attributes)
     *
     * - Parameter displayName: Empty String or `nil` will delete the subscriber attribute.
     */
    @objc func setDisplayName(_ displayName: String?) {
        self.subscriberAttributesManager.setDisplayName(displayName, appUserID: appUserID)
    }

    /**
     * Subscriber attribute associated with the push token for the user.
     *
     * #### Related Articles
     * -  [Subscriber attributes](https://docs.revenuecat.com/docs/subscriber-attributes)
     *
     * - Parameter pushToken: `nil` will delete the subscriber attribute.
     *
     * #### Related Symbols
     * - ``Attribution/setPushTokenString(_:)``
     */
    @objc func setPushToken(_ pushToken: Data?) {
        self.subscriberAttributesManager.setPushToken(pushToken, appUserID: appUserID)
    }

    /**
     * Subscriber attribute associated with the push token for the user.
     *
     * #### Related Articles
     * -  [Subscriber attributes](https://docs.revenuecat.com/docs/subscriber-attributes)
     *
     * - Parameter pushToken: `nil` will delete the subscriber attribute.
     *
     * #### Related Symbols
     * - ``Attribution/setPushToken(_:)``
     */
    @objc func setPushTokenString(_ pushToken: String?) {
        self.subscriberAttributesManager.setPushTokenString(pushToken, appUserID: appUserID)
    }

}

#endif

// @unchecked because:
// - It contains mutable state (`weak var delegate`).
extension Attribution: @unchecked Sendable {}

extension Attribution: SubscriberAttributesManagerDelegate {

    func subscriberAttributesManager(
        _ manager: SubscriberAttributesManager,
        didFinishSyncingAttributes attributes: SubscriberAttribute.Dictionary,
        forUserID userID: String
    ) {
        self.delegate?.attribution(didFinishSyncingAttributes: attributes, forUserID: userID)
    }

}

extension Attribution {

    /// - Parameter syncedAttribute: will be called for every attribute that is updated
    /// - Parameter completion: will be called once all attributes have completed syncing
    /// - Returns: the number of attributes that will be synced
    @discardableResult
    func syncSubscriberAttributes(
        syncedAttribute: (@Sendable (PurchasesError?) -> Void)? = nil,
        completion: (@Sendable () -> Void)? = nil
    ) -> Int {
        return self.subscriberAttributesManager.syncAttributesForAllUsers(currentAppUserID: self.appUserID,
                                                                          syncedAttribute: syncedAttribute,
                                                                          completion: completion)
    }

    func unsyncedAttributesByKey(appUserID: String) -> SubscriberAttribute.Dictionary {
        self.subscriberAttributesManager.unsyncedAttributesByKey(appUserID: appUserID)
    }

    @discardableResult
    func syncAttributesForAllUsers(currentAppUserID: String,
                                   syncedAttribute: (@Sendable (PurchasesError?) -> Void)? = nil,
                                   completion: (@Sendable () -> Void)? = nil) -> Int {
        self.subscriberAttributesManager.syncAttributesForAllUsers(currentAppUserID: currentAppUserID,
                                                                   syncedAttribute: syncedAttribute,
                                                                   completion: completion)
    }

    func markAttributesAsSynced(_ attributesToSync: SubscriberAttribute.Dictionary?, appUserID: String) {
        self.subscriberAttributesManager.markAttributesAsSynced(attributesToSync, appUserID: appUserID)
    }

    func markSyncedIfNeeded(
        subscriberAttributes: SubscriberAttribute.Dictionary?,
        appUserID: String,
        error: BackendError?
    ) {
        if let error = error {
            guard error.successfullySynced else { return }

            if let attributeErrors = (error as NSError).subscriberAttributesErrors, !attributeErrors.isEmpty {
                Logger.error(Strings.attribution.subscriber_attributes_error(
                    errors: attributeErrors
                ))
            }
        }

        self.markAttributesAsSynced(subscriberAttributes, appUserID: appUserID)
    }

}

protocol AttributionDelegate: AnyObject, Sendable {

    func attribution(didFinishSyncingAttributes attributes: SubscriberAttribute.Dictionary,
                     forUserID userID: String)

}
