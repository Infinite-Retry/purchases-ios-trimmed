//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  BackendCheckoutLaneTests.swift
//
//  Verifies checkout tap-path requests run on their own dedicated HTTPClient lane
//  instead of the shared client, so token registration and hosted-checkout creation
//  do not serialize behind other backend requests.

import Foundation
import Nimble
import OHHTTPStubs
import OHHTTPStubsSwift
import XCTest

@testable import RevenueCat

final class BackendCheckoutLaneTests: BaseBackendTests {

    private static let packageID = "$rc_monthly"
    private static let offeringID = "default"
    private static let tokenID = "ept13dcbc01adaa44db9b1691a6be2f9929"
    private static let operationSessionID = "op_session_id"
    private static let productIds: Set<String> = ["test_monthly"]

    override func createClient() -> MockHTTPClient {
        super.createClient(#file)
    }

    func testPostExternalPurchaseTokenRunsOnDedicatedLaneNotSharedClient() {
        let laneClient = self.createClient(#file)
        laneClient.disableSnapshotTesting()
        self.httpClient.disableSnapshotTesting()

        let backend = self.makeBackend(checkoutClient: laneClient)

        laneClient.mock(
            requestPath: .postExternalPurchaseToken,
            response: .init(statusCode: .success, response: Self.externalPurchaseTokenResponse)
        )

        waitUntil { completed in
            backend.externalPurchaseTokenAPI.postExternalPurchaseToken(
                appUserID: Self.userID,
                purchaseType: .linkOut,
                token: "storekit-token",
                completion: { _ in completed() }
            )
        }

        expect(laneClient.calls).to(haveCount(1))
        expect(self.httpClient.calls).to(beEmpty())
    }

    func testGetWebBillingProductsStillRunsOnSharedClient() {
        let laneClient = self.createClient(#file)
        laneClient.disableSnapshotTesting()
        self.httpClient.disableSnapshotTesting()

        let backend = self.makeBackend(checkoutClient: laneClient)

        self.httpClient.mock(
            requestPath: .getWebBillingProducts(userId: Self.userID, productIds: Self.productIds),
            response: .init(statusCode: .success, response: Self.noProductsResponse)
        )

        waitUntil { completed in
            backend.webBilling.getWebBillingProducts(
                appUserID: Self.userID,
                productIds: Self.productIds,
                completion: { _ in completed() }
            )
        }

        expect(self.httpClient.calls).to(haveCount(1))
        expect(laneClient.calls).to(beEmpty())
    }

}

private extension BackendCheckoutLaneTests {

    static let externalPurchaseTokenResponse: [String: Any] = [
        "external_purchase_id": "b2158121-7af9-49d4-9561-1f14c46b3bc1",
        "id": "ept13dcbc01adaa44db9b1691a6be2f9929",
        "is_sandbox": false,
        "purchase_type": "LINK_OUT",
        "token_source": "APPLE_SDK"
    ]

    static let noProductsResponse: [String: Any?] = [
        "product_details": [] as [[String: Any]]
    ]

    func makeBackend(checkoutClient: MockHTTPClient) -> Backend {
        let lanes = BackendLanes(
            defaultConfiguration: self.makeConfig(client: self.httpClient,
                                                  queue: Backend.QueueProvider.createQueue(for: .default)),
            dedicatedConfigurations: [
                .checkout: self.makeConfig(
                    client: checkoutClient,
                    queue: Backend.QueueProvider.createQueue(for: .checkout)
                )
            ]
        )
        return Backend(lanes: lanes, attributionFetcher: self.makeAttributionFetcher())
    }

    func makeConfig(client: MockHTTPClient, queue: OperationQueue) -> BackendConfiguration {
        return BackendConfiguration(
            httpClient: client,
            operationDispatcher: self.operationDispatcher,
            operationQueue: queue,
            diagnosticsQueue: Backend.QueueProvider.createDiagnosticsQueue(),
            systemInfo: self.systemInfo,
            offlineCustomerInfoCreator: self.mockOfflineCustomerInfoCreator,
            dateProvider: MockDateProvider(stubbedNow: MockBackend.referenceDate)
        )
    }

    func makeAttributionFetcher() -> AttributionFetcher {
        return AttributionFetcher(attributionFactory: MockAttributionTypeFactory(),
                                  systemInfo: self.systemInfo)
    }

}
