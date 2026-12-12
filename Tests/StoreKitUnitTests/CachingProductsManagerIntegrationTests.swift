//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  ProductsManagerTests.swift
//
//  Created by Nacho Soto on 7/26/23.

import Nimble
@_spi(Internal) @testable import RevenueCat
import StoreKitTest
import XCTest

@available(iOS 14.0, tvOS 14.0, macOS 11.0, watchOS 7.0, *)
class CachingProductsManagerIntegrationTests: StoreKitConfigTestCase {

    func testFetchProductsWithIdentifiersSK2() throws {
        guard #available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *) else {
            throw XCTSkip("Required API is not available for this test.")
        }

        let manager = Self.createManager()

        let receivedProducts = waitUntilValue(timeout: Self.requestDispatchTimeout) { completed in
            manager.products(withIdentifiers: Set([Self.productID]), completion: completed)
        }

        let unwrappedProducts = try XCTUnwrap(receivedProducts?.get())
        let product = try XCTUnwrap(unwrappedProducts.onlyElement).product

        expect(product).to(beAnInstanceOf(SK2StoreProduct.self))
        expect(product.productIdentifier) == Self.productID
    }

    func testFetchCachedSK2Products() throws {
        guard #available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *) else {
            throw XCTSkip("Required API is not available for this test.")
        }

        let manager = Self.createManager()

        _ = waitUntilValue(timeout: Self.requestDispatchTimeout) { completed in
            manager.products(withIdentifiers: Set([Self.productID]), completion: completed)
        }
        let receivedProducts = waitUntilValue(timeout: Self.requestDispatchTimeout) { completed in
            manager.products(withIdentifiers: Set([Self.productID]), completion: completed)
        }

        let unwrappedProducts = try XCTUnwrap(receivedProducts?.get())
        let product = try XCTUnwrap(unwrappedProducts.onlyElement).product

        expect(product).to(beAnInstanceOf(SK2StoreProduct.self))
        expect(product.productIdentifier) == Self.productID
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *)
    func testEligibilityReusesGeneralProductFetch() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let manager = Self.createManager()
        let checker = self.createEligibilityChecker(manager: manager)
        _ = try await manager.products(withIdentifiers: [Self.productID])

        let eligibility = try await checker.sk2CheckEligibility(
            [Self.productID],
            checkSubscriptionGroup: Self.alwaysEligible
        )

        expect(eligibility[Self.productID]?.status) == .eligible
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *)
    func testGeneralProductsReuseEligibilityProductFetch() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let manager = Self.createManager()
        let checker = self.createEligibilityChecker(manager: manager)
        _ = try await checker.sk2CheckEligibility([Self.productID])

        let products = try await manager.products(withIdentifiers: [Self.productID])

        expect(products.onlyElement?.sk2Product).toNot(beNil())
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *)
    func testUnexpectedSK1ProductDoesNotProduceSK2Eligibility() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let manager = Self.createManager()
        let sk1Product = StoreProduct.mock(Self.productID)
        manager.cache(sk1Product)
        let checker = self.createEligibilityChecker(manager: manager)

        let eligibility = try await checker.sk2CheckEligibility([Self.productID])

        expect(eligibility[Self.productID]?.status) == .unknown
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *)
    func testExplicitlyCachedSK2ProductIsAvailableToEligibility() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let product = try await self.fetchSk2StoreProduct()
        let manager = Self.createManager()
        manager.cache(product)
        let checker = self.createEligibilityChecker(manager: manager)

        let eligibility = try await checker.sk2CheckEligibility(
            [Self.productID],
            checkSubscriptionGroup: Self.alwaysEligible
        )
        let generalProducts = try await manager.products(withIdentifiers: [Self.productID])

        expect(eligibility[Self.productID]?.status) == .eligible
        expect(generalProducts.onlyElement?.sk2Product) == product.underlyingSK2Product
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *)
    func testClearingCacheInvalidatesProductsUsedByEligibility() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let manager = Self.createManager()
        let checker = self.createEligibilityChecker(manager: manager)
        _ = try await manager.products(withIdentifiers: [Self.productID])
        _ = try await checker.sk2CheckEligibility([Self.productID])
        manager.clearCache()
        _ = try await checker.sk2CheckEligibility([Self.productID])
        _ = try await manager.products(withIdentifiers: [Self.productID])

    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *)
    func testEligibilityFetchesOnlyProductsMissingFromCache() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let manager = Self.createManager()
        let checker = self.createEligibilityChecker(manager: manager)
        _ = try await manager.products(withIdentifiers: [Self.productID])

        let eligibility = try await checker.sk2CheckEligibility(
            [Self.productID, "lifetime"],
            checkSubscriptionGroup: Self.alwaysEligible
        )

        expect(eligibility[Self.productID]?.status) == .eligible
        expect(eligibility["lifetime"]?.status) == .noIntroOfferExists
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, watchOS 9.0, *)
    func testLateEligibilityProductResponseDoesNotRepopulateClearedCache() async throws {
        try AvailabilityChecks.iOS16APIAvailableOrSkipTest()
        let sk2Product = try await self.fetchSk2Product()
        let oldProduct = StoreProduct(sk2Product: sk2Product)
        let newProduct = StoreProduct(sk2Product: sk2Product)
        let fetcher = self.createDeferredFetcher(result: .success([oldProduct]))
        let manager = CachingProductsManager(manager: fetcher)
        let checker = self.createEligibilityChecker(manager: manager)
        let task = Task {
            try await checker.sk2CheckEligibility(
                [Self.productID],
                checkSubscriptionGroup: Self.alwaysEligible
            )
        }
        defer { task.cancel() }
        try await asyncWait(description: "Eligibility product response was not captured", timeout: .seconds(5)) {
            fetcher.deferredProductsRequestCount == 1
        }

        manager.clearCache()
        fetcher.stubbedProductsCompletionResult = .success([newProduct])
        var newResult: Result<Set<StoreProduct>, PurchasesError>?
        manager.products(withIdentifiers: [Self.productID]) { newResult = $0 }
        expect(fetcher.invokedProductsCount) == 2
        fetcher.completeDeferredProductsRequest(at: 1)
        fetcher.completeDeferredProductsRequest(at: 0)

        let eligibility = try await task.value
        expect(eligibility[Self.productID]?.status) == .eligible
        expect(try newResult?.get().onlyElement) === newProduct
        let cached = try await manager.products(withIdentifiers: [Self.productID])
        expect(cached.onlyElement) === newProduct
        expect(fetcher.invokedProductsCount) == 2
    }

    func testSharingProductsPreservesBillingPlanMetadataForEligibility() async throws {
        try AvailabilityChecks.iOS264APIAvailableOrSkipTest()
        guard #available(iOS 26.4, tvOS 26.4, watchOS 26.4, macOS 26.4, *) else { return }
        let manager = Self.createManager()
        let baseID = Self.productIDWithBillingPlans
        let planID = "\(baseID):monthly"
        let products = try await manager.products(withIdentifiers: [baseID, planID])
        let plan = try XCTUnwrap(products.first { $0.id == planID })
        let checker = self.createEligibilityChecker(manager: manager)

        let eligibility = try await checker.sk2CheckEligibility([baseID, planID])
        let cachedProducts = try await manager.products(withIdentifiers: [baseID, planID])
        let cachedPlan = try XCTUnwrap(cachedProducts.first { $0.id == planID })

        expect(Set(eligibility.keys)) == [baseID, planID]
        expect(eligibility.values.map(\.status)).toNot(contain(IntroEligibilityStatus.unknown))
        expect(cachedPlan) === plan
        expect(cachedPlan.installmentsInfo).toNot(beNil())
    }
}

