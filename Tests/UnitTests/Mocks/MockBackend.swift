//
// Created by RevenueCat on 2/28/20.
// Copyright (c) 2020 Purchases. All rights reserved.
//

import Foundation
@testable import RevenueCat

// swiftlint:disable large_tuple line_length
class MockBackend: Backend {

    typealias PostReceiptParameters = (data: EncodedAppleReceipt?,
                                       productData: ProductRequestData?,
                                       transactionData: PurchasedTransactionData,
                                       postReceiptSource: PostReceiptSource,
                                       observerMode: Bool,
                                       originalPurchaseCompletedBy: PurchasesAreCompletedBy?,
                                       appTransaction: String?,
                                       associatedTransactionId: String?,
                                       sdkOriginated: Bool,
                                       appUserID: String,
                                       containsAttributionData: Bool,
                                       completion: CustomerAPI.CustomerInfoResponseHandler?)

    var invokedPostReceiptData = false
    var invokedPostReceiptDataCount = 0
    var stubbedPostReceiptResult: Result<CustomerInfo, BackendError>?
    var invokedPostReceiptDataParameters: PostReceiptParameters?
    var invokedPostReceiptDataParametersList: [PostReceiptParameters] = []
    var onPostReceipt: (() -> Void)?

    /// When set, the next `post(receipt:)` call defers its completion until this gate is opened.
    /// Consumed after a single use. Used to deterministically test ordering of concurrent receipt posts.
    let deferredPostReceiptCompletionGate: Atomic<MockAsyncGate?> = nil

    public convenience init() {
        let backendConfig = MockBackendConfiguration()
        let identity = MockIdentityAPI(backendConfig: backendConfig)
        let offerings = MockOfferingsAPI(backendConfig: backendConfig)
        let offlineEntitlements = MockOfflineEntitlementsAPI()
        let customer = CustomerAPI(backendConfig: backendConfig)
        let externalPurchaseTokenAPI = MockExternalPurchaseTokenAPI()

        self.init(lanes: BackendLanes(configuration: backendConfig),
                  customerAPI: customer,
                  identityAPI: identity,
                  tokenAPI: MockTokenAPI(backendConfig: backendConfig),
                  offeringsAPI: offerings,
                  offlineEntitlements: offlineEntitlements,
                  externalPurchaseTokenAPI: externalPurchaseTokenAPI)
    }

    override func post(receipt: EncodedAppleReceipt,
                       productData: ProductRequestData?,
                       transactionData: PurchasedTransactionData,
                       postReceiptSource: PostReceiptSource,
                       observerMode: Bool,
                       originalPurchaseCompletedBy: PurchasesAreCompletedBy?,
                       appTransaction: String? = nil,
                       associatedTransactionId: String? = nil,
                       sdkOriginated: Bool,
                       appUserID: String,
                       containsAttributionData: Bool,
                       completion: @escaping CustomerAPI.CustomerInfoResponseHandler) {
        invokedPostReceiptData = true
        invokedPostReceiptDataCount += 1
        invokedPostReceiptDataParameters = (receipt,
                                            productData,
                                            transactionData,
                                            postReceiptSource,
                                            observerMode,
                                            originalPurchaseCompletedBy,
                                            appTransaction,
                                            associatedTransactionId,
                                            sdkOriginated,
                                            appUserID,
                                            containsAttributionData,
                                            completion)
        invokedPostReceiptDataParametersList.append((receipt,
                                                     productData,
                                                     transactionData,
                                                     postReceiptSource,
                                                     observerMode,
                                                     originalPurchaseCompletedBy,
                                                     appTransaction,
                                                     associatedTransactionId,
                                                     sdkOriginated,
                                                     appUserID,
                                                     containsAttributionData,
                                                     completion))

        self.onPostReceipt?()

        let result = stubbedPostReceiptResult ?? .failure(.missingAppUserID())
        if let gate = self.deferredPostReceiptCompletionGate.getAndSet(nil) {
            Task {
                await gate.wait()
                completion(result)
            }
        } else {
            completion(result)
        }
    }

    var invokedGetSubscriberData = false
    var invokedGetSubscriberDataCount = 0
    var invokedGetSubscriberDataParameters: (appUserID: String?,
                                             isAppBackgrounded: Bool,
                                             allowComputingOffline: Bool,
                                             completion: CustomerAPI.CustomerInfoResponseHandler?)?
    var invokedGetSubscriberDataParametersList = [(appUserID: String?,
                                                   isAppBackgrounded: Bool,
                                                   allowComputingOffline: Bool,
                                                   completion: CustomerAPI.CustomerInfoResponseHandler?)]()

