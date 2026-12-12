//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  PurchasesDelegateTests.swift
//
//  Created by Nacho Soto on 5/31/22.

import Nimble
import StoreKit
import XCTest

@testable import RevenueCat

class PurchasesDelegateTests: BasePurchasesTests {

    override func setUpWithError() throws {
        try super.setUpWithError()

        self.setupPurchases()
    }

    func testSubscribesToUIApplicationWillEnterForeground() throws {
        expect(self.notificationCenter.observers).to(haveCount(4))

        let (_, _, name, _) = try XCTUnwrap(self.notificationCenter.observers.first)
        expect(name) == SystemInfo.applicationWillEnterForegroundNotification
    }

    func testTriggersCallToBackend() {
        self.notificationCenter.fireNotifications()
        expect(self.backend.userID).toEventuallyNot(beNil())
    }

    func testAutomaticallyFetchesCustomerInfoOnDidBecomeActiveIfCacheStale() {
        expect(self.backend.getCustomerInfoCallCount).toEventually(equal(1))

        self.deviceCache.stubbedIsCustomerInfoCacheStale = true
        self.notificationCenter.fireNotifications()

        expect(self.backend.getCustomerInfoCallCount).toEventually(equal(2))
    }

    func testSubscribesToUIApplicationDidBecomeActive() throws {
        let applicationDidBecomeActiveNotificationObservers = self.notificationCenter.observers
            .filter { $0.notificationName == SystemInfo.applicationDidBecomeActiveNotification }

        expect(applicationDidBecomeActiveNotificationObservers.count) == 1
    }

    func testDoesntAutomaticallyFetchCustomerInfoOnDidBecomeActiveIfCacheValid() {
        expect(self.backend.getCustomerInfoCallCount).toEventually(equal(1))
        self.deviceCache.stubbedIsCustomerInfoCacheStale = false

        self.notificationCenter.fireNotifications()

        expect(self.backend.getCustomerInfoCallCount).toEventually(equal(1))
    }

    func testAutomaticallyCallsDelegateOnDidBecomeActiveAndUpdate() {
        self.notificationCenter.fireNotifications()
        expect(self.purchasesDelegate.customerInfoReceivedCount).toEventually(equal(1))
    }

    func testDoesntRemoveObservationWhenDelegateNil() {
        self.purchases.delegate = nil

        expect(self.notificationCenter.observers).to(haveCount(4))
    }

    // MARK: - Cached Transaction Metadata Sync

    /// `Purchases` starts a cached-metadata sync at configure time. It holds an in-progress guard,
    /// so a foreground sync triggered while that initial sync is still running is silently skipped.
    /// Wait for the initial sync to read the store and finish before triggering our own, so these
    /// tests are deterministic regardless of how the two syncs interleave.
    private func waitForInitialMetadataSyncToComplete() async {
        await expect {
            self.mockLocalTransactionMetadataStore.invokedGetAllStoredMetadataCount.value > 0
                && !self.transactionMetadataSyncHelper.isSyncing.value
        }.toEventually(beTrue())
    }

    @MainActor
    func testApplicationDidBecomeActiveSyncsCachedTransactionMetadata() async throws {
        await self.waitForInitialMetadataSyncToComplete()

        let transactionId = "cached_transaction_1"
        let metadata = createCachedMetadata(transactionId: transactionId, productIdentifier: "product_1")

        self.mockLocalTransactionMetadataStore.storeMetadata(metadata, forTransactionId: transactionId)
        self.backend.postReceiptResult = .success(
            try CustomerInfo(data: Self.emptyCustomerInfoData)
        )

        // Fire the applicationDidBecomeActive notification
        self.notificationCenter.fireNotifications()

        // Verify that the backend was called to post the cached metadata
        await expect(self.backend.postReceiptDataCalled).toEventually(beTrue())
        expect(self.backend.postedAssociatedTransactionIds).to(contain(transactionId))
    }

    @MainActor
    func testApplicationDidBecomeActiveSyncsMultipleCachedTransactions() async throws {
        await self.waitForInitialMetadataSyncToComplete()

        let transactionId1 = "cached_transaction_1"
        let transactionId2 = "cached_transaction_2"
        let metadata1 = createCachedMetadata(transactionId: transactionId1, productIdentifier: "product_1")
        let metadata2 = createCachedMetadata(transactionId: transactionId2, productIdentifier: "product_2")

        self.mockLocalTransactionMetadataStore.storeMetadata(metadata1, forTransactionId: transactionId1)
        self.mockLocalTransactionMetadataStore.storeMetadata(metadata2, forTransactionId: transactionId2)
        self.backend.postReceiptResult = .success(
            try CustomerInfo(data: Self.emptyCustomerInfoData)
        )

        // Fire the applicationDidBecomeActive notification
        self.notificationCenter.fireNotifications()

        // Wait for backend to be invoked twice
        await expect(self.backend.postReceiptDataCallCount).toEventually(equal(2))

        // Verify both transactions were posted
        expect(self.backend.postedAssociatedTransactionIds).to(contain(transactionId1))
        expect(self.backend.postedAssociatedTransactionIds).to(contain(transactionId2))
    }

    @MainActor
    func testApplicationDidBecomeActiveDoesNotPostWhenNoCachedMetadata() async {
        // No metadata stored
        await self.waitForInitialMetadataSyncToComplete()

        // Fire the applicationDidBecomeActive notification
        self.notificationCenter.fireNotifications()

        // Wait for the foreground sync to read the (empty) store rather than sleeping a fixed
        // interval: the initial sync already read it once, so a second read means ours ran too.
        await expect(
            self.mockLocalTransactionMetadataStore.invokedGetAllStoredMetadataCount.value
        ).toEventually(beGreaterThanOrEqualTo(2))

        // Backend should not have been called for receipt posting with an associated transaction ID
        let postedWithTransactionId = self.backend.postedAssociatedTransactionIds.compactMap { $0 }
        expect(postedWithTransactionId).to(beEmpty())
    }

    private func createCachedMetadata(
        transactionId: String,
        productIdentifier: String
    ) -> LocalTransactionMetadata {
        return LocalTransactionMetadata(
            transactionId: transactionId,
            productData: ProductRequestData(
                productIdentifier: productIdentifier,
                paymentMode: nil,
                currencyCode: "USD",
                storeCountry: "US",
                price: 9.99,
                normalDuration: nil,
                introDuration: nil,
                introDurationType: nil,
                introPrice: nil,
                subscriptionGroup: nil,
                discounts: nil
            ),
            transactionData: PurchasedTransactionData(),
            encodedAppleReceipt: .receipt("test_receipt_\(transactionId)".asData),
            originalPurchasesAreCompletedBy: .revenueCat,
            sdkOriginated: true
        )
    }

}
