//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  PurchasesSyncPurchasesTests.swift
//
//  Created by Nacho Soto on 5/31/22.

import Nimble
import StoreKit
import XCTest

@testable import RevenueCat

class PurchasesSyncPurchasesTests: BasePurchasesTests {

    override func setUpWithError() throws {
        try super.setUpWithError()

        self.setupPurchases()
    }

}

class PurchasesSyncPurchasesAnonymousTests: BasePurchasesTests {

    override func setUpWithError() throws {
        try super.setUpWithError()

        self.setupAnonPurchases()
    }

}

@available(iOS 15.0, tvOS 15.0, watchOS 8.0, macOS 12.0, *)
class PurchasesSyncPurchasesTrackingTests: BasePurchasesTests {

    override func setUpWithError() throws {
        try super.setUpWithError()

        self.setupPurchases()
    }

    func testSyncPurchasesTracksSyncStarted() throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        let customerInfo = try CustomerInfo(data: Self.emptyCustomerInfoData)
        self.backend.postReceiptResult = .success(customerInfo)

        _ = waitUntilValue { completed in
            self.purchases.syncPurchases { (_, error) in
                completed(error as NSError?)
            }
        }

        let mockDiagnosticsTracker = try self.mockDiagnosticsTracker
        let callCount = mockDiagnosticsTracker.trackedSyncPurchasesStartedCalls.value
        expect(callCount) == 1
    }

    func testSyncPurchasesTracksSyncResultSuccess() throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        let customerInfo = try CustomerInfo(data: Self.emptyCustomerInfoData)
        self.backend.postReceiptResult = .success(customerInfo)

        _ = waitUntilValue { completed in
            self.purchases.syncPurchases { (_, error) in
                completed(error as NSError?)
            }
        }

        let mockDiagnosticsTracker = try self.mockDiagnosticsTracker
        let calls = mockDiagnosticsTracker.trackedSyncPurchasesResultParams.value
        expect(calls.count) == 1
        let callParams = calls[0]
        expect(callParams.errorCode).to(beNil())
        expect(callParams.errorMessage).to(beNil())
        expect(callParams.responseTime).to(beGreaterThanOrEqualTo(0))
    }

}
