//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  Backend.swift
//
//  Created by Joshua Liebowitz on 8/2/21.

import Foundation

class Backend {

    let identity: IdentityAPI
    let token: TokenAPI
    let offerings: OfferingsAPI
    let offlineEntitlements: OfflineEntitlementsAPI
    let customer: CustomerAPI
    let externalPurchaseTokenAPI: ExternalPurchaseTokenAPI

    private let config: BackendConfiguration

    convenience init(
        systemInfo: SystemInfo,
        httpClientTimeout: NetworkTimeout = .default,
        eTagManager: ETagManager,
        tokenManager: TokenManager,
        operationDispatcher: OperationDispatcher,
        attributionFetcher: AttributionFetcher,
        offlineCustomerInfoCreator: OfflineCustomerInfoCreator?,
        diagnosticsTracker: DiagnosticsTrackerType?,
        timeoutManager: HTTPRequestTimeoutManagerType,
        dateProvider: DateProvider = DateProvider()
    ) {
        let factory = BackendLanesFactory(systemInfo: systemInfo,
                                          eTagManager: eTagManager,
                                          tokenManager: tokenManager,
                                          diagnosticsTracker: diagnosticsTracker,
                                          networkTimeout: httpClientTimeout,
                                          timeoutManager: timeoutManager,
                                          operationDispatcher: operationDispatcher,
                                          offlineCustomerInfoCreator: offlineCustomerInfoCreator,
                                          dateProvider: dateProvider)
        let lanes = factory.makeLanes(dedicatedLanes: [.checkout])
        self.init(
            lanes: lanes,
            attributionFetcher: attributionFetcher
        )
    }

    convenience init(
        lanes: BackendLanes,
        attributionFetcher: AttributionFetcher
    ) {
        let backendConfig = lanes[.default]
        let customer = CustomerAPI(
            backendConfig: backendConfig,
            attributionFetcher: attributionFetcher
        )
        let identity = IdentityAPI(backendConfig: backendConfig)
        let token = TokenAPI(backendConfig: backendConfig)
        let offerings = OfferingsAPI(backendConfig: backendConfig)
        let offlineEntitlements = OfflineEntitlementsAPI(backendConfig: backendConfig)
        let externalPurchaseTokenAPI = ExternalPurchaseTokenAPI(backendConfig: lanes[.checkout])

        self.init(lanes: lanes,
                  customerAPI: customer,
                  identityAPI: identity,
                  tokenAPI: token,
                  offeringsAPI: offerings,
                  offlineEntitlements: offlineEntitlements,
                  externalPurchaseTokenAPI: externalPurchaseTokenAPI)
    }

    required init(lanes: BackendLanes,
                  customerAPI: CustomerAPI,
                  identityAPI: IdentityAPI,
                  tokenAPI: TokenAPI,
                  offeringsAPI: OfferingsAPI,
                  offlineEntitlements: OfflineEntitlementsAPI,
                  externalPurchaseTokenAPI: ExternalPurchaseTokenAPI) {
        self.config = lanes[.default]

        self.customer = customerAPI
        self.identity = identityAPI
        self.token = tokenAPI
        self.offerings = offeringsAPI
        self.offlineEntitlements = offlineEntitlements
        self.externalPurchaseTokenAPI = externalPurchaseTokenAPI
    }

    func clearHTTPClientCaches() {
        // Every lane's HTTPClient shares one ETagManager, so clearing it through the default lane
        // clears it for all of them.
        self.config.clearCache()
    }

    func post(attributionData: [String: Any],
              network: AttributionNetwork,
              appUserID: String,
              completion: CustomerAPI.SimpleResponseHandler?) {
        self.customer.post(attributionData: attributionData,
                           network: network,
                           appUserID: appUserID,
                           completion: completion)
    }

    func post(adServicesToken: String,
              appUserID: String,
              completion: CustomerAPI.SimpleResponseHandler?) {
        self.customer.post(adServicesToken: adServicesToken,
                           appUserID: appUserID,
                           completion: completion)
    }

