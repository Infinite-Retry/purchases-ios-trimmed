//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  BackendLanesTests.swift
//
//  Created by Antonio Pallares on 18/9/26.

import Foundation
import Nimble
import XCTest

@testable import RevenueCat

final class BackendLanesTests: TestCase {

    func testDedicatedLaneGetsItsOwnConfigurationClientAndQueue() {
        let lanes = self.makeLanes(dedicatedLanes: [.checkout])

        let defaultConfig = lanes[.default]
        let checkoutConfig = lanes[.checkout]

        expect(defaultConfig).toNot(beIdenticalTo(checkoutConfig))
        expect(defaultConfig.httpClient).toNot(beIdenticalTo(checkoutConfig.httpClient))
        expect(defaultConfig.operationQueue).toNot(beIdenticalTo(checkoutConfig.operationQueue))
    }

    func testUnlistedLaneFallsBackToDefaultConfiguration() {
        let lanes = self.makeLanes(dedicatedLanes: [])

        expect(lanes[.default]).to(beIdenticalTo(lanes[.checkout]))
    }

    func testDefaultInDedicatedLanesDoesNotCreateSecondConfiguration() {
        let lanes = self.makeLanes(dedicatedLanes: [.default])

        expect(lanes[.default]).to(beIdenticalTo(lanes[.checkout]))

        let bothLanes = self.makeLanes(dedicatedLanes: [.default, .checkout])

        expect(bothLanes[.default]).toNot(beIdenticalTo(bothLanes[.checkout]))
    }

    func testDiagnosticsQueueIsSharedAcrossLanes() {
        let lanes = self.makeLanes(dedicatedLanes: [.checkout])

        expect(lanes[.default].diagnosticsQueue).to(beIdenticalTo(lanes[.checkout].diagnosticsQueue))
    }

    func testQueueNamingAndQualityOfService() {
        let lanes = self.makeLanes(dedicatedLanes: [.checkout])

        expect(lanes[.default].operationQueue.name) == "RC Backend Queue"
        expect(lanes[.checkout].operationQueue.name) == "RC Checkout Queue"

        expect(lanes[.default].operationQueue.maxConcurrentOperationCount) == 1
        expect(lanes[.checkout].operationQueue.maxConcurrentOperationCount) == 1

        expect(lanes[.default].operationQueue.qualityOfService) == .default
        expect(lanes[.checkout].operationQueue.qualityOfService) == .userInitiated
    }

    func testMissingDedicatedLaneLogsWarning() {
        let systemInfo = MockSystemInfo(finishTransactions: true)
        let operationDispatcher = OperationDispatcher()
        let defaultConfiguration = self.makeConfig(client: self.makeMockClient(systemInfo: systemInfo),
                                                   lane: .default,
                                                   systemInfo: systemInfo,
                                                   operationDispatcher: operationDispatcher)
        let otherConfiguration = self.makeConfig(client: self.makeMockClient(systemInfo: systemInfo),
                                                 lane: .default,
                                                 systemInfo: systemInfo,
                                                 operationDispatcher: operationDispatcher)
        // Only two lanes are left, so the one way to have dedicated lanes without checkout is to key one by default.
        let partialLanes = BackendLanes(
            defaultConfiguration: defaultConfiguration,
            dedicatedConfigurations: [.default: otherConfiguration]
        )

        self.logger.clearMessages()
        expect(partialLanes[.checkout]).to(beIdenticalTo(defaultConfiguration))
        self.logger.verifyMessageWasLogged(
            Strings.network.missing_dedicated_lane_configuration(laneName: RequestLane.checkout.name),
            level: .warn
        )

        self.logger.clearMessages()
        _ = partialLanes[.default]
        self.logger.verifyMessageWasNotLogged(
            Strings.network.missing_dedicated_lane_configuration(laneName: RequestLane.default.name),
            level: .warn,
            allowNoMessages: true
        )

        self.logger.clearMessages()
        let singleLane = BackendLanes(configuration: defaultConfiguration)
        _ = singleLane[.checkout]
        self.logger.verifyMessageWasNotLogged(
            Strings.network.missing_dedicated_lane_configuration(laneName: RequestLane.checkout.name),
            level: .warn,
            allowNoMessages: true
        )
    }

    func testClearHTTPClientCachesClearsSharedETagCacheOnce() {
        let systemInfo = MockSystemInfo(finishTransactions: true)
        let eTagManager = MockETagManager()
        let backend = Backend(
            systemInfo: systemInfo,
            httpClientTimeout: .default,
            eTagManager: eTagManager,
            tokenManager: MockTokenManager(),
            operationDispatcher: OperationDispatcher(),
            attributionFetcher: AttributionFetcher(attributionFactory: MockAttributionTypeFactory(),
                                                   systemInfo: systemInfo),
            offlineCustomerInfoCreator: nil,
            diagnosticsTracker: nil,
            timeoutManager: HTTPRequestTimeoutManager(networkTimeout: .default)
        )

        backend.clearHTTPClientCaches()

        expect(eTagManager.invokedClearCachesCount) == 1
    }

}

private extension BackendLanesTests {

    func makeLanes(dedicatedLanes: Set<RequestLane>) -> BackendLanes {
        let systemInfo = MockSystemInfo(finishTransactions: true)
        let factory = BackendLanesFactory(
            systemInfo: systemInfo,
            eTagManager: MockETagManager(),
            tokenManager: MockTokenManager(),
            diagnosticsTracker: nil,
            networkTimeout: .default,
            timeoutManager: HTTPRequestTimeoutManager(networkTimeout: .default),
            operationDispatcher: OperationDispatcher(),
            offlineCustomerInfoCreator: nil,
            dateProvider: DateProvider()
        )
        return factory.makeLanes(dedicatedLanes: dedicatedLanes)
    }

    func makeMockClient(systemInfo: SystemInfo) -> MockHTTPClient {
        return MockHTTPClient(systemInfo: systemInfo,
                              eTagManager: MockETagManager(),
                              tokenManager: MockTokenManager(),
                              diagnosticsTracker: nil)
    }

    func makeConfig(client: MockHTTPClient,
                    lane: RequestLane,
                    systemInfo: SystemInfo,
                    operationDispatcher: OperationDispatcher) -> BackendConfiguration {
        return BackendConfiguration(
            httpClient: client,
            operationDispatcher: operationDispatcher,
            operationQueue: Backend.QueueProvider.createQueue(for: lane),
            diagnosticsQueue: Backend.QueueProvider.createDiagnosticsQueue(),
            systemInfo: systemInfo,
            offlineCustomerInfoCreator: nil,
            dateProvider: DateProvider()
        )
    }

}