@available(iOS 14.0, tvOS 14.0, macOS 11.0, watchOS 7.0, *)
private extension CachingProductsManagerIntegrationTests {

    /// These tests verify product caching and request coordination, not StoreKit's mutable eligibility state.
    /// Returning `true` keeps that path deterministic while still requiring a valid SK2 intro-offer product.
    static func alwaysEligible(_: String) async -> Bool {
        return true
    }

    func createDeferredFetcher(result: Result<Set<StoreProduct>, PurchasesError>) -> MockProductsManager {
        let fetcher = MockProductsManager(
            diagnosticsTracker: nil,
            systemInfo: MockSystemInfo(finishTransactions: true),
            requestTimeout: Self.requestTimeout
        )
        fetcher.stubbedProductsCompletionResult = result
        fetcher.shouldDeferProductsCompletion = true
        return fetcher
    }

    func createEligibilityChecker(manager: ProductsManagerType) -> TrialOrIntroPriceEligibilityChecker {
        let systemInfo = MockSystemInfo(finishTransactions: true)
        return TrialOrIntroPriceEligibilityChecker(
            systemInfo: systemInfo,
            backend: MockBackend(),
            currentUserProvider: MockCurrentUserProvider(mockAppUserID: "app_user"),
            operationDispatcher: MockOperationDispatcher(),
            productsManager: manager,
            diagnosticsTracker: nil,
            groupEligibilityCache: .init()
        )
    }

    static func createManager() -> ProductsManagerType {
        return CachingProductsManager(
            manager:
                ProductsManager(
                    diagnosticsTracker: nil,
                    systemInfo: MockSystemInfo(
                        finishTransactions: true
                    ),
                    requestTimeout: Self.requestTimeout
                )
        )
    }
}
