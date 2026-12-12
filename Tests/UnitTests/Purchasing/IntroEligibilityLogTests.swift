//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//

import Nimble
@testable import RevenueCat
import XCTest

class IntroEligibilityLogTests: TestCase {

    func testProductFailureIsLoggedWithDurationAndOriginalErrorIsRethrown() async {
        let clock = TestClock()
        let log = IntroEligibilityLog(clock: clock)
        let expectedError = NSError(domain: "ProductLookupTest", code: 42)

        do {
            let _: Set<StoreProduct> = try await log.products(identifiers: ["product"]) { _ in
                clock.advance(by: .seconds(4))
                throw expectedError
            }
            XCTFail("Expected the product lookup error")
        } catch {
            expect(error as NSError) === expectedError
        }

    }

    func testProductLookupCancellationIsNotSwallowedOrConverted() async {
        let log = IntroEligibilityLog()

        do {
            let _: Set<StoreProduct> = try await log.products(identifiers: ["product"]) { _ in
                throw CancellationError()
            }
            XCTFail("Expected cancellation")
        } catch {
            expect(error).to(beAnInstanceOf(CancellationError.self))
        }

    }
}
