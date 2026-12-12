//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  StoreKitStrings.swift
//
//  Created by Juanpe Catalán on 8/9/21.

import Foundation
import StoreKit

// swiftlint:disable identifier_name
enum StoreKitStrings {

    case skunknown_payment_mode(String)

    case sk2_unknown_product_type(String)

    case unknown_sk2_product_discount_type(rawValue: String)

    case invalid_product_identifiers(identifiers: Set<String>)

    case sk2_product_request_too_slow

    case sk2_unknown_environment(String)

    case sk2_unknown_transaction_reason(String)

    case sk2_unknown_revocation_reason(String)

    case sk2_error_encoding_receipt(Error)

    case sk2_error_fetching_app_transaction(Error)

    case sk2_error_fetching_subscription_status(subscriptionGroupId: String, Error)

    case sk2_app_transaction_unavailable

    case sk2_unverified_transaction(identifier: String, Error)

    case sk2_unverified_renewal_info(productIdentifier: String)

    case sk2_receipt_missing_purchase(transactionId: String)


    case could_not_defer_store_messages(Error)

    case error_displaying_store_message(Error)

    case unknown_storekit_error(Error)

    case skunknown_purchase_result(String)

    case sk2_sync_purchases_no_transaction_or_apptransaction_found

    case sk2_purchase_did_not_error_but_expiration_date_is_in_past(expirationDate: Date)

    case sk2_unrecognized_billing_plan_identifer(billingPlanIdentifier: String)

    case sk2_no_billing_plan_found(compoundProductIdentifier: CompoundProductIdentifier)

    case sk2_no_pricing_terms_found(compoundProductIdentifier: CompoundProductIdentifier)

    case sk2_user_not_eligible_for_billing_plan(compoundProductIdentifier: CompoundProductIdentifier)

    case sk2_could_not_build_installments_info(compoundProductIdentifier: CompoundProductIdentifier)

    case sk2_billing_plans_are_unavailable_on_this_os_version(compoundProductIdentifier: CompoundProductIdentifier)

    case sk2_user_not_eligible_for_billing_plan_at_purchase_time(billingPlanType: String)

    case sk2_invalid_presentation_context_retrying_without_context

    case cannot_request_product_with_more_than_one_colon(productIdentifier: String)
}

extension StoreKitStrings: LogMessage {

    var description: String {
        switch self {
        case let .skunknown_payment_mode(name):
            return "Unrecognized PaymentMode: \(name)"

        case let .sk2_unknown_product_type(type):
            return "Product.ProductType '\(type)' unknown, the product type will be undefined."

        case .unknown_sk2_product_discount_type(let rawValue):
            return "Failed to create StoreProductDiscount.DiscountType with unknown value: \(rawValue)"

        case .invalid_product_identifiers(let identifiers):
            return "Invalid product identifiers were ignored: \(identifiers)"

        case .sk2_product_request_too_slow:
            return "StoreKit 2 product request took longer than expected"

        case let .sk2_unknown_environment(environment):
            return "Unrecognized StoreKit Environment: \(environment)"

        case let .sk2_unknown_transaction_reason(reason):
            return "Unrecognized StoreKit Transaction Reason: \(reason)"

        case let .sk2_unknown_revocation_reason(reason):
            return "Unrecognized StoreKit Transaction Revocation Reason: \(reason)"

        case let .sk2_error_encoding_receipt(error):
            return "Error encoding SK2 receipt: '\(error)'"

        case let .sk2_error_fetching_app_transaction(error):
            return "Error fetching AppTransaction: '\(error)'"

        case let .sk2_error_fetching_subscription_status(subscriptionGroupId, error):
            return "Error fetching status for subscription group with id '\(subscriptionGroupId)': '\(error)'"

        case .sk2_app_transaction_unavailable:
            return "Not fetching AppTransaction because it is not available"

        case let .sk2_unverified_transaction(id, error):
            return "Found unverified transaction with ID: '\(id)' Error: '\(error)'"

        case let .sk2_unverified_renewal_info(productIdentifier):
            return "Found unverified renewal info for product with identifier: '\(productIdentifier)'"

        case let .sk2_receipt_missing_purchase(transactionId):
            return "SK2 receipt is still missing transaction with id '\(transactionId)'"


        case let .could_not_defer_store_messages(error):
            return "Tried to defer store messages but an error occured: '\(error)'."

        case let .error_displaying_store_message(error):
            return "Error displaying StoreKit message: '\(error)'"

        case let .unknown_storekit_error(error):
            return "Unknown StoreKit error. Error: '\(error.localizedDescription)'"

        case let .skunknown_purchase_result(name):
            return "Unrecognized Product.PurchaseResult: \(name)"

        case .sk2_sync_purchases_no_transaction_or_apptransaction_found:
            return "Couldn't find previous transactions or an AppTransaction."

        case .sk2_purchase_did_not_error_but_expiration_date_is_in_past(let expirationDate):
            let isoFormatter = ISO8601DateFormatter()
            let iso8601ExpirationDate = isoFormatter.string(from: expirationDate)
            return "StoreKit did not raise any errors while processing the purchase, but the transaction returned by " +
            "StoreKit contains an expiration date that is in the past. This is likely an issue with " +
            "StoreKit. Expiration date: \(iso8601ExpirationDate)"

        case .sk2_unrecognized_billing_plan_identifer(let billingPlanIdentifier):
            return "An unrecognized billing plan identifier was detected: \(billingPlanIdentifier)."

        case .sk2_no_billing_plan_found(let compoundProductIdentifier):
            return "Unrecognized billing plan type. Will not return a product identifier " +
            "for \(compoundProductIdentifier.compoundProductIdentifier)"

        case .sk2_no_pricing_terms_found(let compoundProductIdentifier):
            return "No pricing terms were found for product with productIdentifier " +
            "\(compoundProductIdentifier.storeKitProductIdentifier). Will not return a product " +
            "for \(compoundProductIdentifier.compoundProductIdentifier)"

        case .sk2_user_not_eligible_for_billing_plan(let compoundProductIdentifier):
            if let productPlanIdentifier = compoundProductIdentifier.productPlanIdentifier {
                return "The user is not eligible for the \(productPlanIdentifier) " +
                "billing plan. Will not return a product " +
                "for \(compoundProductIdentifier.compoundProductIdentifier)"
            } else {
                return "The user is not eligible for the requested " +
                "billing plan. Will not return a product " +
                "for \(compoundProductIdentifier.compoundProductIdentifier)"
            }

        case .sk2_could_not_build_installments_info(let compoundProductIdentifier):
            return "Could not build installments info for the requested billing plan. Will not return " +
            "a product for \(compoundProductIdentifier.compoundProductIdentifier)"

        case .sk2_billing_plans_are_unavailable_on_this_os_version(let compoundProductIdentifier):
            return "Products with billing plans are only supported on iOS 26.4+. Will not return " +
            "a product for \(compoundProductIdentifier.compoundProductIdentifier)"

        case .sk2_user_not_eligible_for_billing_plan_at_purchase_time(let billingPlanType):
            return "The user is not eligible for the \(billingPlanType) billing plan and thus " +
            "is not eligible to make this purchase."

        case .sk2_invalid_presentation_context_retrying_without_context:
            return "StoreKit rejected the purchase presentation context; retrying with automatic presentation."

        case .cannot_request_product_with_more_than_one_colon(let productIdentifier):
            return "Cannot resolve product ID \(productIdentifier) since it contains more " +
            "than one colon."
        }
    }

    var category: String { return "store_kit" }

}
