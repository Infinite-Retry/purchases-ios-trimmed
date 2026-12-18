import Foundation
import RevenueCat

// Every SDK entry point AWE calls, so the linker keeps what the app would keep and nothing else.
final class Delegate: NSObject, PurchasesDelegate {
    func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        print(customerInfo.entitlements.active.keys)
    }

    func purchases(
        _ purchases: Purchases,
        readyForPromotedProduct product: StoreProduct,
        purchase startPurchase: @escaping StartPurchaseBlock
    ) {
        startPurchase { _, _, _, _ in }
    }
}

let delegate = Delegate()
let purchases = Purchases.configure(
    with: Configuration.Builder(withAPIKey: "key")
        .with(appUserID: "user")
        .with(deviceIdentifierCollectionMode: .manualOnly)
        .build()
)
purchases.delegate = delegate
purchases.switchUser(to: "other user")
purchases.getCustomerInfo { info, error in print(info?.managementURL as Any, error as Any) }
purchases.showManageSubscriptions { error in print(error as Any) }
purchases.syncPurchases { info, error in print(info as Any, error as Any) }
purchases.restorePurchases { info, error in print(info as Any, error as Any) }
purchases.getOfferings { offerings, error in
    guard let package = offerings?.current?.availablePackages.first else { return }

    let product = package.storeProduct
    print(product.productIdentifier, product.localizedPriceString, product.subscriptionPeriod as Any, package.packageType)
    purchases.purchase(package: package) { transaction, info, error, cancelled in
        print(transaction as Any, info as Any, error as Any, cancelled)
    }
}
Purchases.logLevel = .warn
