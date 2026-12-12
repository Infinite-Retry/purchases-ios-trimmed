//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  OfferingStrings.swift
//
//  Created by Tina Nguyen on 12/11/20.
//

import Foundation
import StoreKit

// swiftlint:disable identifier_name
enum OfferingStrings {

    case cannot_find_product_configuration_error(identifiers: Set<String>,
                                                 apiKeyValidationResult: Configuration.APIKeyValidationResult)
    case fetching_offerings_error(error: OfferingsManager.Error, underlyingError: Error?)
    case error_fetching_offerings_using_disk_cache
    case invalid_product_identifiers(identifiers: Set<String>)
    case configuration_error_products_not_found(apiKeyValidationResult: Configuration.APIKeyValidationResult)
    case configuration_error_no_products_for_offering(apiKeyValidationResult: Configuration.APIKeyValidationResult)
    case offering_empty(offeringIdentifier: String, apiKeyValidationResult: Configuration.APIKeyValidationResult)
    case product_details_empty_title(productIdentifier: String)
    case unknown_package_type(Package)
    case overriding_package(old: String, new: String)
    case known_issue_ios_18_4_simulator_products_not_found(apiKeyValidationResult: Configuration.APIKeyValidationResult)

    // Custom Variables

}

extension OfferingStrings: LogMessage {

    var description: String {
        switch self {
        case let .cannot_find_product_configuration_error(identifiers, apiKeyValidationResult):
            switch apiKeyValidationResult {
            case .validApplePlatform, .legacy:
                return "Could not find products with identifiers: \(identifiers)." +
                    "\nThere is a problem with your configuration in App Store Connect. " +
                    "\nMore info here: https://errors.rev.cat/configuring-products"
            case .simulatedStore:
                return "Could not find products with identifiers: \(identifiers)." +
                    "\nThere is a problem with your Test Store configuration in the RevenueCat dashboard. " +
                    "\nMore info here: https://errors.rev.cat/configuring-products"
            case .otherPlatforms:
                return "Could not find products with identifiers: \(identifiers)." +
                    "\nThere is a problem with your product configuration in the RevenueCat dashboard. " +
                    "\nMore info here: https://errors.rev.cat/configuring-products"
            }

        case let .fetching_offerings_error(error, underlyingError):
            var result = "Error fetching offerings - \(error.localizedDescription)"

            if let message = error.errorDescription {
                result += "\n\(message)"
            }

            if let underlyingError = underlyingError {
                result += "\nUnderlying error: \(underlyingError.localizedDescription)"
            }

            return result

        case .error_fetching_offerings_using_disk_cache:
            return "Error fetching offerings. Using disk cache"

        case .invalid_product_identifiers(let identifiers):
            return "Invalid Product Identifiers - \(identifiers)"

        case let .configuration_error_products_not_found(apiKeyValidationResult):
            switch apiKeyValidationResult {
            case .validApplePlatform, .legacy:
                return "There's a problem with your configuration. None of the products registered in the " +
                "RevenueCat dashboard could be fetched from App Store Connect (or the StoreKit Configuration " +
                "file if one is being used). \nMore information: https://rev.cat/why-are-offerings-empty"
            case .simulatedStore:
                return "There's a problem with your configuration. None of the Test Store products registered in " +
                "the RevenueCat dashboard could be fetched. " +
                "\nMore information: https://rev.cat/why-are-offerings-empty"
            case .otherPlatforms:
                return "There's a problem with your configuration. None of the products registered in the " +
                "RevenueCat dashboard could be fetched. " +
                "\nMore information: https://rev.cat/why-are-offerings-empty"
            }

        case .configuration_error_no_products_for_offering(let apiKeyValidationResult):
            var description: String
            if let storeNameForLogging = apiKeyValidationResult.storeNameForLogging {
                description = "You have configured the SDK with \(apiKeyValidationResult.indefiniteArticle) " +
                "\(storeNameForLogging) API key, but there are no \(storeNameForLogging) products registered in the " +
                "RevenueCat dashboard for your offerings."
            } else {
                description = "You have configured the SDK with an API key from a store that has no products " +
                "registered in the RevenueCat dashboard for your offerings."
            }
            description += " If you don't want to use the offerings system, you can safely ignore this message. " +
            "To configure offerings and their products, follow the instructions in " +
            "https://rev.cat/how-to-configure-offerings.\nMore information: https://rev.cat/why-are-offerings-empty"
            return description

        case let .offering_empty(offeringIdentifier, apiKeyValidationResult):
            switch apiKeyValidationResult {
            case .validApplePlatform, .legacy:
                return "There's a problem with your configuration. No packages could be found for offering with  " +
                "identifier \(offeringIdentifier). This could be due to Products not being configured correctly in " +
                "the RevenueCat dashboard, App Store Connect (or the StoreKit Configuration file " +
                "if one is being used). \nTo configure products, follow the instructions in " +
                "https://rev.cat/how-to-configure-offerings. " +
                "\nMore information: https://rev.cat/why-are-offerings-empty"
            case .simulatedStore:
                return "There's a problem with your configuration. No packages could be found for offering with " +
                "identifier \(offeringIdentifier). This could be due to Test Store products not being configured " +
                "correctly in the RevenueCat dashboard. \nTo configure products, follow the instructions in " +
                "https://rev.cat/how-to-configure-offerings. " +
                "\nMore information: https://rev.cat/why-are-offerings-empty"
            case .otherPlatforms:
                return "There's a problem with your configuration. No packages could be found for offering with " +
                "identifier \(offeringIdentifier). This could be due to products not being configured correctly in " +
                "the RevenueCat dashboard. \nTo configure products, follow the instructions in " +
                "https://rev.cat/how-to-configure-offerings. " +
                "\nMore information: https://rev.cat/why-are-offerings-empty"
            }

        case let .product_details_empty_title(identifier):
            return "Empty Product titles are not supported. Found in product with identifier: \(identifier)"

        case let .unknown_package_type(package):
            return "Package '\(package.identifier)' in offering " +
            "'\(package.presentedOfferingContext.offeringIdentifier)' has an unknown duration." +
            "\nYou can reference this package by its identifier ('\(package.identifier)') directly." +
            "\nMore information: https://rev.cat/displaying-products"

        case let .overriding_package(old, new):
            return "Package: \(old) already exists, overwriting with: \(new)"

        case let .known_issue_ios_18_4_simulator_products_not_found(apiKeyValidationResult):
            switch apiKeyValidationResult {
            case .validApplePlatform, .legacy:
                return "None of the products registered in the RevenueCat dashboard could be fetched from App " +
                "Store Connect (or the StoreKit Configuration file if one is being used)." +
                "\nThis issue is widely reported by iOS 18.4 simulator users. Try using a different iOS version " +
                "with your simulator." +
                "\nMore information: https://rev.cat/ios-18-4-simulator-issue"
            case .simulatedStore:
                return "None of the Test Store products registered in the RevenueCat dashboard could be fetched."
            case .otherPlatforms:
                return "None of the products registered in the RevenueCat dashboard could be fetched."
            }

        }
    }

    var category: String { return "offering" }

}

private extension Configuration.APIKeyValidationResult {

    var storeNameForLogging: String? {
        switch self {
        case .validApplePlatform, .legacy:
            return "App Store"
        case .simulatedStore:
            return "Test Store"
        case .otherPlatforms:
            return nil
        }
    }

    var indefiniteArticle: String {
        switch self {
        case .validApplePlatform, .legacy:
            return "an" // "an App Store API key"
        case .otherPlatforms, .simulatedStore:
            return "a" // "a Test Store API key"
        }
    }
}
