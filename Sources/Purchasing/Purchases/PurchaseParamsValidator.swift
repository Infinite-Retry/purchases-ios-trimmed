//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  PurchaseParamsValidator.swift
//
//  Created by Will Taylor on 11/16/26.

import Foundation

/// Validates ``PurchaseParams`` before a purchase is started.
struct PurchaseParamsValidator: Sendable {

    /// Validates the given ``PurchaseParams``.
    ///
    /// - Parameter purchaseParams: The params to validate.
    /// - Throws: A ``PurchasesError`` describing why the params are invalid.
    func validate(purchaseParams: PurchaseParams) throws {
        try self.validateQuantity(for: purchaseParams)
    }

}

// MARK: - Quantity Validation
private extension PurchaseParamsValidator {
    private func validateQuantity(for purchaseParams: PurchaseParams) throws {
        guard let quantity = purchaseParams.quantity else { return }

        guard quantity >= 1 && quantity <= 10 else {
            throw ErrorUtils.purchaseInvalidError(
                message: Strings.purchase.invalid_quantity(quantity: quantity).description
            )
        }
    }
}
