//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  PurchaseStrings.swift
//
//  Created by Tina Nguyen on 12/11/20.
//

import Foundation
import StoreKit

// swiftlint:disable identifier_name
// swiftlint:disable file_length

enum PurchaseStrings {

    case entitlement_expired_outside_grace_period(expiration: Date, reference: Date)
    case finishing_transaction(StoreTransactionType)
    case finish_transaction_skipped_because_its_missing_in_non_subscriptions(StoreTransactionType,
                                                                             [NonSubscriptionTransaction])
    case unable_to_present_redemption_sheet
    case purchasing_product(StoreProduct, Package?, PromotionalOffer.SignedData?, [String: String]?)

    case purchased_product(productIdentifier: String)
    case product_purchase_failed(productIdentifier: String, error: Error)
    case skpayment_missing_product_identifier
    case could_not_purchase_product_id_not_found
    case purchases_nil
    case purchases_delegate_set_multiple_times
    case purchases_delegate_set_to_nil
    case duplicate_refund_request(details: String)
    case failed_refund_request(details: String)
    case ineligible_refund_request(details: String)
    case unknown_refund_request_error(details: String)
    case unknown_refund_request_error_type(details: String)
    case unknown_refund_request_status
    case product_unpurchased_or_missing
    case transaction_unverified(productID: String, errorMessage: String)
    case unknown_purchase_result(result: String)
    case begin_refund_no_entitlement_found(entitlementID: String?)
    case begin_refund_no_active_entitlement
    case begin_refund_multiple_active_entitlements
    case begin_refund_customer_info_error(entitlementID: String?)
    case missing_cached_customer_info
    case restorepurchases_called_with_allow_sharing_appstore_account_false
    case sk2_observer_mode_error_processing_transaction(Error)

    case invalid_quantity(quantity: Int)

    // Test Store

    // Cached metadata
}

extension PurchaseStrings: LogMessage {

    var description: String {
        switch self {
        case let .entitlement_expired_outside_grace_period(expiration, reference):
            return "Entitlement is no longer active (expired \(expiration)) " +
            "and it's outside grace period window (last updated \(reference))"

        case let .finishing_transaction(transaction):
            return "Finishing transaction '\(transaction.transactionIdentifier)' " +
            "for product '\(transaction.productIdentifier)'"

        case let .finish_transaction_skipped_because_its_missing_in_non_subscriptions(transaction, nonSubscriptions):
            return "Transaction '\(transaction.transactionIdentifier)' will not be finished: " +
            "it's a non-subscription and it's missing in CustomerInfo list: \(nonSubscriptions)"

        case .unable_to_present_redemption_sheet:
            return "SKPaymentQueue.presentCodeRedemptionSheet is not available in the current platform, " +
            "this is an Apple bug."

        case let .purchasing_product(product, package, discount, metadata):
            var message = "Purchasing Product '\(product.id)'"
            if let package = package {
                message += " from package in Offering " +
                "'\(package.presentedOfferingContext.offeringIdentifier)'"
            }
            if let discount = discount {
                message += " with Offer '\(discount.identifier)'"
            }
            if let metadata = metadata {
                message += " with metadata: \(metadata)"
            }
            return message

        case let .purchased_product(productIdentifier):
            return "Purchased product - '\(productIdentifier)'"

        case let .product_purchase_failed(productIdentifier, error):
            return "Product purchase for '\(productIdentifier)' failed with error: \(error)"

        case .skpayment_missing_product_identifier:
            return "There is a problem with the SKPayment missing " +
            "a product identifier - this is an issue with the App Store."

        case .could_not_purchase_product_id_not_found:
            return "makePurchase - Could not purchase SKProduct. " +
            "Couldn't find its product identifier. This is possibly an App Store quirk."

        case .purchases_nil:
            return "Purchases has not been configured. Please call Purchases.configure()"

        case .purchases_delegate_set_multiple_times:
            return "Purchases delegate has already been configured."

        case .purchases_delegate_set_to_nil:
            return "Purchases delegate is being set to nil, " +
            "you probably don't want to do this."

        case .duplicate_refund_request(let details):
            return "Refund already requested for this product and is either pending, already denied, " +
            "or already approved: \(details)"
        case .failed_refund_request(let details):
            return "Refund request submission failed: \(details)"
        case .ineligible_refund_request(let details):
            return "This transaction is not eligible for a refund request: \(details)"
        case .unknown_refund_request_error_type(let details):
            return "Unknown RefundRequestError type from the AppStore: \(details)"
        case .unknown_refund_request_error(let details):
            return "Unknown error type returned from AppStore: \(details)"
        case .unknown_refund_request_status:
            return "Unknown RefundRequestStatus returned from AppStore"
        case .product_unpurchased_or_missing:
            return "Product hasn't been purchased or doesn't exist."
        case .transaction_unverified(let productID, let errorMessage):
            return "Transaction for productID \(productID) is unverified by AppStore.\n" +
                "Verification error: \(errorMessage)"
        case let .unknown_purchase_result(result):
            return "Received unknown purchase result: \(result)"
        case .begin_refund_no_entitlement_found(let entitlementID):
            return "Could not find  \(entitlementID.flatMap { "entitlement with ID " + $0 } ?? "active entitlement")" +
                " for refund."
        case .begin_refund_no_active_entitlement:
            return "Could not begin refund request. No active entitlement."
        case .begin_refund_multiple_active_entitlements:
            return "Could not begin refund request. There are multiple active entitlements. Use" +
                " `beginRefundRequest(forEntitlement:)` to specify a single entitlement instead."
        case .begin_refund_customer_info_error(let entitlementID):
            return "Failed to get CustomerInfo to proceed with refund for " +
                "\(entitlementID.flatMap { "entitlement with ID " + $0 } ?? "active entitlement")."
        case .missing_cached_customer_info:
            return "Requested a cached CustomerInfo but it's not available."

        case .restorepurchases_called_with_allow_sharing_appstore_account_false:
            return "allowSharingAppStoreAccount is set to false and restorePurchases has been called. " +
            "Are you sure you want to do this?"
        case let .sk2_observer_mode_error_processing_transaction(error):
            return "RevenueCat could not process transaction completed by your app: \(error)"

        case let .invalid_quantity(quantity):
            return "Quantity must be between 1 and 10, but got \(quantity)."

        }
    }

    var category: String { return "purchases" }

}

private extension SKPaymentTransactionObserver {

    var debugName: String {
        return Strings.objectDescription(self)
    }

}
