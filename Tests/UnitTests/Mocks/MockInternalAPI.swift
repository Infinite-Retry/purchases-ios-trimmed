//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  MockInternalAPI.swift
//
//  Created by Nacho Soto on 9/6/23.

import Foundation
@_spi(Internal) @testable import RevenueCat

class MockInternalAPI: InternalAPI {

    public convenience init() {
        self.init(backendConfig: MockBackendConfiguration())
    }

}

extension MockInternalAPI: @unchecked Sendable {}
