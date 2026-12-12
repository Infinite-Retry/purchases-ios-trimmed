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
