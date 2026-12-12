//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  PurchasesRestoreTests.swift
//
//  Created by Nacho Soto on 5/25/22.

import Nimble
import StoreKit
import XCTest

@testable import RevenueCat

class PurchasesRestoreTests: BasePurchasesTests {

    override func setUpWithError() throws {
        try super.setUpWithError()

        self.setupPurchases()
        self.mockTransactionFetcher.stubbedFirstVerifiedTransaction = StoreTransaction(MockStoreTransaction())
    }

    func testRestoringPurchasesPostsTheReceipt() {
        self.purchases.restorePurchases()
        expect(self.backend.postReceiptDataCalled).toEventually(beTrue())
    }

    func testRestoringPurchasesSetsIsRestore() {
        self.purchases.restorePurchases()
        expect(self.backend.postedIsRestore).toEventually(beTrue())
    }

    func testRestoringPurchasesSetsIsRestoreForAnon() {
        Purchases.clearSingleton()
        self.setupAnonPurchases()

        self.purchases.restorePurchases()

        expect(self.backend.postedIsRestore).toEventually(beTrue())
    }

    func testRestoringPurchasesCallsSuccessDelegateMethod() throws {
        let customerInfo = try CustomerInfo(data: Self.emptyCustomerInfoData)
        self.backend.postReceiptResult = .success(customerInfo)

        let receivedCustomerInfo = waitUntilValue { completed in
            self.purchases.restorePurchases { (info, _) in
                completed(info)
            }
        }

        expect(receivedCustomerInfo) === customerInfo
    }

    func testRestorePurchasesPassesErrorOnFailure() {
        let error: BackendError = .missingAppUserID()

        self.backend.postReceiptResult = .failure(error)
        self.purchasesDelegate.customerInfo = nil

        let receivedError = waitUntilValue { completed in
            self.purchases.restorePurchases { (_, newError) in
                completed(newError)
            }
        }

        expect(receivedError).to(matchError(error.asPurchasesError))
    }

}

class PurchasesRestoreNoSetupTests: BasePurchasesTests {

}

@available(iOS 15.0, tvOS 15.0, watchOS 8.0, macOS 12.0, *)
class PurchasesRestoreTrackingTests: BasePurchasesTests {

    override func setUpWithError() throws {
        try super.setUpWithError()

        self.setupPurchases()
    }

    func testRestoringPurchasesTracksRestoreStarted() throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        let customerInfo = try CustomerInfo(data: Self.emptyCustomerInfoData)
        self.backend.postReceiptResult = .success(customerInfo)

        _ = waitUntilValue { completed in
            self.purchases.restorePurchases { (_, error) in
                completed(error as NSError?)
            }
        }

        let mockDiagnosticsTracker = try self.mockDiagnosticsTracker
        let callCount = mockDiagnosticsTracker.trackedRestorePurchasesStartedCalls.value
        expect(callCount) == 1
    }

    func testRestoringPurchasesTracksRestoreResultSuccess() throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        let customerInfo = try CustomerInfo(data: Self.emptyCustomerInfoData)
        self.backend.postReceiptResult = .success(customerInfo)

        _ = waitUntilValue { completed in
            self.purchases.restorePurchases { (_, error) in
                completed(error as NSError?)
            }
        }

        let mockDiagnosticsTracker = try self.mockDiagnosticsTracker
        let calls = mockDiagnosticsTracker.trackedRestorePurchasesResultParams.value
        expect(calls.count) == 1
        let callParams = calls[0]
        expect(callParams.errorCode).to(beNil())
        expect(callParams.errorMessage).to(beNil())
        expect(callParams.responseTime).to(beGreaterThanOrEqualTo(0))
    }

    func testRestoringPurchasesTracksRestoreResultError() throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        self.mockTransactionFetcher.stubbedFirstVerifiedTransaction = StoreTransaction(MockStoreTransaction())
        let error: BackendError = .missingAppUserID()

        self.backend.postReceiptResult = .failure(error)

        _ = waitUntilValue { completed in
            self.purchases.restorePurchases { (_, error) in
                completed(error as NSError?)
            }
        }

        let mockDiagnosticsTracker = try self.mockDiagnosticsTracker
        let calls = mockDiagnosticsTracker.trackedRestorePurchasesResultParams.value
        expect(calls.count) == 1
        let callParams = calls[0]
        expect(callParams.errorCode) == ErrorCode.invalidAppUserIdError.rawValue
        expect(callParams.errorMessage) == "The app user ID is not valid."
        expect(callParams.responseTime).to(beGreaterThanOrEqualTo(0))
    }

}