    func isPurchaseAllowedByRestoreBehavior(
        appUserID: String,
        transactionJWS: String,
        isAppBackgrounded: Bool,
        completion: @escaping CustomerAPI.IsPurchaseAllowedByRestoreBehaviorResponseHandler
    ) {
        self.customer.isPurchaseAllowedByRestoreBehavior(appUserID: appUserID,
                                                         transactionJWS: transactionJWS,
                                                         isAppBackgrounded: isAppBackgrounded,
                                                         completion: completion)
    }

    func getCustomerInfo(appUserID: String,
                         isAppBackgrounded: Bool,
                         allowComputingOffline: Bool = true,
                         completion: @escaping CustomerAPI.CustomerInfoResponseHandler) {
        self.customer.getCustomerInfo(appUserID: appUserID,
                                      isAppBackgrounded: isAppBackgrounded,
                                      allowComputingOffline: allowComputingOffline,
                                      completion: completion)
    }

    // swiftlint:disable:next function_parameter_count
    func post(receipt: EncodedAppleReceipt,
              productData: ProductRequestData?,
              transactionData: PurchasedTransactionData,
              postReceiptSource: PostReceiptSource,
              observerMode: Bool,
              // Value at the time of the purchase (which might come from the `LocalTransactionMetadataStore`)
              originalPurchaseCompletedBy: PurchasesAreCompletedBy?,
              appTransaction: String? = nil,
              associatedTransactionId: String? = nil,
              sdkOriginated: Bool = false,
              appUserID: String,
              containsAttributionData: Bool = false,
              completion: @escaping CustomerAPI.CustomerInfoResponseHandler) {
        self.customer.post(receipt: receipt,
                           productData: productData,
                           transactionData: transactionData,
                           postReceiptSource: postReceiptSource,
                           observerMode: observerMode,
                           originalPurchaseCompletedBy: originalPurchaseCompletedBy,
                           appTransaction: appTransaction,
                           associatedTransactionId: associatedTransactionId,
                           sdkOriginated: sdkOriginated,
                           appUserID: appUserID,
                           containsAttributionData: containsAttributionData,
                           completion: completion)
    }

    func post(subscriberAttributes: SubscriberAttribute.Dictionary,
              appUserID: String,
              completion: CustomerAPI.SimpleResponseHandler?) {
        self.customer.post(subscriberAttributes: subscriberAttributes, appUserID: appUserID, completion: completion)
    }

}

// @unchecked because:
// - Class is not `final` (it's mocked). This implicitly makes subclasses `Sendable` even if they're not thread-safe.
extension Backend: @unchecked Sendable {}

// MARK: - Internal

extension Backend {

    typealias ResponseHandler<Response> = @Sendable (Swift.Result<Response, BackendError>) -> Void

}

extension Backend {

    @objc var signatureVerificationEnabled: Bool {
        return self.config.httpClient.signatureVerificationEnabled
    }

}

extension Backend {

    enum QueueProvider {

        static func createQueue(for lane: RequestLane) -> OperationQueue {
            let operationQueue = OperationQueue()
            operationQueue.name = "RC \(lane.name) Queue"
            operationQueue.maxConcurrentOperationCount = 1
            operationQueue.qualityOfService = lane.qualityOfService
            return operationQueue
        }

        static func createDiagnosticsQueue() -> OperationQueue {
            let operationQueue = OperationQueue()
            operationQueue.name = "RC Diagnostics Queue"
            operationQueue.maxConcurrentOperationCount = 1
            operationQueue.qualityOfService = .background
            return operationQueue
        }

    }

}

// MARK: - Testing extensions

extension Backend {

    var networkTimeout: TimeInterval {
        return self.config.httpClient.timeout
    }

    var requestTimeoutManagerBaseTimeout: TimeInterval {
        return self.config.httpClient.requestTimeoutManager.timeout(host: nil,
                                                                    isFallbackHostRequest: false,
                                                                    endpointSupportsFallbackURLs: false,
                                                                    isProxied: false)
    }

    var offlineCustomerInfoEnabled: Bool {
        return self.config.offlineCustomerInfoCreator != nil
    }

}
