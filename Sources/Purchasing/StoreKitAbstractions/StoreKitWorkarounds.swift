//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  StoreKitWorkarounds.swift
//
//  Created by Nacho Soto on 4/27/22.

import StoreKit

extension SubscriptionPeriod {

    /// This function simplifies large numbers of days into months and large numbers
    /// of months into years if there are no leftover units after the conversion.
    ///
    /// Occasionally, StoreKit seems to send back a value 7 days for a 7day trial
    /// instead of a value of 1 week for a trial of 7 days in length.
    /// Source: https://github.com/RevenueCat/react-native-purchases/issues/348
    internal func normalized() -> SubscriptionPeriod {
        switch unit {
        case .day:
            if value.isMultiple(of: 7) {
                let numberOfWeeks = value / 7
                return .init(value: numberOfWeeks, unit: .week)
            }
        case .month:
            if value.isMultiple(of: 12) {
                let numberOfYears = value / 12
                return .init(value: numberOfYears, unit: .year)
            }
        case .week, .year:
            break
        }

        return self
    }
}

extension SKPaymentQueue {

    @available(iOS 14.0, *)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(macCatalyst, unavailable)
    func presentCodeRedemptionSheetIfAvailable() {
        // Even though the docs in `SKPaymentQueue.presentCodeRedemptionSheet`
        // say that it's available on Catalyst 14.0, there is a note:
        // This function doesn’t affect Mac apps built with Mac Catalyst.
        // It crashes when called both from Catalyst and also when running as "Designed for iPad".
        if self.responds(to: #selector(SKPaymentQueue.presentCodeRedemptionSheet)) {
            self.presentCodeRedemptionSheet()
        } else {
            Logger.appleError(Strings.purchase.unable_to_present_redemption_sheet)
        }
    }

}
