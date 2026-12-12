//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  PurchasesGetOfferingsTests.swift
//
//  Created by Nacho Soto on 5/25/22.

import Nimble
import StoreKit
import XCTest

@testable @_spi(Experimental) import RevenueCat

private final class HeldEligibilityChecker: TrialOrIntroPriceEligibilityCheckerType {

    let requests: Atomic<[Set<String>]> = .init([])
    private let completions: Atomic<[ReceiveIntroEligibilityBlock]> = .init([])

    func checkEligibility(productIdentifiers: Set<String>) async -> [String: IntroEligibility] {
        return await Async.call { completion in
            self.completions.modify { $0.append(completion) }
            self.requests.modify { $0.append(productIdentifiers) }
        }
    }

    func completeNext() {
        let completion = self.completions.modify { $0.isEmpty ? nil : $0.removeFirst() }
        completion?([:])
    }

}

class PurchasesGetOfferingsTests: BasePurchasesTests {

    func testFirstInitializationGetsOfferingsIfAppActive() {
        self.systemInfo.stubbedIsApplicationBackgrounded = false
        self.setupPurchases()

        expect(self.mockOfferingsManager.invokedUpdateOfferingsCacheCount).toEventually(equal(1))
    }

    func testFirstInitializationGetsOfferingsIfAppActiveInCustomEntitlementComputation() {
        self.systemInfo = .init(finishTransactions: true, customEntitlementsComputation: true)
        self.systemInfo.stubbedIsApplicationBackgrounded = false
        self.setupPurchases()

        expect(self.mockOfferingsManager.invokedUpdateOfferingsCacheCount).toEventually(equal(1))
    }

    func testFirstInitializationGetsOfflineEntitlementsIfAppActive() {
        self.systemInfo.stubbedIsApplicationBackgrounded = false
        self.setupPurchases()

        expect(self.mockOfflineEntitlementsManager.invokedUpdateProductsEntitlementsCacheIfStaleCount)
            .toEventually(equal(1))
    }

    func testFirstInitializationDoesntFetchOfferingsOrOfflineEntitlementsIfAppBackgrounded() {
        self.systemInfo.stubbedIsApplicationBackgrounded = true
        self.setupPurchases()

        expect(self.mockOfferingsManager.invokedUpdateOfferingsCache) == false
        expect(self.mockOfflineEntitlementsManager.invokedUpdateProductsEntitlementsCacheIfStale) == false
    }

    func testProductDataIsCachedForOfferings() async throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        self.setupPurchases()

        self.mockOfferingsManager.stubbedOfferingsCompletionResult = .success(
            try XCTUnwrap(self.offeringsFactory.createOfferings(from: [:],
                                                                contents: .mockContents,
                                                                loadedFromDiskCache: false))
        )

        let offerings = try await self.purchases.offerings()
        let product = try XCTUnwrap(offerings["base"]?.monthly?.storeProduct)

        // The purchase of that product arrives as a StoreKit 2 transaction update.
        self.backend.postReceiptResult = .success(try XCTUnwrap(CustomerInfo(testData: Self.emptyCustomerInfoData)))
        let transaction = MockStoreTransaction(productIdentifier: product.productIdentifier)
        try await self.purchasesOrchestrator.storeKit2TransactionListener(
            StoreKit2TransactionListener(delegate: nil, diagnosticsTracker: nil),
            updatedTransaction: transaction
        )

        expect(self.backend.postReceiptDataCalled).to(beTrue())
        expect(self.backend.postedReceiptData).toNot(beNil())

        expect(self.backend.postedProductID) == product.productIdentifier
        expect(self.backend.postedPrice) == product.price
        expect(self.backend.postedCurrencyCode) == product.currencyCode

