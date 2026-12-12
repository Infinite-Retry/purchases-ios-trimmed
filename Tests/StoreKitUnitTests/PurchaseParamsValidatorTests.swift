//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  PurchaseParamsValidatorTests.swift
//
//  Created by Will Taylor on 11/16/26.

import Nimble
@testable @_spi(Internal) @_spi(Experimental) import RevenueCat
import StoreKit
import XCTest

// Lives in StoreKitUnitTests so the SK2 tests can use real `StoreKit.Product`s
// from `UnitTestsConfiguration.storekit`.
@available(iOS 15.0, tvOS 15.0, watchOS 8.0, macOS 12.0, *)
class PurchaseParamsValidatorTests: StoreKitConfigTestCase {

    let validator = PurchaseParamsValidator()

    override func setUp() async throws {
        try await super.setUp()

        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()
    }

}

// MARK: - SK2 Happy Path
@available(iOS 15.0, tvOS 15.0, watchOS 8.0, macOS 12.0, *)
extension PurchaseParamsValidatorTests {

    func testSK2ConsumableProductPassesValidation() async throws {
        let product = try await self.sk2Product(Self.consumableID)
        self.expectValidationToPass(.init(product: product))
    }

    func testSK2ConsumablePackagePassesValidation() async throws {
        let product = try await self.sk2Product(Self.consumableID)
        self.expectValidationToPass(.init(package: Self.package(with: product)))
    }

    func testSK2NonConsumableProductPassesValidation() async throws {
        let product = try await self.sk2Product(Self.nonConsumableID)
        self.expectValidationToPass(.init(product: product))
    }

    func testSK2NonConsumablePackagePassesValidation() async throws {
        let product = try await self.sk2Product(Self.nonConsumableID)
        self.expectValidationToPass(.init(package: Self.package(with: product)))
    }

    func testSK2SubscriptionProductPassesValidation() async throws {
        let product = try await self.sk2Product(Self.annualID)
        self.expectValidationToPass(.init(product: product))
    }

    func testSK2SubscriptionPackagePassesValidation() async throws {
        let product = try await self.sk2Product(Self.annualID)
        self.expectValidationToPass(.init(package: Self.package(with: product)))
    }

    func testSK2MonthlyProductPassesValidation() async throws {
        let product = try await self.sk2Product(Self.monthlyID)
        self.expectValidationToPass(.init(product: product))
    }

    func testSK2MonthlyPackagePassesValidation() async throws {
        let product = try await self.sk2Product(Self.monthlyID)
        self.expectValidationToPass(.init(package: Self.package(with: product)))
    }

    func testSK2MonthlyWithCommitmentProductPassesValidation() async throws {
        let product = try await self.sk2Product(Self.monthlyWithCommitmentID)
        self.expectValidationToPass(.init(product: product))
    }

    func testSK2MonthlyWithCommitmentPackagePassesValidation() async throws {
        let product = try await self.sk2Product(Self.monthlyWithCommitmentID)
        self.expectValidationToPass(.init(package: Self.package(with: product)))
    }

}

// MARK: - Test Store Happy Path
@available(iOS 15.0, tvOS 15.0, watchOS 8.0, macOS 12.0, *)
extension PurchaseParamsValidatorTests {

    func testTestStoreProductPassesValidation() {
        self.expectValidationToPass(.init(product: Self.testStoreProduct()))
    }

}

// MARK: - Quantity
@available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
extension PurchaseParamsValidatorTests {

    func testParamsWithQuantityAndNoSeatsPassValidation() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let product = try await self.sk2Product(Self.consumableID)
        self.expectValidationToPass(PurchaseParams.Builder(product: product).with(quantity: 3))
    }

}

// MARK: - Quantity
@available(iOS 15.0, tvOS 15.0, watchOS 8.0, macOS 12.0, *)
extension PurchaseParamsValidatorTests {

    func testSK2ParamsWithQuantityTooLowFailValidation() async throws {
        let product = try await self.sk2Product(Self.consumableID)
        self.expectValidationToFail(PurchaseParams.Builder(product: product).with(quantity: 0))
    }

    func testSK2ParamsWithQuantityTooHighFailValidation() async throws {
        let product = try await self.sk2Product(Self.consumableID)
        self.expectValidationToFail(PurchaseParams.Builder(product: product).with(quantity: 11))
    }

}

// MARK: - Helpers
@available(iOS 15.0, tvOS 15.0, watchOS 8.0, macOS 12.0, *)
private extension PurchaseParamsValidatorTests {

    // Product IDs from `UnitTestsConfiguration.storekit`.
    static let consumableID = "com.revenuecat.consumable"
    static let nonConsumableID = "lifetime"
    static let monthlyID = "com.revenuecat.monthly_4.99.1_week_intro"
    static let annualID = "com.revenuecat.annual_39.99_no_trial"
    static let monthlyWithCommitmentID = "com.revenuecat.sampleapp.monthly.12mocommitment"

    func expectValidationToPass(_ builder: PurchaseParams.Builder, validator: PurchaseParamsValidator? = nil) {
        let validator = validator ?? self.validator
        let params = builder.build()
        expect { try validator.validate(purchaseParams: params) }.toNot(throwError())
    }

    /// - Parameter message: If provided, the error's description must end with this message.
    func expectValidationToFail(_ builder: PurchaseParams.Builder,
                                errorCode: ErrorCode = .purchaseInvalidError,
                                message: String? = nil,
                                validator: PurchaseParamsValidator? = nil) {
        let validator = validator ?? self.validator
        let params = builder.build()
        expect { try validator.validate(purchaseParams: params) }.to(throwError(errorCode))

        if let message {
            expect { try validator.validate(purchaseParams: params) }.to(throwError { (error: Error) in
                expect(error.localizedDescription).to(endWith(message))
            })
        }
    }

    func sk2Product(_ productID: String) async throws -> StoreProduct {
        return StoreProduct(sk2Product: try await self.fetchSk2Product(productID))
    }

    static func testStoreProduct() -> StoreProduct {
        return TestStoreProduct(
            localizedTitle: "Test Product",
            price: 4.99,
            currencyCode: "USD",
            localizedPriceString: "$4.99",
            productIdentifier: "test.product",
            productType: .autoRenewableSubscription,
            localizedDescription: "Test subscription",
            locale: Locale(identifier: "en_US")
        ).toStoreProduct()
    }

    static func package(with product: StoreProduct) -> Package {
        return Package(identifier: "package",
                       packageType: .custom,
                       storeProduct: product,
                       offeringIdentifier: "offering",
                       webCheckoutUrl: nil)
    }

}