    var stubbedGetCustomerInfoResult: Result<CustomerInfo, BackendError> = .failure(.missingAppUserID())
    let completedGetCustomerInfoCount: Atomic<Int> = .init(0)

    /// When set, getCustomerInfo calls defer completion until this shared barrier is opened.
    let deferredGetCustomerInfoCompletionGate: Atomic<MockAsyncGate?> = nil

    override func getCustomerInfo(appUserID: String,
                                  isAppBackgrounded: Bool,
                                  allowComputingOffline: Bool,
                                  completion: @escaping CustomerAPI.CustomerInfoResponseHandler) {
        invokedGetSubscriberData = true
        invokedGetSubscriberDataCount += 1
        invokedGetSubscriberDataParameters = (appUserID, isAppBackgrounded, allowComputingOffline, completion)
        invokedGetSubscriberDataParametersList.append((appUserID, isAppBackgrounded, allowComputingOffline, completion))

        let result = self.stubbedGetCustomerInfoResult
        if let gate = self.deferredGetCustomerInfoCompletionGate.value {
            Task {
                await gate.wait()
                completion(result)
                self.completedGetCustomerInfoCount.modify { $0 += 1 }
            }
        } else {
            completion(result)
            self.completedGetCustomerInfoCount.modify { $0 += 1 }
        }
    }

    var invokedPostSubscriberAttributes = false
    var invokedPostSubscriberAttributesCount = 0
    var invokedPostSubscriberAttributesParameters: (subscriberAttributes: [String: SubscriberAttribute]?, appUserID: String?)?
    var invokedPostSubscriberAttributesParametersList: [InvokedPostSubscriberAttributesParams] = []
    var stubbedPostSubscriberAttributesCompletionResult: Result<Void, BackendError>?

    override func post(subscriberAttributes: SubscriberAttribute.Dictionary,
                       appUserID: String,
                       completion: ((BackendError?) -> Void)?) {
        invokedPostSubscriberAttributes = true
        invokedPostSubscriberAttributesCount += 1
        invokedPostSubscriberAttributesParameters = (subscriberAttributes, appUserID)
        invokedPostSubscriberAttributesParametersList.append(
            InvokedPostSubscriberAttributesParams(subscriberAttributes: subscriberAttributes, appUserID: appUserID)
        )
        if let result = stubbedPostSubscriberAttributesCompletionResult {
            completion?(result.error)
        } else {
            completion?(nil)
        }
    }

    var invokedIsPurchaseAllowedByRestoreBehavior = false
    var invokedIsPurchaseAllowedByRestoreBehaviorCount = 0
    var invokedIsPurchaseAllowedByRestoreBehaviorParameters:
    (appUserID: String, transactionJWS: String, isAppBackgrounded: Bool)?
    var stubbedIsPurchaseAllowedByRestoreBehaviorResult:
    Result<IsPurchaseAllowedByRestoreBehaviorResponse, BackendError> = .failure(.missingAppUserID())

    override func isPurchaseAllowedByRestoreBehavior(
        appUserID: String,
        transactionJWS: String,
        isAppBackgrounded: Bool,
        completion: @escaping CustomerAPI.IsPurchaseAllowedByRestoreBehaviorResponseHandler
    ) {
        self.invokedIsPurchaseAllowedByRestoreBehavior = true
        self.invokedIsPurchaseAllowedByRestoreBehaviorCount += 1
        self.invokedIsPurchaseAllowedByRestoreBehaviorParameters = (
            appUserID,
            transactionJWS,
            isAppBackgrounded
        )

        completion(self.stubbedIsPurchaseAllowedByRestoreBehaviorResult)
    }

    var invokedClearHTTPClientCaches = false
    var invokedClearHTTPClientCachesCount = 0
    override func clearHTTPClientCaches() {
        self.invokedClearHTTPClientCaches = true
        self.invokedClearHTTPClientCachesCount += 1
    }

    struct InvokedPostSubscriberAttributesParams: Equatable {
        let subscriberAttributes: [String: SubscriberAttribute]?
        let appUserID: String?
    }

    var stubbedSignatureVerificationEnabled: Bool?

    override var signatureVerificationEnabled: Bool {
        return self.stubbedSignatureVerificationEnabled ?? super.signatureVerificationEnabled
    }

    static let referenceDate = Date(timeIntervalSinceReferenceDate: 700000000) // 2023-03-08 20:26:40

}

extension MockBackend: @unchecked Sendable {}
