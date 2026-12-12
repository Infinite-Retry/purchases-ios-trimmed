//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  ConfigureStrings.swift
//
//  Created by Tina Nguyen on 12/11/20.
//

import Foundation

// swiftlint:disable identifier_name
enum ConfigureStrings {

    case adsupport_not_imported

    case configuring_purchases_proxy_url_set(url: String)

    case purchase_instance_already_set

    case instance_already_exists_with_same_config

    case simulatedStoreAPIKey

    case invalidAPIKey

    case autoSyncPurchasesDisabled

    case custom_entitlements_computation_enabled

    case custom_entitlements_computation_enabled_but_no_app_user_id

    case timeout_lower_than_minimum(timeout: TimeInterval, minimum: TimeInterval)

    case record_purchase_requires_purchases_made_by_my_app

    case sk2_required

    case sk2_invalid_inapp_purchase_key
}

extension ConfigureStrings: LogMessage {

    var description: String {
        switch self {
        case .adsupport_not_imported:
            return "AdSupport framework not imported. Attribution data incomplete."
        case .configuring_purchases_proxy_url_set(let url):
            return "Purchases is being configured using a proxy for RevenueCat " +
                "with URL: \(url)"
        case .purchase_instance_already_set:
            return "Purchases instance already set. Did you mean to configure two Purchases objects?"
        case .instance_already_exists_with_same_config:
            return "Purchases instance already set with the same configuration. Ignoring duplicate call."
        case .simulatedStoreAPIKey:
            return "This build of the SDK does not include the Test Store, so a Test Store API key cannot be used."
        case .invalidAPIKey:
            return "The specified API Key is not recognized.\n" +
            "Ensure that you are using the public app-specific API key, " +
            " which should look like 'appl_1a2b3c4d5e6f7h'.\n" +
            "See https://rev.cat/auth for more details."

        case .autoSyncPurchasesDisabled:
            return "Automatic syncing of purchases has been disabled. \n" +
            "RevenueCat won’t observe the StoreKit queue, and it will not sync any purchase \n" +
            "automatically. Call syncPurchases whenever a new transaction is completed so the \n" +
            "receipt is sent to RevenueCat’s backend. Consumables disappear from the receipt \n" +
            "after the transaction is finished, so make sure purchases are synced before \n" +
            "finishing any consumable transaction, otherwise RevenueCat won’t register the \n" +
            "purchase."

        case .custom_entitlements_computation_enabled:
            return "Entering customEntitlementComputation mode. CustomerInfo cache will not be " +
            "automatically fetched. Anonymous user IDs will be disallowed, logOut will be disabled, " +
            "and the PurchasesDelegate's customerInfo listener will only get called after a receipt is posted, " +
            "getCustomerInfo is called or logIn is called."

        case .custom_entitlements_computation_enabled_but_no_app_user_id:
            return "customEntitlementComputation mode is enabled, but appUserID is nil. " +
            "When using customEntitlementComputation, you must set the appUserID to prevent anonymous IDs from " +
            "being generated."

        case let .timeout_lower_than_minimum(timeout, minimum):
            return """
                    Timeout value: \(timeout) is lower than the minimum, setting it
                    to the mimimum: (\(minimum))
                    """

        case .record_purchase_requires_purchases_made_by_my_app:
            return "Attempted to manually handle transactions with purchasesAreCompletedBy not set to .myApp. " +
            "You must use `.with(purchasesAreCompletedBy: .myApp, storeKitVersion: .storeKit2)` " +
            "when configuring the SDK."

        case .sk2_required:
            return "StoreKit 2 must be enabled. You must use `.with(storeKitVersion: .storeKit2)` " +
            "when configuring the SDK."

        case .sk2_invalid_inapp_purchase_key:
            return "Failed to post the transaction to RevenueCat's backend because your Apple In-App Purchase Key is " +
            "invalid or not present. This error is thrown only in debug builds; in production, it will fail " +
            "silently. You must configure an In-App Purchase Key. Please see " +
            "https://rev.cat/in-app-purchase-key-configuration for more info."
        }
    }

    var category: String { return "configure" }

}