        await expect(transaction.finishInvoked).toEventually(beTrue())
    }

    func testCachedOfferingsEmptyByDefault() {
        self.setupPurchases()

        expect(self.purchases.cachedOfferings).to(beNil())
    }

    func testCachedOfferings() throws {
        self.setupPurchases()

        let offerings = try XCTUnwrap(self.offeringsFactory.createOfferings(from: [:],
                                                                            contents: .mockContents,
                                                                            loadedFromDiskCache: false))
        self.mockOfferingsManager.stubbedOfferingsCompletionResult = .success(offerings)

        expect(self.purchases.cachedOfferings) === offerings
    }

    func testInvalidateCustomerInfoCacheDoesntClearOfferingsCache() {
        self.setupPurchases()

        expect(self.deviceCache.clearOfferingsCacheTimestampCount) == 0

        self.purchases.invalidateCustomerInfoCache()
        expect(self.deviceCache.clearOfferingsCacheTimestampCount) == 0
    }

    // MARK: - overridePreferredUILocale

    func testOverridePreferredUILocaleInvalidatesInMemoryCache() {
        self.setupPurchases()

        self.mockOfferingsManager.invokedClearInMemoryOfferingsCache = false
        self.mockOfferingsManager.invokedOfferingsCount = 0

        self.purchases.overridePreferredUILocale("fr_FR")

        expect(self.mockOfferingsManager.invokedClearInMemoryOfferingsCache) == true
        expect(self.mockOfferingsManager.invokedClearInMemoryOfferingsCacheCount) == 1
    }

    func testOverridePreferredUILocaleRefetchesOfferings() {
        self.setupPurchases()

        self.mockOfferingsManager.invokedOfferingsCount = 0

        self.purchases.overridePreferredUILocale("de_DE")

        expect(self.mockOfferingsManager.invokedOfferingsCount) == 1
    }

    func testOverridePreferredUILocaleDoesNothingWhenLocaleUnchanged() {
        self.setupPurchases()

        self.purchases.overridePreferredUILocale("it_IT")
        self.mockOfferingsManager.invokedClearInMemoryOfferingsCache = false
        self.mockOfferingsManager.invokedClearInMemoryOfferingsCacheCount = 0
        self.mockOfferingsManager.invokedOfferingsCount = 0

        // Call again with the same locale
        self.purchases.overridePreferredUILocale("it_IT")

        expect(self.mockOfferingsManager.invokedClearInMemoryOfferingsCache) == false
        expect(self.mockOfferingsManager.invokedOfferingsCount) == 0
    }

    func testOverridePreferredUILocaleDoesNotInvalidateOrFetchWhenRateLimited() {
        self.setupPurchases()

        // Exhaust the rate limiter (maxCalls: 2)
        self.purchases.overridePreferredUILocale("fr_FR")
        self.purchases.overridePreferredUILocale("de_DE")

        // Reset counters after exhausting the rate limiter
        self.mockOfferingsManager.invokedClearInMemoryOfferingsCache = false
        self.mockOfferingsManager.invokedClearInMemoryOfferingsCacheCount = 0
        self.mockOfferingsManager.invokedOfferingsCount = 0

        // Third call should be fully rate-limited
        self.purchases.overridePreferredUILocale("es_ES")

        expect(self.mockOfferingsManager.invokedClearInMemoryOfferingsCache) == false
        expect(self.mockOfferingsManager.invokedOfferingsCount) == 0
    }

    func testOverridePreferredUILocaleWithNilClearsOverride() {
        self.setupPurchases()

        self.purchases.overridePreferredUILocale("fr_FR")
        self.mockOfferingsManager.invokedClearInMemoryOfferingsCache = false
        self.mockOfferingsManager.invokedClearInMemoryOfferingsCacheCount = 0
        self.mockOfferingsManager.invokedOfferingsCount = 0

        self.purchases.overridePreferredUILocale(nil)

        expect(self.mockOfferingsManager.invokedClearInMemoryOfferingsCache) == true
        expect(self.mockOfferingsManager.invokedOfferingsCount) == 1
    }

    // MARK: - UI preview mode

    func testFirstInitializationInUIPreviewModeDoesGetOfferingsIfAppActive() {
        self.systemInfo = MockSystemInfo(finishTransactions: true,
                                         uiPreviewMode: true,
                                         clock: self.clock)
        self.systemInfo.stubbedIsApplicationBackgrounded = false
        self.setupPurchases()

        expect(self.mockOfferingsManager.invokedUpdateOfferingsCacheCount).toEventually(equal(1))
    }

    func testFirstInitializationInUIPreviewModeDoesNotGetOfferingsIfAppBackgrounded() {
        self.systemInfo = MockSystemInfo(finishTransactions: true,
                                         uiPreviewMode: true,
                                         clock: self.clock)
        self.systemInfo.stubbedIsApplicationBackgrounded = true
        self.setupPurchases()

        expect(self.mockOfferingsManager.invokedUpdateOfferingsCacheCount).toAlways(equal(0))
    }

}

private extension PurchasesGetOfferingsTests {
}
